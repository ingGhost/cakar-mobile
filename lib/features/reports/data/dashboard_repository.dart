import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/private_api.dart';
import '../../transactions/data/transaction_repository.dart';

final dashboardRepositoryProvider = FutureProvider.autoDispose(
  (ref) async =>
      DashboardRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

class DashboardRepository {
  const DashboardRepository(this.api);
  final PrivateApi api;

  Future<Dashboard> read(String? month) async {
    final response = await api.request(
      'GET',
      '/api/v1/dashboard',
      query: {'month': ?month},
    );
    return Dashboard.fromJson(response['data'] as Map<String, dynamic>);
  }
}

class Dashboard {
  Dashboard.fromJson(Map<String, dynamic> row)
    : month = row['month'] as String,
      currentMonth = row['current_month'] as String,
      asOf = row['balance_as_of'] as String,
      cash = row['current_wallet_total'] as String,
      available = row['available_estimate'] as String,
      income = row['income'] as String,
      expense = row['expense'] as String,
      payable = row['debt_remaining'] as String,
      receivable = row['receivable_remaining'] as String,
      obligations = row['current_month_remaining_estimate'] as String,
      estimated = row['estimated_obligation_count'] as int,
      unknown = row['unknown_obligation_count'] as int,
      arrears = row['arrears_known_amount'] as String,
      arrearsUnknown = row['arrears_unknown_count'] as int,
      recent = List<Entry>.unmodifiable(
        (row['recent_transactions'] as List).cast<Map<String, dynamic>>().map(
          Entry.fromJson,
        ),
      );

  final String month, currentMonth, asOf, cash, available, income, expense;
  final String payable, receivable, obligations, arrears;
  final int estimated, unknown, arrearsUnknown;
  final List<Entry> recent;
}
