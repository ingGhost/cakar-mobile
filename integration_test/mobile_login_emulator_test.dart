import 'dart:io';

import 'package:cakar/design_system/cakar_bottom_navigation.dart';
import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:cakar/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 120; attempt++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(finder, findsWidgets);
}

Future<void> reachHome(WidgetTester tester, AppLocalizations strings) async {
  final skip = find.text(strings.onboardingSkip);
  final navigation = find.byType(CakarBottomNavigation);
  await waitFor(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is CakarBottomNavigation ||
          (widget is Text && widget.data == strings.onboardingSkip),
    ),
  );
  if (skip.evaluate().isNotEmpty) await tester.tap(skip);
  await waitFor(tester, navigation);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android authenticates and reads its Laravel profile', (
    tester,
  ) async {
    expect(Platform.isAndroid, isTrue);
    const email = String.fromEnvironment('CAKAR_TEST_EMAIL');
    const password = String.fromEnvironment('CAKAR_TEST_PASSWORD');
    if (email.isEmpty ||
        password.isEmpty ||
        !email.endsWith('@example.invalid')) {
      throw StateError('Use a synthetic Firebase emulator fixture.');
    }
    app.main();

    final screen = find.byType(IdentityScreen);
    await waitFor(tester, screen);
    final strings = AppLocalizations.of(tester.element(screen))!;
    final fields = find.byType(TextFormField);
    await waitFor(tester, fields);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, strings.signIn));

    await reachHome(tester, strings);
    await tester.tap(find.text(strings.navMore).hitTestable());
    await waitFor(tester, find.text(strings.profileTitle));
    await tester.tap(find.text(strings.profileTitle));
    await waitFor(tester, find.text(email));
    expect(find.text(email), findsOneWidget);
    expect(find.text(strings.profileTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, strings.signOut));
    await waitFor(tester, fields);
    expect(find.text(email), findsNothing);
  });
}
