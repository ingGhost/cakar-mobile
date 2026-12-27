import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';

enum CatalogKind {
  expense,
  income,
  merchant;

  String get collection => this == merchant ? 'merchants' : 'categories';
}

typedef CatalogFilter = ({CatalogKind kind, String query, bool archived});
typedef CatalogPage = ({List<CatalogItem> items, bool hasMore});

final class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.icon,
    required this.archived,
  });
  final String id, name, icon;
  final CatalogKind kind;
  final bool archived;

  factory CatalogItem.parse(Map<String, dynamic> data, CatalogKind kind) {
    if (kind != CatalogKind.merchant && data['type'] != kind.name) {
      throw const FormatException('Unexpected category type');
    }
    return CatalogItem(
      id: data['id'] as String,
      name: data['name'] as String,
      kind: kind,
      icon: kind == CatalogKind.merchant
          ? 'store'
          : data['icon_key'] as String? ?? 'tag',
      archived: data['archived'] as bool,
    );
  }
}

final catalogRepositoryProvider = FutureProvider.autoDispose<CatalogRepository>(
  (ref) async => CatalogRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

class CatalogRepository {
  CatalogRepository(this.api);
  final PrivateApi api;

  Future<CatalogPage> list(CatalogFilter filter, int page) async {
    final kind = filter.kind;
    final body = await api.request(
      'GET',
      '/api/v1/${kind.collection}',
      query: {
        if (kind != CatalogKind.merchant) ...{
          'type': kind.name,
          'include_archived': filter.archived ? '1' : '0',
        },
        if (filter.query.isNotEmpty) 'q': filter.query,
        'page': page,
      },
    );
    final items = (body['data'] as List).cast<Map<String, dynamic>>().map(
      (row) => CatalogItem.parse(row, kind),
    );
    return (
      items: List<CatalogItem>.unmodifiable(
        items.where((item) => filter.archived || !item.archived),
      ),
      hasMore: body['meta']['has_more'] as bool,
    );
  }

  Future<CatalogItem> save(
    CatalogKind kind, {
    CatalogItem? item,
    String? name,
    String? icon,
    String? action,
  }) async {
    final root = '/api/v1/${kind.collection}';
    final path = item == null ? root : '$root/${item.id}';
    final result = await api.mutate(
      item != null && action == null ? 'PATCH' : 'POST',
      action == null ? path : '$path/$action',
      {
        'name': ?name,
        'icon_key': ?icon,
        if (item == null && kind != CatalogKind.merchant) 'type': kind.name,
      },
      const Uuid().v4(),
      null,
    );
    return CatalogItem.parse(result['data'] as Map<String, dynamic>, kind);
  }
}
