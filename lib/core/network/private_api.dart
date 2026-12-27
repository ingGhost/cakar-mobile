import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_provider.dart';
import '../../features/identity/data/app_access.dart';
import '../../features/identity/data/identity_repository.dart';

final privateApiProvider = FutureProvider.autoDispose<PrivateApi>((ref) async {
  final dio = ref.watch(dioProvider);
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final identity = await ref.watch(identityRepositoryProvider.future);
  final user = identity.auth.currentUser;
  if (user == null) throw StateError('Private session is unavailable.');
  final subscription = identity.auth.authStateChanges().listen((current) {
    if (current?.uid != user.uid && ref.mounted) {
      cancel.cancel();
      ref.invalidateSelf();
    }
  });
  ref.onDispose(subscription.cancel);
  return PrivateApi(
    dio,
    (refresh) async {
      if (identity.auth.currentUser?.uid != user.uid) return null;
      final token = await user.getIdToken(refresh);
      return identity.auth.currentUser?.uid == user.uid ? token : null;
    },
    cancelToken: cancel,
    onRejected: () async {
      if (identity.auth.currentUser?.uid == user.uid) {
        await identity.auth.signOut();
      }
    },
  );
});

class PrivateApi {
  PrivateApi(this._dio, this._token, {this.cancelToken, this.onRejected});

  final CancelToken? cancelToken;
  final Future<void> Function()? onRejected;

  final Dio _dio;
  final Future<String?> Function(bool refresh) _token;
  final _pending = <String, String>{};

  Future<Map<String, dynamic>> mutate(
    String method,
    String path,
    Map<String, Object?> data,
    String key,
    String? confirmation,
  ) async {
    final intent = jsonEncode([method, path, data]);
    final stableKey = _pending.putIfAbsent(intent, () => key);
    final response = await request(
      method,
      path,
      data: data,
      key: stableKey,
      confirmation: confirmation,
    );
    _pending.remove(intent);
    return response;
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, Object?>? data,
    Map<String, Object?>? query,
    String? key,
    String? confirmation,
  }) async {
    Future<Map<String, dynamic>> send(bool refresh) async {
      final token = await _token(refresh);
      if (token == null) throw StateError('Private session changed.');
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          followRedirects: false,
          headers: {
            ...androidBuildHeaders,
            'Authorization': 'Bearer $token',
            'Idempotency-Key': ?key,
            'X-Balance-Confirmation': ?confirmation,
          },
        ),
      );
      return response.data!;
    }

    try {
      return await send(false);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      try {
        return await send(true);
      } on DioException catch (retry) {
        if (retry.response?.statusCode == 401) await onRejected?.call();
        rethrow;
      }
    }
  }
}
