import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../identity/data/app_access.dart';
import '../../identity/data/identity_repository.dart';

class Wallet {
  Wallet.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      type = json['type'] as String,
      balance = json['balance'] as String,
      openingDate = json['opening_date'] as String,
      archived = json['archived'] as bool,
      revision = json['revision'] as int;

  final String id;
  final String name;
  final String type;
  final String balance;
  final String openingDate;
  final bool archived;
  final int revision;
}

typedef WalletList = ({List<Wallet> wallets, String total, bool hasMore});
typedef WalletDetail = ({
  Wallet wallet,
  String openingBalance,
  List<Map<String, dynamic>> history,
});

final walletRepositoryProvider = FutureProvider.autoDispose<WalletRepository>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final identity = await ref.watch(identityRepositoryProvider.future);
  final user = identity.auth.currentUser;
  if (user == null) throw StateError('Wallet session is unavailable.');
  return WalletRepository(dio, (refresh) async {
    if (identity.auth.currentUser?.uid != user.uid) return null;
    final token = await user.getIdToken(refresh);
    return identity.auth.currentUser?.uid == user.uid ? token : null;
  });
});

class WalletRepository {
  WalletRepository(this._dio, this._token);

  final Dio _dio;
  final Future<String?> Function(bool refresh) _token;
  final _pending = <String, String>{};

  Future<WalletList> list({bool includeArchived = false, int page = 1}) async {
    final body = await _call(
      'GET',
      '/api/v1/wallets',
      query: {'include_archived': includeArchived ? '1' : '0', 'page': page},
    );
    final meta = body['meta'] as Map<String, dynamic>;
    return (
      wallets: (body['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(Wallet.fromJson)
          .toList(growable: false),
      total: meta['total_balance'] as String,
      hasMore: meta['has_more'] as bool,
    );
  }

  Future<WalletDetail> detail(String id) async {
    final body = await _call('GET', '/api/v1/wallets/$id');
    final meta = body['meta'] as Map<String, dynamic>;
    return (
      wallet: Wallet.fromJson(body['data'] as Map<String, dynamic>),
      openingBalance: meta['opening_balance'] as String,
      history: (meta['history'] as List).cast<Map<String, dynamic>>(),
    );
  }

  Future<List<Wallet>> activeWallets() async {
    final wallets = <Wallet>[];
    var page = 1;
    while (true) {
      final batch = await list(page: page++);
      wallets.addAll(batch.wallets);
      if (!batch.hasMore) return wallets;
    }
  }

  Future<void> write(
    String operation,
    Map<String, Object?> data,
    String key, {
    String? id,
    String? confirmation,
  }) async {
    final path = switch (operation) {
      'create' => '/api/v1/wallets',
      'update' => '/api/v1/wallets/$id',
      _ => '/api/v1/wallets/$id/$operation',
    };
    await _mutate(
      operation == 'update' ? 'PATCH' : 'POST',
      path,
      data,
      key,
      confirmation,
    );
  }

  Future<void> move(
    String kind,
    String operation,
    Map<String, Object?> data,
    String key, {
    String? id,
    String? confirmation,
  }) {
    final root = kind == 'transfer'
        ? '/api/v1/transfers'
        : '/api/v1/adjustments';
    final path = operation == 'create' ? root : '$root/$id/$operation';
    return _mutate('POST', path, data, key, confirmation);
  }

  Future<void> _mutate(
    String method,
    String path,
    Map<String, Object?> data,
    String key,
    String? confirmation,
  ) async {
    final intent = jsonEncode([method, path, data]);
    final stableKey = _pending.putIfAbsent(intent, () => key);
    await _call(
      method,
      path,
      data: data,
      key: stableKey,
      confirmation: confirmation,
    );
    _pending.remove(intent);
  }

  Future<Map<String, dynamic>> _call(
    String method,
    String path, {
    Map<String, Object?>? data,
    Map<String, Object?>? query,
    String? key,
    String? confirmation,
  }) async {
    Future<Map<String, dynamic>> send(bool refresh) async {
      final token = await _token(refresh);
      if (token == null) throw StateError('Wallet session changed.');
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: query,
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
      return send(true);
    }
  }
}
