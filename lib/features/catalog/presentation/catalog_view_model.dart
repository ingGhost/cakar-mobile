import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalog_repository.dart';

final catalogPageProvider = FutureProvider.autoDispose
    .family<CatalogPage, ({CatalogFilter filter, int page})>((
      ref,
      request,
    ) async {
      final repository = await ref.watch(catalogRepositoryProvider.future);
      return repository.list(request.filter, request.page);
    }, retry: (_, _) => null);
