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
    this.onCommitted,
    this.transactionKeys,
  });

  final CancelToken? cancelToken;
  final void Function()? onCommitted;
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
    final store =
        method == 'POST' &&
            (path == '/api/v1/transactions' ||
                RegExp(r'^/api/v1/transactions/[a-fA-F0-9-]+/(correct|cancel)$')
                    .hasMatch(path))
        ? transactionKeys
        : null;
    final intent = jsonEncode([
      method,
      path,
      store == null ? data : _canonical(data),
    ]);
    final stableKey = store == null
        ? _pending.putIfAbsent(intent, () => key)
        : await store.acquire(intent, key);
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
      // A first-attempt validation failure guarantees this key has no committed write.
      if (store != null &&
          stableKey == key &&
          error.response?.statusCode == 422) {
        await _resolve(store, intent, stableKey);
      }
      rethrow;
    }
    if (store == null) {
      _pending.remove(intent);
    } else {
      await _resolve(store, intent, stableKey);
    }
    onCommitted?.call();
    return response;
  }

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
