import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';

final billRepositoryProvider = FutureProvider.autoDispose(
  (ref) async => BillRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

typedef BillQuery = ({String? month, bool arrears, String? template, int page});
typedef BillPage = ({
  List<Occurrence> items,
  bool more,
  String paid,
  String total,
  String remaining,
  int unknown,
  int estimated,
});

class Occurrence {
  Occurrence.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      name = row['name'] as String,
      kind = row['kind'] as String,
      template = row['template_id'] as String,
      period = row['period'] as String,
      wallet = row['wallet_id'] as String?,
      category = row['category_id'] as String,
      debt = row['debt_id'] as String?,
      due = row['due_date'] as String?,
      target = row['actual_target'] as String?,
      estimate = row['estimated_amount'] as String?,
      paid = row['paid_amount'] as String,
      left = row['remaining'] as String?,
      status = row['status'] as String,
      overdue = row['overdue'] as bool,
      revision = row['revision'] as int,
      templateRevision = row['template_revision'] as int,
      count = row['period_count'] as int?,
      position = row['position'] as int?,
      settled = row['paid_periods'] as int;
  final String id, name, kind, template, period, category, paid, status;
  final String? wallet, debt, due, target, estimate, left;
  final int revision, templateRevision, settled;
  final int? count, position;
  final bool overdue;
}

class BillRepository {
  BillRepository(this.api);
  final PrivateApi api;
  static const schedules = '/api/v1/bill-templates';
  static const occurrences = '/api/v1/bill-occurrences';
  Future<BillPage> list(BillQuery filter) async {
    final response = await api.request(
      'GET',
      occurrences,
      query: {
        'month': ?filter.month,
        'template_id': ?filter.template,
        'page': filter.page,
        'include_arrears': filter.arrears,
      },
    );
    final meta = response['meta'] as Map<String, dynamic>;
    return (
      items: List<Occurrence>.unmodifiable(
        (response['data'] as List).cast<Map<String, dynamic>>().map(
          Occurrence.fromJson,
        ),
      ),
      more: meta['has_more'] as bool,
      paid: meta['paid'] as String,
      total: meta['total_amount'] as String,
      remaining: meta['remaining'] as String,
      unknown: meta['unknown'] as int,
      estimated: meta['estimated'] as int,
    );
  }

  Future<Occurrence> detail(String id) async => Occurrence.fromJson(
    (await api.request('GET', '$occurrences/$id'))['data']
        as Map<String, dynamic>,
  );
  Future<String> create(Map<String, Object?> body) async {
    final result = await api.mutate(
      'POST',
      schedules,
      body,
      const Uuid().v4(),
      null,
    );
    return result['data']['id'] as String;
  }

  Future<void> edit(Occurrence row, Map<String, Object?> body) async {
    await api.mutate(
      'PATCH',
      '$occurrences/${row.id}',
      {...body, 'revision': row.revision},
      const Uuid().v4(),
      null,
    );
  }
}
