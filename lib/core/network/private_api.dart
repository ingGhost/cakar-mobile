import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_provider.dart';
import 'pending_transaction_keys.dart';
import '../../features/identity/data/app_access.dart';
import '../../features/identity/data/identity_repository.dart';

final privateMutationProvider = NotifierProvider<PrivateMutation, int>(
  PrivateMutation.new,
);

class PrivateMutation extends Notifier<int> {
  @override
  int build() => 0;
  void committed() => state++;
}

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
    transactionKeys: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidPendingTransactionKeys(
            origin: dio.options.baseUrl,
            uid: user.uid,
          )
        : null,
    onCommitted: () {
      if (ref.mounted) ref.read(privateMutationProvider.notifier).committed();
    },
    onAccessChanged: () {
      if (ref.mounted && identity.auth.currentUser?.uid == user.uid) {
        ref.invalidate(appAccessLoaderProvider);
      }
    },
    onRejected: () async {
      if (identity.auth.currentUser?.uid == user.uid) {
        await identity.auth.signOut();
      }
    },
  );
});

class PrivateApi {
  PrivateApi(
    this._dio,
    this._token, {
    this.cancelToken,
    this.onRejected,
    this.onAccessChanged,
    this.onCommitted,
    this.transactionKeys,
  });

  final CancelToken? cancelToken;
  final void Function()? onCommitted;
  final void Function()? onAccessChanged;
  final Future<void> Function()? onRejected;
  final PendingTransactionKeys? transactionKeys;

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
    final store = _ledgerPath.hasMatch(path) ? transactionKeys : null;
    final intent = jsonEncode([method, path, _canonical(data)]);
    final proposed = _pending[intent] ?? key;
    final stableKey = await store?.acquire(intent, proposed) ?? proposed;
    if (store == null) _pending[intent] = stableKey;
    final Map<String, dynamic> response;
    try {
      response = await request(
        method,
        path,
        data: data,
        key: stableKey,
        confirmation: confirmation,
      );
    } on DioException catch (error) {
      // The server binds a balance challenge to the original operation UUID.
      // A rejected preview has no posting, so it needs only an in-memory key.
      if (error.response?.statusCode == 422) {
        final problem = error.response?.data;
        if (problem is Map && problem['confirmation_token'] is String) {
          _pending[intent] = stableKey;
        } else {
          _pending.remove(intent);
        }
        if (store != null && stableKey == proposed) {
          await _resolve(store, intent, stableKey);
        }
      }
      rethrow;
    }
    _pending.remove(intent);
    if (store != null) await _resolve(store, intent, stableKey);
    onCommitted?.call();
    return response;
  }

  static final _ledgerPath = RegExp(
    r'^/api/v1/(transactions|wallets|transfers|adjustments|debts|bill-templates|bill-occurrences|bill-payments)(/|$)',
  );

  static Object? _canonical(Object? value) {
    if (value is Map<String, Object?>) {
      return {
        for (final key in value.keys.toList()..sort())
          key: _canonical(value[key]),
      };
    }
    if (value is List) return value.map(_canonical).toList();
    return value;
  }

  static Future<void> _resolve(
    PendingTransactionKeys store,
    String intent,
    String key,
  ) async {
    try {
      await store.resolve(intent, key);
    } on PlatformException {
      // Retain the request identity if cleanup fails. The server result still stands.
    }
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, Object?>? data,
    Map<String, Object?>? query,
    String? key,
    String? confirmation,
  }) async {
    final response = await transport<Map<String, dynamic>>(
      method,
      path,
      query: query,
      key: key,
      confirmation: confirmation,
      body: () => data,
    );
    return response.data!;
  }

  void _checkAccess(DioException error) {
    final response = error.response;
    if (response == null ||
        (response.statusCode != 403 && response.statusCode != 503)) {
      return;
    }
    // Receipt downloads also return RFC 9457 problems, delivered as bytes.
    Object? problem = response.data;
    if (problem is List<int> && problem.length <= 16384) {
      try {
        problem = jsonDecode(utf8.decode(problem));
      } on FormatException {
        return;
      }
    }
    if (problem is! Map) return;
    final blocked = switch (response.statusCode) {
      503 => problem['code'] == 'MAINTENANCE_MODE',
      403 => const {
        'APP_UPDATE_REQUIRED',
        'ACCOUNT_UNAVAILABLE',
        'ACCOUNT_DISABLED',
      }.contains(problem['code']),
      _ => false,
    };
    if (blocked) onAccessChanged?.call();
  }

  Future<Response<T>> transport<T>(
    String method,
    String path, {
    Map<String, Object?>? query,
    String? key,
    String? confirmation,
    String? match,
    Object? Function()? body,
    ResponseType responseType = ResponseType.json,
  }) async {
    Future<Response<T>> send(bool refresh) async {
      final token = await _token(refresh);
      if (token == null) throw StateError('Private session changed.');
      return _dio.request<T>(
        path,
        data: body?.call(),
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          responseType: responseType,
          followRedirects: false,
          headers: {
            ...androidBuildHeaders,
            'If-Match': ?match,
            'Authorization': 'Bearer $token',
            'Idempotency-Key': ?key,
            'X-Balance-Confirmation': ?confirmation,
          },
        ),
      );
    }

    try {
      return await send(false);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        _checkAccess(error);
        rethrow;
      }
      try {
        return await send(true);
      } on DioException catch (retry) {
        _checkAccess(retry);
        if (retry.response?.statusCode == 401) await onRejected?.call();
        rethrow;
      }
    }
  }
}
