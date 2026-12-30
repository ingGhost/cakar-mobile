import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/reminders/data/device_notifications.dart';
import 'package:cakar/features/reminders/data/reminder_repository.dart';
import 'package:cakar/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Notifications extends DeviceNotifications {
  _Notifications() : super(onTap: (_) {});

  bool granted = false;
  bool available = false;
  int opened = 0;

  @override
  Future<bool> requestPermission() async =>
      throw StateError('Android unavailable');

  @override
  Future<bool> allowed() async => granted;

  @override
  Future<bool> openSettings() async {
    opened++;
    return available;
  }
}

class _Settings extends ReminderRepository {
  _Settings() : super(PrivateApi(Dio(), (_) async => null));
  bool daily = false;

  @override
  Future<ReminderPreferences> preferences() async =>
      ReminderPreferences.fromJson({
        'daily_enabled': daily,
        'due_bill_enabled': false,
        'due_debt_enabled': false,
        'due_time': '09:00',
        'daily_time': '21:00',
        'hide_notification_amount': true,
        'locale': 'en',
        'due_offsets': [0, 1, 3],
      });

  @override
  Future<ReminderPreferences> save(Map<String, Object?> patch) {
    daily = patch['daily_enabled'] as bool;
    return preferences();
  }
}

void main() {
  testWidgets('Permission request failure does not report a failed save', (
    tester,
  ) async {
    final settings = _Settings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceNotificationsProvider.overrideWithValue(_Notifications()),
          reminderRepositoryProvider.overrideWith((_) async => settings),
        ],
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: Locale('en'),
          home: ReminderSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daily recording'));
    await tester.tap(find.text('Daily recording'));
    await tester.pumpAndSettle();
    expect(settings.daily, isTrue);
    expect(
      find.text(
        'Could not check Android notification access. Check device settings.',
      ),
      findsOneWidget,
    );
    expect(find.text('Settings were not saved. Try again.'), findsNothing);
    expect(find.text('Open notification settings'), findsOneWidget);
  });

  testWidgets('Reminder failure retries and uses singular and plural offsets', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceNotificationsProvider.overrideWithValue(_Notifications()),
          reminderPreferencesProvider.overrideWith((_) async {
            if (++attempts == 1) throw StateError('offline');
            return _Settings().preferences();
          }),
        ],
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: Locale('en'),
          home: ReminderSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load reminder settings.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('1 day before'), findsOneWidget);
    expect(find.text('3 days before'), findsOneWidget);
    expect(
      lookupAppLocalizations(const Locale('id')).reminderDaysBefore(1),
      'H-1',
    );
  });

  testWidgets(
    'Denied notification access opens settings and refreshes on resume',
    (tester) async {
      final notifications = _Notifications();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceNotificationsProvider.overrideWithValue(notifications),
            reminderPreferencesProvider.overrideWith(
              (_) async => ReminderPreferences.fromJson({
                'daily_enabled': true,
                'due_bill_enabled': false,
                'due_debt_enabled': false,
                'due_time': '12:00',
                'daily_time': '21:00',
                'hide_notification_amount': true,
                'locale': 'en',
                'due_offsets': [0, 1],
              }),
            ),
          ],
          child: const MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            locale: Locale('en'),
            home: ReminderSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final open = find.text('Open notification settings');
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(notifications.opened, 1);
      await tester.scrollUntilVisible(
        find.text('Notification settings could not be opened.'),
        150,
      );
      expect(
        find.text('Notification settings could not be opened.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(open, -150);
      notifications.available = true;
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(notifications.opened, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      notifications.granted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(open, findsNothing);
    },
  );
}
