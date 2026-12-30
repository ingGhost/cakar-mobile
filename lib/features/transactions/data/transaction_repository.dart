import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';
import '../../catalog/data/catalog_repository.dart';

final transactionRepositoryProvider =
    FutureProvider.autoDispose<TransactionRepository>(
      (ref) async =>
          TransactionRepository(await ref.watch(privateApiProvider.future)),
      retry: (_, _) => null,
    );

typedef HistoryFilter = ({
  String? month,
  String? from,
  String? to,
  String query,
  String? kind,
  String? category,
  String? wallet,
});
typedef HistoryPage = ({
  List<Entry> items,
  String? next,
  String income,
  String expense,
});
typedef Suggestions = ({
  List<CatalogItem> categories,
  List<CatalogItem> places,
  String? walletId,
});

class Receipt {
  Receipt.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      revision = row['revision'] as int;
  final String id;
  final int revision;
  String get tag => '"$id:$revision"';
}

class Entry {
  Entry.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      kind = row['kind'] as String,
      amount = row['amount'] as String,
      day = row['effective_date'] as String,
      source = row['source_kind'] as String,
      debtId =
          row['debt_id'] as String? ??
          (row['source_kind'] == 'debt' ? row['source_id'] as String? : null),
      billOccurrenceId = row['bill_occurrence_id'] as String?,
      revision = row['revision'] as int,
      wallet = row['wallet_id'] as String?,
      walletName = row['wallet_name'] as String?,
      category = row['category_id'] as String?,
      categoryName = row['category_name'] as String?,
      merchant = row['merchant_id'] as String?,
      merchantName = row['merchant_name'] as String?,
      icon = row['icon_key'] as String?,
      note = row['note'] as String?,
      receipt = row['receipt'] == null
          ? null
          : Receipt.fromJson(row['receipt'] as Map<String, dynamic>),
      linked = row['linked'] as bool? ?? false,
      voided = row['voided'] as bool? ?? false;
  final String id, kind, amount, day, source;
  final int revision;
  final String? debtId, billOccurrenceId;
  final String? wallet,
      walletName,
      category,
      categoryName,
      merchant,
      merchantName,
      icon,
      note;
  final Receipt? receipt;
  final bool linked, voided;
  bool get editable =>
      source == 'manual' &&
      wallet != null &&
      category != null &&
      categoryName != null &&
      !linked &&
      billOccurrenceId == null &&
      !voided &&
      ['income', 'expense'].contains(kind);
}

class TransactionRepository {
  TransactionRepository(this.api);
  final PrivateApi api;
  static const path = '/api/v1/transactions';

  Future<HistoryPage> history(HistoryFilter filter, String? cursor) async {
    final response = await api.request(
      'GET',
      path,
      query: {
        'month': ?filter.month,
        'from': ?filter.from,
        'to': ?filter.to,
        'kind': ?filter.kind,
        'category_id': ?filter.category,
        'wallet_id': ?filter.wallet,
        'cursor': ?cursor,
        if (filter.query.isNotEmpty) 'q': filter.query,
      },
    );
    final meta = response['meta'] as Map<String, dynamic>;
    return (
      items: List<Entry>.unmodifiable(
        (response['data'] as List).cast<Map<String, dynamic>>().map(
          Entry.fromJson,
        ),
      ),
      next: meta['next_cursor'] as String?,
      income: meta['income'] as String,
      expense: meta['expense'] as String,
    );
  }

  Future<Suggestions> suggestions(CatalogKind type) async {
    final data = (await api.request(
      'GET',
      '/api/v1/suggestions',
      query: {'type': type.name},
    ))['data'];
    List<CatalogItem> read(String key, CatalogKind kind) =>
        List<CatalogItem>.unmodifiable(
          (data[key] as List)
              .cast<Map<String, dynamic>>()
              .map((row) => CatalogItem.parse(row, kind))
              .where((item) => !item.archived),
        );
    return (
      categories: read('categories', type),
      places: read('merchants', CatalogKind.merchant),
      walletId: data['last_wallet_id'] as String?,
    );
  }

  Future<Entry> write(
    Map<String, Object?> input, {
    Entry? prior,
    bool cancel = false,
    String? confirmation,
  }) async {
    if ((prior != null && !prior.editable) || (prior == null && cancel)) {
      throw StateError('Use source correction');
    }
    final url = prior == null
        ? path
        : '$path/${prior.id}/${cancel ? 'cancel' : 'correct'}';
    final response = await api.mutate(
      'POST',
      url,
      {
        ...input,
        'revision': ?prior?.revision,
        if (cancel) 'remove_receipt': ?prior?.receipt?.tag,
      },
      const Uuid().v4(),
      confirmation,
    );
    return Entry.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<Uint8List> photo(Entry row) async {
    final response = await api.transport<List<int>>(
      'GET',
      '$path/${row.id}/receipt',
      responseType: ResponseType.bytes,
    );
    if (row.receipt == null ||
        response.headers.value('etag') != row.receipt!.tag) {
      throw StateError('Receipt changed');
    }
    return Uint8List.fromList(response.data!);
  }

  Future<void> attach(Entry row, Uint8List bytes, String key) async {
    await api.transport<Map<String, dynamic>>(
      'PUT',
      '$path/${row.id}/receipt',
      key: key,
      match: row.receipt?.tag,
      body: () => FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'receipt.${bytes.first == 0x89 ? 'png' : 'jpg'}',
        ),
        'revision': ?row.receipt?.revision,
      }),
    );
  }

  Future<void> removePhoto(Entry row, String key) async {
    await api.transport<void>(
      'DELETE',
      '$path/${row.id}/receipt',
      key: key,
      match: row.receipt!.tag,
    );
  }
}
