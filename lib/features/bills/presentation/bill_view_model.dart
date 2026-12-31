import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bill_repository.dart';

final checklistProvider = FutureProvider.autoDispose
    .family<BillPage, BillQuery>(
      (ref, query) async =>
          (await ref.watch(billRepositoryProvider.future)).list(query),
      retry: (_, _) => null,
    );
final occurrenceProvider = FutureProvider.autoDispose
    .family<Occurrence, String>(
      (ref, id) async =>
          (await ref.watch(billRepositoryProvider.future)).detail(id),
      retry: (_, _) => null,
    );

final billPaymentsProvider = FutureProvider.autoDispose
    .family<BillPayments, ({String id, int page})>(
      (ref, q) async =>
          (await ref.watch(billRepositoryProvider.future))
              .history(q.id, q.page),
      retry: (_, _) => null,
    );

final schedulesProvider = FutureProvider.autoDispose.family<SchedulePage, int>(
  (ref, page) async =>
      (await ref.watch(billRepositoryProvider.future)).templates(page),
  retry: (_, _) => null,
);
final scheduleDetailProvider = FutureProvider.autoDispose
    .family<Schedule, String>(
      (ref, id) async =>
          (await ref.watch(billRepositoryProvider.future)).template(id),
      retry: (_, _) => null,
    );

final remainingProvider = FutureProvider.autoDispose
    .family<List<Occurrence>, Schedule>(
      (ref, schedule) async =>
          (await ref.watch(billRepositoryProvider.future)).remaining(schedule),
      retry: (_, _) => null,
    );

List<Map<String, Object>> payoffParts(
  List<Occurrence> rows,
  Map<String, String> targets,
) {
  final parts = <Map<String, Object>>[];
  for (final row in rows) {
    final target = row.target ?? targets[row.id] ?? '';
    if (!RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(target)) {
      throw const FormatException();
    }
    final balance = BigInt.parse(target) - BigInt.parse(row.paid);
    if (balance <= BigInt.zero) throw const FormatException();
    parts.add({
      'occurrence_id': row.id,
      'amount': balance.toString(),
      'confirmed_target': target,
      'revision': row.revision,
    });
  }
  if (parts.isEmpty) throw const FormatException();
  return parts;
}
