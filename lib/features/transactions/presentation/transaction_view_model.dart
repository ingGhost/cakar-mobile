import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../catalog/data/catalog_repository.dart';
import '../data/transaction_repository.dart';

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
