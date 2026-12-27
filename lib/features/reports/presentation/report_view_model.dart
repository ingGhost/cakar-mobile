import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/report_repository.dart';

final categoriesReportProvider = FutureProvider.autoDispose
    .family<CategoryPage, CategoryQuery>(
      (ref, query) async =>
          (await ref.watch(reportRepositoryProvider.future)).categories(query),
      retry: (_, _) => null,
    );
final trendReportProvider = FutureProvider.autoDispose
    .family<List<ReportTotals>, String?>(
      (ref, month) async =>
          (await ref.watch(reportRepositoryProvider.future)).trend(month),
      retry: (_, _) => null,
    );
final summaryReportProvider = FutureProvider.autoDispose
    .family<ReportTotals, String?>(
      (ref, month) async =>
          (await ref.watch(reportRepositoryProvider.future)).summary(month),
      retry: (_, _) => null,
    );
final reconciliationProvider = FutureProvider.autoDispose
    .family<Reconciliation, StatementQuery>(
      (ref, query) async =>
          (await ref.watch(reportRepositoryProvider.future)).reconcile(query),
      retry: (_, _) => null,
    );

BigInt largestMagnitude(Iterable<String> values) => values
    .map((s) => BigInt.parse(s).abs())
    .fold(BigInt.zero, (max, amount) => amount > max ? amount : max);

double barFraction(String value, BigInt scale) {
  if (scale == BigInt.zero) return 0;
  // Scale while still in integer arithmetic so arbitrary totals never overflow a double.
  return ((BigInt.parse(value).abs() * BigInt.from(10000)) ~/ scale).toInt() /
      10000;
}
