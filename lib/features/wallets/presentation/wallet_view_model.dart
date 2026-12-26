import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wallet_repository.dart';

final walletListProvider = FutureProvider.autoDispose
    .family<WalletList, ({bool includeArchived, int page})>((
      ref,
      filter,
    ) async {
      final repository = await ref.watch(walletRepositoryProvider.future);
      return repository.list(
        includeArchived: filter.includeArchived,
        page: filter.page,
      );
    });

final walletDetailProvider = FutureProvider.autoDispose
    .family<WalletDetail, String>((ref, id) async {
      final repository = await ref.watch(walletRepositoryProvider.future);
      return repository.detail(id);
    });
