import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../design_system/balance_visibility.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/reminder_plan.dart';

final notificationTapProvider = NotifierProvider<NotificationTap, String?>(
  NotificationTap.new,
);

class NotificationTap extends Notifier<String?> {
  @override
  String? build() => null;

  void accept(String? payload) => state = reminderPath(payload);
  void clear() => state = null;
}

final deviceNotificationsProvider = Provider<DeviceNotifications>(
  (ref) => DeviceNotifications(
    onTap: (payload) {
      if (ref.mounted) {
        ref.read(notificationTapProvider.notifier).accept(payload);
      }
    },
  ),
);

class DeviceNotifications {
  DeviceNotifications({required this.onTap});
  final void Function(String?) onTap;
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;

  Future<void> initialize() =>
      _initializing ??= _init().onError((Object error, StackTrace stack) {
        _initializing = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _init() async {
    if (!tz.timeZoneDatabase.isInitialized) tz.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_cakar'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      onTap(launch?.notificationResponse?.payload);
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<bool> allowed() async {
    await initialize();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  Future<bool> requestPermission() async {
    await initialize();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> openSettings() async =>
      await const MethodChannel('id.cakar.app/device')
          .invokeMethod<bool>('openNotificationSettings') ??
      false;

  Future<void> clear() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<void> schedule(ReminderSlot slot, String language) async {
    final s = lookupAppLocalizations(Locale(language == 'en' ? 'en' : 'id'));
    final channel = switch (slot.kind) {
      'daily' => 'daily',
      'bill' => 'bill',
      _ => 'debt',
    };
    final message = switch (slot.kind) {
      'daily' => s.reminderDailyBody,
      'bill' => s.reminderBillBody,
      _ => s.reminderDebtBody,
    };
    final channelName = switch (slot.kind) {
      'daily' => s.reminderDaily,
      'bill' => s.reminderBills,
      _ => s.reminderDebts,
    };
    await _plugin.zonedSchedule(
      id: slot.id,
      scheduledDate: slot.fire,
      title: s.appTitle,
      body: slot.amount == null
          ? message
          : '$message · ${rupiahText(slot.amount!, language)}',
      payload: slot.payload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'cakar.$channel',
          channelName,
          visibility: NotificationVisibility.private,
        ),
      ),
    );
  }
}
