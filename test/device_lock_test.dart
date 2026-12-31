import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/features/settings/data/device_settings.dart';
import 'package:cakar/features/settings/presentation/device_lock_gate.dart';
import 'package:cakar/features/settings/presentation/lock_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Device extends DeviceSettings {
  _Device({this.seconds = 0});

  final int seconds;
  int attempts = 0;
  @override
  Future<PinStatus> status(String owner) async =>
      (enabled: true, seconds: seconds, exhausted: attempts >= 5);

  @override
  Future<String?> verify(String owner, String pin) async {
    if (attempts >= 5) return 'reauthenticate';
    if (pin == '123456') {
      attempts = 0;
      return 'unlocked';
    }
    attempts++;
    return attempts >= 5 ? 'reauthenticate' : 'incorrect';
  }
}

Future<void> _open(WidgetTester tester, _Device device) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceSettingsProvider.overrideWithValue(device),
        lockOwnerProvider.overrideWith((_) => Stream.value('synthetic-owner')),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DeviceLockGate(child: Scaffold(body: Text('Private content'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _attempt(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.ensureVisible(find.text(digit));
    await tester.tap(find.text(digit));
    await tester.pump();
  }
  expect(find.text(pin), findsNothing);
  await tester.ensureVisible(find.byTooltip('Unlock'));
  await tester.tap(find.byTooltip('Unlock'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'The protected subtree stays absent after five failures and restart',
    (tester) async {
      final device = _Device();
      await _open(tester, device);
      expect(find.text('Private content'), findsNothing);
      for (var i = 0; i < 5; i++) {
        await _attempt(tester, '000000');
      }
      expect(find.byTooltip('Unlock'), findsNothing);
      expect(find.text('Reset PIN'), findsOneWidget);
      expect(find.text('Private content'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await _open(tester, device);
      expect(find.byTooltip('Unlock'), findsNothing);
      expect(find.text('Private content'), findsNothing);
      expect(device.attempts, 5);
    },
  );

  testWidgets('Immediate lock conceals content on backgrounding', (
    tester,
  ) async {
    await _open(tester, _Device());
    await _attempt(tester, '123456');
    expect(find.text('Private content'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Private content'), findsNothing);
    expect(find.text('CAKAR is locked'), findsOneWidget);
    await _attempt(tester, '123456');
    expect(find.text('Private content'), findsOneWidget);
  });

  testWidgets('A brief background interval respects a one minute timeout', (
    tester,
  ) async {
    await _open(tester, _Device(seconds: 60));
    await _attempt(tester, '123456');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Private content'), findsOneWidget);
  });

  testWidgets('Hidden amount remains absent from visual text and semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BalanceVisibility(
          hidden: true,
          child: Builder(
            builder: (context) =>
                Text(BalanceVisibility.amount(context, '7500000')),
          ),
        ),
      ),
    );
    expect(find.text('Hidden'), findsOneWidget);
    expect(find.bySemanticsLabel('Hidden'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('7,500,000')), findsNothing);
    expect(
      rupiahText('-18446744073709551615', 'id'),
      'Rp −18.446.744.073.709.551.615',
    );
    handle.dispose();
  });
}
