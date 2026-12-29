import 'package:cakar/features/reminders/data/device_notifications.dart';
import 'package:cakar/features/reminders/data/reminder_repository.dart';
import 'package:cakar/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Notifications extends DeviceNotifications {
  _Notifications() : super(onTap: (_) {});

  bool granted = false;
  bool available = false;
  int opened = 0;

  @override
  Future<bool> allowed() async => granted;

  @override
  Future<bool> openSettings() async {
    opened++;
    return available;
  }
}

void main() {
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
