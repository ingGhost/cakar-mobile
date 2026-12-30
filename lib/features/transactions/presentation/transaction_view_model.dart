import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../catalog/data/catalog_repository.dart';
import '../../reports/presentation/dashboard_view_model.dart';
import '../../wallets/presentation/wallet_view_model.dart';
import '../data/transaction_repository.dart';

void refreshFinancialActivity(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(walletListProvider);
  ref.invalidate(walletDetailProvider);
  ref.invalidate(historyProvider);
}

final historyProvider = FutureProvider.autoDispose
    .family<HistoryPage, ({HistoryFilter filter, String? cursor})>((
      ref,
      request,
    ) async {
      final repo = await ref.watch(transactionRepositoryProvider.future);
      return repo.history(request.filter, request.cursor);
    }, retry: (_, _) => null);

final suggestionsProvider = FutureProvider.autoDispose
    .family<Suggestions, CatalogKind>((ref, kind) async {
      final repo = await ref.watch(transactionRepositoryProvider.future);
      return repo.suggestions(kind);
    }, retry: (_, _) => null);
