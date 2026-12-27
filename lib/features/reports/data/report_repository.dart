import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/private_api.dart';

final reportRepositoryProvider = FutureProvider.autoDispose(
  (ref) async => ReportRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

typedef StatementQuery = ({String? month, String? wallet});
typedef CategoryQuery = ({String? month, String? category, int page});
typedef CategoryPage = ({
  String month,
  List<CategoryTotal> totals,
  List<CategoryPosting> postings,
  bool more,
});

class ReportRepository {
  const ReportRepository(this.api);
  final PrivateApi api;

  Future<CategoryPage> categories(CategoryQuery filter) async {
    final body = await api.request(
      'GET',
      '/api/v1/reports/categories',
      query: {
        'month': ?filter.month,
        'category_id': ?filter.category,
        'page': filter.page,
      },
    );
    final meta = body['meta'] as Map<String, dynamic>;
    return (
      month: meta['period'] as String,
      totals: (body['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(CategoryTotal.fromJson)
          .toList(growable: false),
      postings: ((meta['entries'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .map(CategoryPosting.fromJson)
          .toList(growable: false),
      more: meta['has_more'] as bool? ?? false,
    );
  }

  Future<List<ReportTotals>> trend(String? end) async {
    final body = await api.request(
      'GET',
      '/api/v1/reports/trend',
      query: {
        'from_month': end == null ? null : '${end.substring(0, 4)}-01',
        'to_month': end,
      }..removeWhere((_, value) => value == null),
    );
    return (body['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(ReportTotals.fromJson)
        .toList(growable: false);
  }

  Future<ReportTotals> summary(String? month) async {
    final body = await api.request(
      'GET',
      '/api/v1/reports/summary',
      query: {'month': ?month},
    );
    return ReportTotals.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Reconciliation> reconcile(StatementQuery filter) async {
    final body = await api.request(
      'GET',
      '/api/v1/reports/reconciliation',
      query: {'month': ?filter.month, 'wallet_id': ?filter.wallet},
    );
    return Reconciliation.fromJson(body['data'] as Map<String, dynamic>);
  }
}

class CategoryTotal {
  CategoryTotal.fromJson(Map<String, dynamic> row)
    : id = row['category_id'] as String,
      name = row['name'] as String,
      icon = row['icon_key'] as String,
      amount = row['amount'] as String;
  final String id, name, icon, amount;
}

class CategoryPosting {
  CategoryPosting.fromJson(Map<String, dynamic> row)
    : id = row['event_id'] as String,
      date = row['effective_date'] as String,
      amount = row['amount'] as String,
      reversal = row['type'] == 'reversal';
  final String id, date, amount;
  final bool reversal;
}

class ReportTotals {
  ReportTotals.fromJson(Map<String, dynamic> row)
    : month = row['month'] as String,
      income = row['income'] as String,
      expense = row['expense'] as String,
      net = row['net'] as String,
      closing = row['month_end_balance'] as String;
  final String month, income, expense, net, closing;
}

class Reconciliation {
  Reconciliation.fromJson(Map<String, dynamic> row)
    : month = row['period'] as String,
      opening = row['opening_cash'] as String,
      closing = row['closing_cash'] as String,
      change = row['cash_change'] as String,
      income = row['income'] as String,
      expense = row['expense'] as String,
      principal = row['principal_net'] as String,
      openingMovements = row['opening_movements'] as String,
      adjustment = row['adjustments'] as String,
      transfer = row['transfer_net'] as String,
      difference = row['difference'] as String;
  final String month,
      opening,
      closing,
      change,
      income,
      expense,
      principal,
      openingMovements,
      adjustment,
      transfer,
      difference;
}
