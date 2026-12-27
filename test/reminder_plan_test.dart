import 'package:cakar/features/reminders/data/reminder_repository.dart';
import 'package:cakar/features/reminders/domain/reminder_plan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

const _id = '019f0000-0000-7000-8000-000000000001';

ReminderFeed _feed({
  bool hide = true,
  bool enabled = true,
  bool daily = false,
  String zone = 'Asia/Jakarta',
}) {
  final target = ReminderTarget.fromJson({
    'id': _id,
    'kind': 'bill',
    'due_date': '2026-03-08',
    'amount': '150000',
  });
  return (
    settings: ReminderPreferences.fromJson({
      'due_bill_enabled': enabled,
      'due_debt_enabled': false,
      'daily_enabled': daily,
      'due_time': '09:00',
      'daily_time': '21:00',
      'hide_notification_amount': hide,
      'locale': 'id',
      'due_offsets': [3, 1, 0],
    }),
    zone: zone,
    targets: [target, target],
    truncated: false,
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  test('Schedules unique H-3, H-1 and H reminders with stable IDs and no private amounts', () {
    final today = DateTime.utc(2026, 3, 4);
    final plan = planReminders(_feed(), 'owner', today);
    expect(plan.map((alarm) => alarm.fire.day), [5, 7, 8]);
    expect(plan.every((alarm) => alarm.amount == null), isTrue);
    expect(plan.map((alarm) => alarm.id).toSet().length, 3);
    expect(
      planReminders(_feed(), 'owner', today).map((alarm) => alarm.id),
      plan.map((alarm) => alarm.id),
    );
    expect(reminderPath(plan.first.payload), '/reminder/bill/$_id');
    expect(reminderPath('bill:../wallets'), isNull);
    expect(planReminders(_feed(enabled: false), 'owner', today), isEmpty);
    expect(
      planReminders(_feed(hide: false), 'owner', today).first.amount,
      '150000',
    );
  });

  test(
    'Skips elapsed reminders and keeps local wall time across daylight saving',
    () {
      final feed = _feed(daily: true, zone: 'America/New_York');
      final plan = planReminders(feed, 'owner', DateTime.utc(2026, 3, 7, 15));
      final bills = plan.where((alarm) => alarm.kind == 'bill').toList();
      expect(bills.length, 1);
      expect(bills.single.fire.day, 8);
      expect(bills.single.fire.hour, 9);
      expect(bills.single.fire.toUtc().hour, 13);
      final daily = plan.where((alarm) => alarm.kind == 'daily').toList();
      expect(daily.length, 30);
      expect(daily.first.fire.hour, 21);
      expect(daily.last.fire.hour, 21);
      expect(reminderPath(daily.first.payload), '/transactions');
    },
  );
}
