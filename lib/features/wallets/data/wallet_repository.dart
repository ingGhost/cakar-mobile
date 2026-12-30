import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/private_api.dart';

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

class WalletAccess {
  WalletAccess.fromJson(List<dynamic> rows) {
    for (final row in rows.cast<Map<String, dynamic>>()) {
      final key = row['key'] as String;
      if (!key.startsWith('wallets.')) continue;
      if (_allowed.containsKey(key)) throw const FormatException();
      _allowed[key] = row['allowed'] as bool;
      if (key == 'wallets.create') {
        _atLimit = row['reason'] == 'QUOTA_EXCEEDED';
      }
    }
  }

  final _allowed = <String, bool>{};
  bool _atLimit = false;
  bool get atLimit => _atLimit;
  bool allows(String action) => _allowed['wallets.$action'] == true;
}

final walletRepositoryProvider = FutureProvider.autoDispose<WalletRepository>(
  (ref) async => WalletRepository(await ref.watch(privateApiProvider.future)),
);

class WalletRepository {
  WalletRepository(this.api);
  final PrivateApi api;
  Future<WalletAccess> access() async {
    final body = await api.request('GET', '/api/v1/entitlements');
    return WalletAccess.fromJson(body['data'] as List);
  }

  Future<WalletList> list({bool includeArchived = false, int page = 1}) async {
    final body = await api.request(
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
    final body = await api.request('GET', '/api/v1/wallets/$id');
    final meta = body['meta'] as Map<String, dynamic>;
    return (
      wallet: Wallet.fromJson(body['data'] as Map<String, dynamic>),
      openingBalance: meta['opening_balance'] as String,
      history: (meta['history'] as List).cast<Map<String, dynamic>>(),
    );
  }

  Future<Wallet> write(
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
    final result = await api.mutate(
      operation == 'update' ? 'PATCH' : 'POST',
      path,
      data,
      key,
      confirmation,
    );
    return Wallet.fromJson(result['data'] as Map<String, dynamic>);
  }

  Future<void> move(
    String kind,
    String operation,
    Map<String, Object?> data,
    String key, {
    String? id,
    String? confirmation,
  }) async {
    final root = kind == 'transfer'
        ? '/api/v1/transfers'
        : '/api/v1/adjustments';
    final path = operation == 'create' ? root : '$root/$id/$operation';
    await api.mutate('POST', path, data, key, confirmation);
  }
}
