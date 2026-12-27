import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/debt_repository.dart';

final loansProvider = FutureProvider.autoDispose
    .family<DebtPage<Loan>, LoanFilter>(
      (ref, filter) async =>
          (await ref.watch(debtRepositoryProvider.future)).loans(filter),
      retry: (_, _) => null,
    );
final loanProvider = FutureProvider.autoDispose.family<Loan, String>(
  (ref, id) async =>
      (await ref.watch(debtRepositoryProvider.future)).detail(id),
  retry: (_, _) => null,
);
final paymentsProvider = FutureProvider.autoDispose
    .family<DebtPage<Instalment>, ({String id, int page})>(
      (ref, query) async =>
          (await ref.watch(debtRepositoryProvider.future))
              .payments(query.id, query.page),
      retry: (_, _) => null,
    );
