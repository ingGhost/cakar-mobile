import 'dart:ui';

import 'package:cakar/app/bootstrap.dart';
import 'package:cakar/core/config/app_environment.dart';
import 'package:cakar/features/foundation/presentation/foundation_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Bootstrap opens the foundation route with its environment', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('id')];
    addTearDown(dispatcher.clearLocalesTestValue);

    const environment = AppEnvironment(Flavor.local);
    await tester.pumpWidget(bootstrap(environment));
    await tester.pumpAndSettle();

    final screen = find.byType(FoundationScreen);
    final scope = ProviderScope.containerOf(tester.element(screen));
    expect(scope.read(environmentProvider), same(environment));
    expect(find.text('CAKAR'), findsOneWidget);
    expect(find.text('Catat Keuangan Harian'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
