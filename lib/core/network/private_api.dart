import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_provider.dart';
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
  });

  final CancelToken? cancelToken;
  final void Function()? onCommitted;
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
    onCommitted?.call();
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
