import 'package:cakar/app/navigation/home_shell.dart';
import 'package:cakar/design_system/cakar_bottom_navigation.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:cakar/features/announcements/announcement_panel.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    '320 dp keeps complete tab labels, touch targets and centered Record',
    (tester) async {
      final loader = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
      await tester.runAsync(loader.load);
      await tester.pumpAndSettle();
      for (final scale in [1.0, 1.3, 1.5, 2.0]) {
        for (final labels in [
          ['Home', 'Transactions', 'Record', 'Bills', 'More'],
          ['Beranda', 'Transaksi', 'Catat', 'Tagihan', 'Lainnya'],
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: CakarTheme.light,
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Center(
                  child: SizedBox(
                    width: 320,
                    child: CakarBottomNavigation(
                      activeIndex: 1,
                      recordLabel: labels[2],
                      destinations: [
                        (icon: 'house', label: labels[0]),
                        (icon: 'list', label: labels[1]),
                        (icon: 'calendar-check', label: labels[3]),
                        (icon: 'ellipsis', label: labels[4]),
                      ],
                      onNavigate: (_) {},
                      onRecord: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          final bar = find.byType(CakarBottomNavigation);
          expect(
            tester.getCenter(find.text(labels[2])).dx,
            closeTo(tester.getCenter(bar).dx, 1),
          );
          for (final label in labels) {
            final text = find.text(label);
            final paragraph = tester.renderObject<RenderParagraph>(text);
            expect(
              paragraph
                  .getBoxesForSelection(
                    TextSelection(baseOffset: 0, extentOffset: label.length),
                  )
                  .map((box) => box.top)
                  .toSet(),
              hasLength(1),
              reason: "$label at $scale",
            );
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: '$label at $scale',
            );
            final button = find.ancestor(
              of: text,
              matching: find.byType(InkWell),
            );
            expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
            expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
            expect(find.bySemanticsLabel(label), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('Home shell provides direct tabs and a central action sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var polls = 0;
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
                          if (path == 'home') const AnnouncementPanel(),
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
        overrides: [
          announcementsProvider.overrideWith((ref) async {
            polls++;
            if (polls == 1) throw StateError('Offline');
            return [
              Announcement.fromJson({
                'title': 'Recovered announcement',
                'body': 'Synthetic content',
                'starts_at': '2020-01-01T00:00:00Z',
              }),
            ];
          }),
          walletAccessProvider.overrideWith(
            (ref) async => WalletAccess.fromJson([
              {'key': 'wallets.transfer', 'allowed': true},
              {'key': 'wallets.adjustment', 'allowed': true},
            ]),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(polls, 1);
    final retryLabel = AppLocalizations.of(
      tester.element(find.byType(HomeShell)),
    )!.announcementRetry;
    expect(find.text(retryLabel), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(polls, 2);
    expect(find.text(retryLabel), findsNothing);
    expect(find.text('Recovered announcement'), findsOneWidget);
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
      'Loans',
      'Add bill',
      'Pay bill',
      'Adjustment',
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
