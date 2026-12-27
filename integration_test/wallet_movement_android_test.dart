import 'dart:io';

import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:cakar/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'mobile_login_emulator_test.dart' show reachHome, waitFor;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android transfers with a fee and confirms the server adjustment',
    (tester) async {
      expect(Platform.isAndroid, isTrue);
      const email = String.fromEnvironment('CAKAR_TEST_EMAIL');
      const password = String.fromEnvironment('CAKAR_TEST_PASSWORD');
      if (!email.endsWith('@example.invalid') || password.isEmpty) {
        throw StateError('Use a synthetic Firebase emulator fixture.');
      }
      app.main();
      final identity = find.byType(IdentityScreen);
      await waitFor(tester, identity);
      final s = AppLocalizations.of(tester.element(identity))!;
      final login = find.byType(TextFormField);
      await waitFor(tester, login);
      await tester.enterText(login.at(0), email);
      await tester.enterText(login.at(1), password);
      await tester.tap(find.widgetWithText(FilledButton, s.signIn));
      await reachHome(tester, s);
      final wallets = find.text(s.walletsTitle).hitTestable();
      await waitFor(tester, wallets);
      await tester.tap(wallets);

      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      final openWallets = find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('wallet-open-');
      }).hitTestable();

      Future<void> createWallet(
        String name,
        String amount,
        int expectedWallets,
      ) async {
        final create = find
            .widgetWithText(FilledButton, s.walletNew)
            .hitTestable();
        await waitFor(tester, create);
        await tester.tap(create);
        await waitFor(tester, fields);
        await tester.enterText(fields.at(0), name);
        await tester.enterText(fields.at(1), amount);
        await tester.enterText(fields.at(2), '2026-01-01');
        final save = find.widgetWithText(FilledButton, s.walletSave);
        await tester.ensureVisible(save);
        await tester.tap(save);
        for (var attempt = 0; attempt < 120; attempt++) {
          if (find.byType(AlertDialog).evaluate().isEmpty &&
              openWallets.evaluate().length >= expectedWallets) {
            break;
          }
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(find.byType(AlertDialog), findsNothing);
        expect(openWallets, findsNWidgets(expectedWallets));
        expect(find.text(name), findsOneWidget);
      }

      await createWallet('A Test Source', '100000', 1);
      await createWallet('B Test Target', '0', 2);
      await tester.tap(openWallets.first);
      final transfer = find
          .byKey(const ValueKey('wallet-new-transfer'))
          .hitTestable();
      await waitFor(tester, transfer);
      await tester.tap(transfer);
      final options = find.byType(DropdownButtonFormField<String>);
      await waitFor(tester, options);
      await tester.pumpAndSettle();
      await tester.tap(options.at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('B Test Target').last);
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(0), '5000');
      await tester.enterText(fields.at(1), '1000');
      await tester.enterText(fields.at(2), '2026-01-02');
      final review = find.widgetWithText(FilledButton, s.walletReviewMovement);
      final confirm = find.widgetWithText(FilledButton, s.walletConfirm);
      await tester.ensureVisible(review);
      await tester.tap(review);
      await waitFor(tester, confirm);
      await tester.tap(confirm);
      await waitFor(tester, find.text('Rp 94,000'));

      final adjust = find
          .byKey(const ValueKey('wallet-new-adjustment'))
          .hitTestable();
      await waitFor(tester, adjust);
      await tester.tap(adjust);
      await waitFor(tester, fields);
      await tester.pumpAndSettle();
      final adjustmentFields = find.descendant(
        of: find.widgetWithText(AlertDialog, s.walletAdjustment),
        matching: find.byType(TextFormField),
      );
      expect(adjustmentFields, findsNWidgets(3));
      for (final (index, value) in [
        (0, '90000'),
        (1, '2026-01-02'),
        (2, 'Synthetic balance recount'),
      ]) {
        final field = adjustmentFields.at(index);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pump();
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(review);
      await tester.tap(review.hitTestable());
      await waitFor(tester, confirm);
      final delta = find.text('${s.walletDelta}: IDR -4000');
      await tester.ensureVisible(delta);
      expect(delta, findsOneWidget);
      await tester.tap(confirm);
      await waitFor(tester, find.text('Rp 90,000'));
    },
  );
}
