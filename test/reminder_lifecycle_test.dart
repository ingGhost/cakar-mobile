import 'dart:async';

import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reminders/data/device_notifications.dart';
import 'package:cakar/features/reminders/data/reminder_repository.dart';
import 'package:cakar/features/reminders/domain/reminder_plan.dart';
import 'package:cakar/features/reminders/presentation/reminder_lifecycle.dart';
import 'package:cakar/features/settings/presentation/lock_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz;

class _Identity extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: null,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': false,
      'min_supported_build': 1,
      'latest_build': 1,
    }),
  );
}

class _Device extends DeviceNotifications {
  _Device() : super(onTap: (_) {});
  final languages = <int, String>{};
  int writes = 0;

  @override
  Future<bool> allowed() async => true;

  @override
  Future<void> clear() async => languages.clear();

  @override
  Future<void> schedule(ReminderSlot slot, String language) async {
    writes++;
    languages[slot.id] = language;
  }
}

class _Feed extends ReminderRepository {
  _Feed() : super(PrivateApi(Dio(), (_) async => null));

  @override
  Future<ReminderFeed> schedule() async => (
    zone: 'Asia/Jakarta',
    truncated: false,
    targets: <ReminderTarget>[],
    settings: ReminderPreferences.fromJson({
      'daily_enabled': true,
      'due_bill_enabled': false,
      'due_debt_enabled': false,
      'due_time': '09:00',
      'daily_time': '21:00',
      'hide_notification_amount': true,
      'locale': 'id',
      'due_offsets': [0, 1, 3],
    }),
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  testWidgets(
    'Use resolved system language, reschedule on override and clear on logout',
    (tester) async {
      final device = _Device();
      final owner = StreamController<String?>();
      addTearDown(owner.close);
      final locale = ValueNotifier<Locale?>(null);
      addTearDown(locale.dispose);
      tester.binding.platformDispatcher.localesTestValue = const [
        Locale('en', 'US'),
      ];
      addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceNotificationsProvider.overrideWithValue(device),
            lockOwnerProvider.overrideWith((_) => owner.stream),
            identityViewModelProvider.overrideWith(_Identity.new),
            reminderRepositoryProvider.overrideWith((_) async => _Feed()),
          ],
          child: ValueListenableBuilder<Locale?>(
            valueListenable: locale,
            builder: (_, value, child) => MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              locale: value,
              home: child,
            ),
            child: const ReminderLifecycle(child: SizedBox()),
          ),
        ),
      );
      owner.add('synthetic');
      Future<void> sync() async {
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
      }

      await sync();
      expect(device.languages.values.toSet(), {'en'});
      final ids = device.languages.keys.toSet();
      expect(ids.length, inInclusiveRange(29, 30));
      locale.value = const Locale('id');
      await sync();
      expect(device.languages.keys.toSet(), ids);
      expect(device.languages.values.toSet(), {'id'});
      locale.value = null;
      await sync();
      expect(device.languages.values.toSet(), {'en'});
      expect(device.writes, 3 * ids.length);
      owner.add(null);
      await sync();
      expect(device.languages, isEmpty);
    },
  );
}
