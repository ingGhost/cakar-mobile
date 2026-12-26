import 'dart:io';

import 'package:cakar/core/config/app_environment.dart';
import 'package:cakar/features/foundation/presentation/foundation_screen.dart';
import 'package:cakar/main.dart' as app;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final (locale, brightness, scale, subtitle, label) in [
    ('id', Brightness.light, 1.0, 'Catat Keuangan Harian', 'Dompet'),
    ('en', Brightness.dark, 2.0, 'Daily Finance Tracker', 'Wallet'),
  ]) {
    testWidgets(
      'Android local starts in $locale, ${brightness.name}, ${scale}x',
      (tester) async {
        expect(Platform.isAndroid, isTrue);
        final dispatcher = tester.binding.platformDispatcher;
        dispatcher.localesTestValue = [Locale(locale)];
        dispatcher.platformBrightnessTestValue = brightness;
        dispatcher.textScaleFactorTestValue = scale;
        addTearDown(dispatcher.clearAllTestValues);

        final semantics = tester.ensureSemantics();
        try {
          app.main();
          await tester.pumpAndSettle();

          final screen = find.byType(FoundationScreen);
          expect(screen, findsOneWidget);
          final context = tester.element(screen);
          final scope = ProviderScope.containerOf(context);
          expect(scope.read(environmentProvider).flavor, Flavor.local);
          expect(Theme.of(context).brightness, brightness);
          expect(
            MediaQuery.textScalerOf(context).scale(10),
            closeTo(10 * scale, .01),
          );
          expect(find.text('CAKAR'), findsOneWidget);
          expect(find.text(subtitle), findsOneWidget);
          expect(find.bySemanticsLabel(label), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
