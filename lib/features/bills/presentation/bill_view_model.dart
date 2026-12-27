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
