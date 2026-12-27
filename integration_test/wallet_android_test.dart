import 'dart:io';

import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/features/wallets/presentation/wallet_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:cakar/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'mobile_login_emulator_test.dart' show reachProfile, waitFor;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android creates and reads an opening balance from Laravel', (
    tester,
  ) async {
    expect(Platform.isAndroid, isTrue);
    const email = String.fromEnvironment('CAKAR_TEST_EMAIL');
    const password = String.fromEnvironment('CAKAR_TEST_PASSWORD');
    if (!email.endsWith('@example.invalid') || password.isEmpty) {
      throw StateError('Use a synthetic Firebase emulator fixture.');
    }
    app.main();
    final identity = find.byType(IdentityScreen);
    await waitFor(tester, identity);
    final strings = AppLocalizations.of(tester.element(identity))!;
    final fields = find.byType(TextFormField);
    await waitFor(tester, fields);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
    await reachProfile(tester, strings);
    final wallets = find.widgetWithText(FilledButton, strings.walletsTitle);
    await waitFor(tester, wallets);
    await tester.tap(wallets);
    await waitFor(tester, find.byType(WalletScreen));
    final create = find.widgetWithText(FilledButton, strings.walletNew);
    await waitFor(tester, create);
    await tester.tap(create);
    await waitFor(tester, find.byType(AlertDialog));
    final inputs = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(inputs.at(0), 'QA Wallet');
    await tester.enterText(inputs.at(1), '150000');
    await tester.enterText(inputs.at(2), '2026-01-01');
    final save = find.widgetWithText(FilledButton, strings.walletSave);
    await tester.ensureVisible(save);
    await tester.tap(save);
    final row = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('wallet-open-');
    }).hitTestable();
    await waitFor(tester, row);
    expect(find.text('QA Wallet'), findsOneWidget);
    await tester.tap(row);
    await waitFor(tester, find.text(strings.walletBack));
    await waitFor(tester, find.text('IDR 150000'));
    await tester.scrollUntilVisible(find.text(strings.walletHistory), 150);
    await tester.scrollUntilVisible(
      find.textContaining(strings.walletOpeningBalance),
      150,
    );
    expect(find.textContaining(strings.walletOpeningBalance), findsOneWidget);
  });
}
