import 'package:timezone/timezone.dart' as tz;

import '../data/reminder_repository.dart';

typedef ReminderSlot = ({
  int id,
  tz.TZDateTime fire,
  String payload,
  String kind,
  String? amount,
});

List<ReminderSlot> planReminders(
  ReminderFeed feed,
  String owner,
  DateTime clock,
) {
  final location = tz.getLocation(feed.zone);
  final now = tz.TZDateTime.from(clock, location);
  final today = DateTime.utc(now.year, now.month, now.day);
  final end = today.add(const Duration(days: 30));
  final raw =
      <
        ({
          String key,
          tz.TZDateTime fire,
          String payload,
          String kind,
          String? amount,
        })
      >[];
  final settings = feed.settings;

  tz.TZDateTime at(DateTime day, String hhmm) {
    final [hour, minute] = hhmm
        .split(':')
        .map(int.parse)
        .toList(growable: false);
    return tz.TZDateTime(location, day.year, day.month, day.day, hour, minute);
  }

  final seen = <String>{};
  for (final target in feed.targets) {
    if (target.kind == 'bill' ? !settings.bill : !settings.debt) continue;
    final day = DateTime.parse('${target.day}T00:00:00Z');
    for (final offset in settings.offsets) {
      final alarmDay = day.subtract(Duration(days: offset));
      if (alarmDay.isBefore(today) || !alarmDay.isBefore(end)) continue;
      final fire = at(alarmDay, settings.dueTime);
      final key = '${target.kind}:${target.id}:$offset';
      if (!fire.isAfter(now) || !seen.add(key)) continue;
      raw.add((
        key: key,
        fire: fire,
        payload: '${target.kind}:${target.id}',
        kind: target.kind,
        amount: settings.hide ? null : target.amount,
      ));
    }
  }
  if (settings.daily) {
    for (
      var day = today;
      day.isBefore(end);
      day = day.add(const Duration(days: 1))
    ) {
      final fire = at(day, settings.dailyTime);
      if (fire.isAfter(now)) {
        raw.add((
          key: 'daily:${day.toIso8601String()}',
          fire: fire,
          payload: 'daily',
          kind: 'daily',
          amount: null,
        ));
      }
    }
  }
  raw.sort((a, b) {
    final time = a.fire.compareTo(b.fire);
    return time != 0 ? time : a.key.compareTo(b.key);
  });
  final ids = <int>{};
  return [
    for (final alarm in raw.take(96))
      (
        id: _id('$owner:${alarm.key}', ids),
        fire: alarm.fire,
        payload: alarm.payload,
        kind: alarm.kind,
        amount: alarm.amount,
      ),
  ];
}

// IDs are stable alarm identifiers. Authentication and authorization never rely on them.
int _id(String key, Set<int> used) {
  var hash = 2166136261;
  for (final code in key.codeUnits) {
    hash = ((hash ^ code) * 16777619) & 0x7fffffff;
  }
  while (!used.add(hash)) {
    hash = (hash + 1) & 0x7fffffff;
  }
  return hash;
}

String? reminderPath(String? payload) {
  if (payload == 'daily') return '/transactions';
  if (payload == null) return null;
  final match = RegExp(
    r'^(bill|payable|receivable):([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})$',
  ).firstMatch(payload);
  if (match == null) return null;
  return '/reminder/${match[1]}/${match[2]}';
}
