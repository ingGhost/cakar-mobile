import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';

final debtRepositoryProvider = FutureProvider.autoDispose(
  (ref) async => DebtRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

class Loan {
  Loan.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      kind = row['kind'] as String,
      party = row['party'] as String,
      origin = row['origin_kind'] as String,
      date = row['origin_date'] as String,
      wallet = row['wallet_id'] as String?,
      due = row['due_date'] as String?,
      note = row['note'] as String?,
      principal = row['principal'] as String,
      remaining = row['remaining'] as String,
      paid = row['paid'] as String,
      status = row['status'] as String,
      overdue = row['overdue'] as bool,
      revision = row['revision'] as int;

  final String id,
      kind,
      party,
      origin,
      date,
      principal,
      remaining,
      paid,
      status;
  final String? wallet, due, note;
  final bool overdue;
  final int revision;
}

class Instalment {
  Instalment.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      wallet = row['wallet_id'] as String,
      billOccurrenceId = row['bill_occurrence_id'] as String?,
      principal = row['principal'] as String,
      fee = row['fee'] as String,
      note = row['note'] as String?,
      date = row['effective_date'] as String,
      revision = row['revision'] as int;
  final String id, wallet, principal, fee, date;
  final String? note, billOccurrenceId;
  final int revision;
}

typedef LoanFilter = ({String kind, String? status, int page});
typedef DebtPage<T> = ({List<T> rows, bool more});

class DebtRepository {
  DebtRepository(this.api);
  final PrivateApi api;
  static const path = '/api/v1/debts';

  Future<DebtPage<T>> _page<T>(
    String url,
    Map<String, Object?> params,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final result = await api.request('GET', url, query: params);
    return (
      rows: List<T>.unmodifiable(
        (result['data'] as List).cast<Map<String, dynamic>>().map(parse),
      ),
      more: result['meta']['has_more'] as bool,
    );
  }

  Future<DebtPage<Loan>> loans(LoanFilter filter) => _page(path, {
    'kind': filter.kind,
    'status': ?filter.status,
    'page': filter.page,
  }, Loan.fromJson);
  Future<DebtPage<Instalment>> payments(String id, int page) =>
      _page('$path/$id/payments', {'page': page}, Instalment.fromJson);
  Future<Loan> detail(String id) async => Loan.fromJson(
    (await api.request('GET', '$path/$id'))['data'] as Map<String, dynamic>,
  );

  Future<Loan> create(Map<String, Object?> body, String? proof) async {
    final result = await api.mutate(
      'POST',
      path,
      body,
      const Uuid().v4(),
      proof,
    );
    return Loan.fromJson(result['data'] as Map<String, dynamic>);
  }

  Future<Loan> change(
    Loan loan,
    Map<String, Object?>? input,
    String? proof,
  ) async {
    final result = await api.mutate(
      'POST',
      '$path/${loan.id}/${input == null ? 'cancel' : 'correct'}',
      {...?input, 'revision': loan.revision},
      const Uuid().v4(),
      proof,
    );
    return Loan.fromJson(result['data'] as Map<String, dynamic>);
  }

  Future<Instalment> pay(
    Loan loan,
    Instalment? prior,
    Map<String, Object?>? input,
    String? proof,
  ) async {
    if (input == null && prior == null) throw StateError('Payment missing');
    final suffix = prior == null
        ? ''
        : '/${prior.id}/${input == null ? 'cancel' : 'correct'}';
    final result = await api.mutate(
      'POST',
      '$path/${loan.id}/payments$suffix',
      {...?input, 'revision': ?prior?.revision},
      const Uuid().v4(),
      proof,
    );
    return Instalment.fromJson(result['data'] as Map<String, dynamic>);
  }
}
