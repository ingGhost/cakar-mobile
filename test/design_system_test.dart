import 'dart:convert';
import 'dart:io';

import 'package:cakar/app/bootstrap.dart';
import 'package:cakar/core/config/app_environment.dart';
import 'package:cakar/design_system/cakar_icons.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every approved registry and seed key has a Lucide icon', () {
    final source = jsonDecode(
      File('docs/design/icon-registry.json').readAsStringSync(),
    ) as Map;
    final expected = <String>{
      ...((source['fallback'] as Map).values.cast<String>()),
      for (final group in (source['groups'] as Map).values)
        ...(group as Map).values.cast<String>(),
      for (final seed in source['categorySeeds'] as List)
        (seed as Map)['icon_key'] as String,
      ...(source['allowedCategoryIconKeys'] as List).cast<String>(),
    };
    expect(CakarIcons.byKey.keys.toSet().containsAll(expected), isTrue);
    for (final entry in CakarIconFallback.values) {
      final key = entry == CakarIconFallback.unknown
          ? 'circle-help'
          : (entry == CakarIconFallback.category ? 'tag' : 'wallet');
      expect(
        CakarIcons.resolve('invalid', fallback: entry),
        CakarIcons.byKey[key],
      );
    }
  });

  testWidgets('foundation renders English in dark theme at 2x text scale', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('en')];
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    dispatcher.textScaleFactorTestValue = 2;
    addTearDown(dispatcher.clearAllTestValues);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(bootstrap(const AppEnvironment(Flavor.local)));
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('CAKAR'));
    expect(title.style!.fontFamily, 'Manrope');
    expect(find.text('Daily Finance Tracker'), findsOneWidget);
    try {
      expect(find.bySemanticsLabel('Wallet'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    final theme = Theme.of(tester.element(find.text('Daily Finance Tracker')));
    expect(
      theme.scaffoldBackgroundColor,
      CakarTheme.dark.scaffoldBackgroundColor,
    );
    expect(theme.textTheme.bodyLarge!.fontFamily, 'Inter');
    expect(tester.takeException(), isNull);
  });
}
