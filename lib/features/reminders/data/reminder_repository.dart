import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';

final reminderRepositoryProvider = FutureProvider.autoDispose(
  (ref) async => ReminderRepository(await ref.watch(privateApiProvider.future)),
  retry: (_, _) => null,
);

class ReminderRepository {
  const ReminderRepository(this.api);
  final PrivateApi api;
  static const _path = '/api/v1/preferences';

  Future<ReminderPreferences> preferences() async =>
      ReminderPreferences.fromJson(
        (await api.request('GET', _path))['data'] as Map<String, dynamic>,
      );

  Future<ReminderPreferences> save(Map<String, Object?> patch) async =>
      ReminderPreferences.fromJson(
        (await api.mutate(
              'PATCH',
              _path,
              patch,
              const Uuid().v4(),
              null,
            ))['data']
            as Map<String, dynamic>,
      );

  Future<ReminderFeed> schedule() async {
    final result = await api.request('GET', _path, query: {'schedule': 1});
    final meta = result['meta'] as Map<String, dynamic>;
    return (
      settings: ReminderPreferences.fromJson(
        result['data'] as Map<String, dynamic>,
      ),
      zone: meta['timezone'] as String,
      truncated: meta['truncated'] as bool,
      targets: (meta['targets'] as List)
          .cast<Map<String, dynamic>>()
          .map(ReminderTarget.fromJson)
          .toList(growable: false),
    );
  }
}

typedef ReminderFeed = ({
  ReminderPreferences settings,
  String zone,
  bool truncated,
  List<ReminderTarget> targets,
});

class ReminderPreferences {
  ReminderPreferences.fromJson(Map<String, dynamic> row)
    : bill = row['due_bill_enabled'] as bool,
      debt = row['due_debt_enabled'] as bool,
      daily = row['daily_enabled'] as bool,
      dueTime = row['due_time'] as String,
      dailyTime = row['daily_time'] as String,
      hide = row['hide_notification_amount'] as bool,
      locale = row['locale'] as String,
      offsets = List<int>.unmodifiable(
        (row['due_offsets'] as List).cast<int>(),
      );
  final bool bill, debt, daily, hide;
  final String dueTime, dailyTime, locale;
  final List<int> offsets;
  bool get enabled => bill || debt || daily;
}

class ReminderTarget {
  ReminderTarget.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      kind = row['kind'] as String,
      day = row['due_date'] as String,
      amount = row['amount'] as String?;
  final String id, kind, day;
  final String? amount;
}
