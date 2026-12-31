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
      note = row['note'] as String?,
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
  final String? note, wallet, debt, due, target, estimate, left;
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

  Future<BillPayments> history(String id, int page) async {
    final result = await api.request(
      'GET',
      '$occurrences/$id/payments',
      query: {'page': page},
    );
    return (
      items: List<BillPayment>.unmodifiable(
        (result['data'] as List).cast<Map<String, dynamic>>().map(
          BillPayment.fromJson,
        ),
      ),
      more: result['meta']['has_more'] as bool,
    );
  }

  Future<BillPayment> pay(
    Occurrence row,
    Map<String, Object?> data,
    String? proof,
  ) async {
    final method = data.containsKey('transaction_id') ? 'link' : 'payments';
    final result = await api.mutate(
      'POST',
      '$occurrences/${row.id}/$method',
      {...data, 'revision': row.revision},
      const Uuid().v4(),
      proof,
    );
    return BillPayment.fromJson(result['data'] as Map<String, dynamic>);
  }

  Future<Schedule> template(String id) async {
    final response = await api.request('GET', '$schedules/$id');
    final result = Schedule.fromJson(response['data'] as Map<String, dynamic>);
    if (result.id != id) throw StateError('Unexpected schedule');
    return result;
  }

  Future<SchedulePage> templates(int page) async {
    final body = await api.request('GET', schedules, query: {'page': page});
    return (
      items: (body['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(Schedule.fromJson)
          .toList(growable: false),
      more: body['meta']['has_more'] as bool,
    );
  }

  Future<void> change(
    Schedule schedule,
    String action,
    Map<String, Object?> fields,
  ) async {
    final editing = action == 'edit';
    await api.mutate(
      editing ? 'PATCH' : 'POST',
      '$schedules/${schedule.id}${editing ? "" : "/$action"}',
      {...fields, 'revision': schedule.revision},
      const Uuid().v4(),
      null,
    );
  }

  Future<List<Occurrence>> remaining(Schedule schedule) async {
    final items = <Occurrence>[];
    for (int page = 1; page <= 2; page++) {
      final body = await api.request(
        'GET',
        occurrences,
        query: {'template_id': schedule.id, 'page': page, 'per_page': 100},
      );
      items.addAll(
        (body['data'] as List).cast<Map<String, dynamic>>().map(
          Occurrence.fromJson,
        ),
      );
      if (body['meta']['has_more'] != true) break;
    }
    if (items.length != schedule.count ||
        items.map((e) => e.id).toSet().length != items.length ||
        items.any(
          (e) =>
              e.template != schedule.id ||
              e.templateRevision != schedule.revision,
        )) {
      throw StateError('Schedule changed');
    }
    return items.where((e) => e.status != 'paid').toList(growable: false);
  }

  Future<BillPayment> payoff(
    Schedule schedule,
    Map<String, Object?> body,
    String? proof,
  ) async {
    final response = await api.mutate(
      'POST',
      '$schedules/${schedule.id}/early-payoff',
      {...body, 'revision': schedule.revision},
      const Uuid().v4(),
      proof,
    );
    return BillPayment.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<BillPayment> undo(BillPayment payment, String? proof) async {
    final action = payment.kind == 'linked' ? 'unlink' : 'cancel';
    final response = await api.mutate(
      'POST',
      '/api/v1/bill-payments/${payment.id}/$action',
      {'revision': payment.revision},
      const Uuid().v4(),
      proof,
    );
    return BillPayment.fromJson(response['data'] as Map<String, dynamic>);
  }
}

typedef SchedulePage = ({List<Schedule> items, bool more});

class Schedule {
  Schedule.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      name = row['name'] as String,
      kind = row['kind'] as String,
      status = row['status'] as String,
      category = row['category_id'] as String,
      wallet = row['wallet_id'] as String?,
      note = row['note'] as String?,
      end = row['end_month'] as String?,
      start = row['start_month'] as String,
      count = row['period_count'] as int?,
      revision = row['revision'] as int,
      day = row['due_day'] as int?,
      estimate = row['estimate'] as String?;
  final String id, name, kind, status, category, start;
  final String? wallet, note, end, estimate;
  final int revision;
  final int? count, day;
}

typedef BillPayments = ({List<BillPayment> items, bool more});

class BillPayment {
  BillPayment.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      kind = row['kind'] as String,
      amount = row['amount'] as String,
      date = row['effective_date'] as String,
      revision = row['revision'] as int,
      portions = Map.unmodifiable({
        for (final item in (row['allocations'] as List))
          item['occurrence_id'] as String: item['amount'] as String,
      });
  final String id, kind, amount, date;
  final Map<String, String> portions;
  final int revision;
}
