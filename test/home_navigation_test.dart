import 'package:cakar/app/navigation/home_shell.dart';
import 'package:cakar/design_system/cakar_bottom_navigation.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Home shell provides direct tabs and a central action sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => HomeShell(shell: shell),
          branches: [
            for (final path in ['home', 'transactions', 'bills', 'more'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/$path',
                    builder: (_, _) => Scaffold(
                      body: Column(
                        children: [
                          Text('Page $path'),
                          if (path == 'bills') const TextField(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final navigation = find.byType(CakarBottomNavigation);
    expect(tester.getSize(navigation).height, lessThan(120));
    expect(tester.widget<Text>(find.text('Transactions')).maxLines, 1);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(find.bySemanticsLabel('Transactions'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    expect(
      tester.getBottomLeft(find.text('Page home')).dy,
      lessThan(tester.getTopLeft(navigation).dy),
    );
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Page bills'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Preserved filter');
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    for (final label in [
      'Expense',
      'Income',
      'Transfer',
      'Payables',
      'Receivables',
      'Add bill',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    Navigator.of(
      tester.element(find.text('Expense')),
      rootNavigator: true,
    ).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Page more'), findsOneWidget);
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Preserved filter'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
