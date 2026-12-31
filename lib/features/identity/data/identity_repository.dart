import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_environment.dart';
import '../../../core/network/dio_provider.dart';
import 'app_access.dart';

const _project = String.fromEnvironment('CAKAR_FIREBASE_PROJECT_ID');
const _appId = String.fromEnvironment('CAKAR_FIREBASE_APP_ID');
const _apiKey = String.fromEnvironment('CAKAR_FIREBASE_API_KEY');
const _sender = String.fromEnvironment('CAKAR_FIREBASE_SENDER_ID');
const _useEmulator = bool.fromEnvironment('CAKAR_FIREBASE_AUTH_EMULATOR');

bool identityConfigured(AppEnvironment env) =>
    env.apiBaseUrl != null &&
    (_useEmulator
        ? kDebugMode &&
              env.flavor == Flavor.local &&
              env.apiBaseUrl.toString() == 'http://10.0.2.2:19080'
        : env.flavor != Flavor.local &&
              (env.apiBaseUrl!.scheme == 'https' ||
                  AppEnvironment.devLoopback(env.flavor, env.apiBaseUrl!)) &&
              _project.isNotEmpty &&
              _appId.isNotEmpty &&
              _apiKey.isNotEmpty &&
              _sender.isNotEmpty);

final identityRepositoryProvider = FutureProvider<IdentityRepository>((
  ref,
) async {
  final env = ref.watch(environmentProvider);
  if (!identityConfigured(env)) throw StateError('Identity not configured.');
  final dio = ref.watch(dioProvider);
  final name = 'cakar-${env.flavor.name}';
  final existing = Firebase.apps.where((app) => app.name == name).firstOrNull;
  final app =
      existing ??
      await Firebase.initializeApp(
        name: name,
        options: _useEmulator
            ? const FirebaseOptions(
                apiKey: 'demo-only',
                appId: '1:123456789:android:abc123',
                messagingSenderId: '123456789',
                projectId: 'demo-cakar',
              )
            : const FirebaseOptions(
                apiKey: _apiKey,
                appId: _appId,
                messagingSenderId: _sender,
                projectId: _project,
              ),
      );
  final auth = FirebaseAuth.instanceFor(app: app);
  if (_useEmulator && existing == null) {
    await auth.useAuthEmulator('10.0.2.2', 19099);
  }
  return IdentityRepository(auth, dio);
});

class IdentityRepository {
  IdentityRepository(this.auth, this._dio);

  final FirebaseAuth auth;
  final Dio _dio;
  final _provisionKeys = <String, String>{};
  final _deletionKeys = <String, String>{};

  Future<void> requestDeletion(String password) async {
    final user = auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || !user.emailVerified) {
      throw StateError('Verified session required.');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
    final proof = await user.getIdTokenResult(true);
    final token = proof.token;
    final authTime = proof.authTime;
    if (token == null ||
        authTime == null ||
        auth.currentUser?.uid != user.uid) {
      throw StateError('Fresh identity required.');
    }
    final key = _deletionKeys.putIfAbsent(user.uid, const Uuid().v4);
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/me/deletion',
      data: {
        'confirm': true,
        'reauthenticated_at': authTime.toUtc().toIso8601String(),
      },
      options: Options(
        followRedirects: false,
        headers: {
          ...androidBuildHeaders,
          'Authorization': 'Bearer $token',
          'Idempotency-Key': key,
        },
      ),
    );
    final data = response.data?['data'];
    if (response.statusCode != 202 ||
        data is! Map ||
        data['state'] != 'deleting') {
      throw StateError('Deletion was not confirmed.');
    }
    _deletionKeys.remove(user.uid);
    await auth.signOut();
  }

  Future<
    ({String email, String? displayName, String timezone, bool provisioned})
  >
  profile(User user, {CancelToken? cancelToken}) async {
    var provisioned = false;
    Future<Response<Map<String, dynamic>>> load(bool forceRefresh) async {
      final token = await user.getIdToken(forceRefresh);
      if (token == null ||
          auth.currentUser?.uid != user.uid ||
          (cancelToken?.isCancelled ?? false)) {
        throw StateError('Session changed.');
      }
      final headers = {
        ...androidBuildHeaders,
        'Authorization': 'Bearer $token',
      };
      try {
        return await _dio.get<Map<String, dynamic>>(
          '/api/v1/me',
          cancelToken: cancelToken,
          options: Options(headers: headers, followRedirects: false),
        );
      } on DioException catch (error) {
        final problem = error.response?.data;
        if (error.response?.statusCode != 403 ||
            problem is! Map ||
            problem['code'] != 'ACCOUNT_NOT_PROVISIONED' ||
            auth.currentUser?.uid != user.uid) {
          rethrow;
        }
      }
      final key = _provisionKeys.putIfAbsent(user.uid, const Uuid().v4);
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/me/provision',
        cancelToken: cancelToken,
        options: Options(
          headers: {...headers, 'Idempotency-Key': key},
          followRedirects: false,
        ),
      );
      provisioned = true;
      _provisionKeys.remove(user.uid);
      return response;
    }

    Response<Map<String, dynamic>> response;
    try {
      response = await load(false);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      response = await load(true);
    }
    final profile = response.data?['data'];
    if (profile is! Map ||
        profile['email'] is! String ||
        profile['timezone'] is! String ||
        auth.currentUser?.uid != user.uid) {
      throw StateError('Invalid profile.');
    }
    return (
      email: profile['email'] as String,
      displayName: profile['display_name'] is String
          ? (profile['display_name'] as String).trim()
          : null,
      timezone: profile['timezone'] as String,
      provisioned: provisioned,
    );
  }
}
