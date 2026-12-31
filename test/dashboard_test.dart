import 'package:cakar/design_system/finance_surfaces.dart';
import 'package:cakar/app/navigation/home_shell.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:cakar/features/announcements/announcement_panel.dart';
import 'package:cakar/features/bills/data/bill_repository.dart';
import 'package:cakar/features/bills/presentation/bill_view_model.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reports/data/dashboard_repository.dart';
import 'package:cakar/features/reports/presentation/dashboard_panel.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _Reports extends DashboardRepository {
  _Reports() : super(PrivateApi(Dio(), (_) async => null));

  bool fail = true;
  final months = <String?>[];

  @override
  Future<Dashboard> read(String? month) async {
    months.add(month);
    if (fail) throw StateError('Synthetic network failure');
    return Dashboard.fromJson({
      'month': month ?? '2026-04',
      'current_month': '2026-04',
      'balance_as_of': '2026-04-01',
      'current_wallet_total': '7500000',
      'available_estimate': '-500000',
      'income': month == null ? '0' : '500000',
      'expense': '0',
      'debt_remaining': '6000000',
      'receivable_remaining': '0',
      'current_month_remaining_estimate': '8000000',
      'estimated_obligation_count': 1,
      'unknown_obligation_count': 2,
      'arrears_known_amount': '100000',
      'arrears_unknown_count': 1,
      'recent_transactions': [],
    });
  }
}

class _SignedInWithOptionalUpdate extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: 'Rani',
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': true,
      'min_supported_build': androidBuild,
      'latest_build': androidBuild + 1,
      'message': 'A newer build is available',
    }),
  );
}

void main() {
  testWidgets('Narrow large-text summaries wrap and mask every amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: CakarTheme.dark,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 288,
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: const BalanceVisibility(
                  hidden: true,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        CakarBalancePanel(label: 'Cash', amount: '123456789'),
                        CakarMetricPair(
                          first: ('Income', '99999'),
                          second: ('Expense', '88888'),
                          cashFlow: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Hidden'), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(RegExp('Rp|123456789|99999|88888')),
      findsNothing,
    );
    expect(
      tester.getTopLeft(find.text('Expense')).dy,
      greaterThan(tester.getBottomLeft(find.text('Income')).dy),
    );
  });
  for (final locale in ['id', 'en']) {
    testWidgets('Dashboard accessibility at 200% in $locale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 7000);
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: DashboardPanel()),
          ),
        ],
      );
      addTearDown(router.dispose);
      final reports = _Reports()..fail = false;
      final hidden = ValueNotifier(false);
      addTearDown(hidden.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => reports),
            walletListProvider.overrideWith(
              (ref, _) async => (
                wallets: [
                  for (final id in ['1', '2'])
                    Wallet.fromJson({
                      'id': id,
                      'name': 'Dompet operasional $id',
                      'balance': '3750000',
                      'type': 'cash',
                      'opening_date': '2026-04-01',
                      'revision': 1,
                      'archived': false,
                    }),
                ],
                total: '7500000',
                hasMore: false,
              ),
            ),
            checklistProvider.overrideWith(
              (ref, _) async => (
                more: false,
                paid: '0',
                remaining: '0',
                total: '0',
                unknown: 0,
                estimated: 0,
                items: <Occurrence>[],
              ),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: Locale(locale),
            theme: locale == 'id' ? CakarTheme.light : CakarTheme.dark,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => ValueListenableBuilder(
              valueListenable: hidden,
              builder: (context, value, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(2)),
                child: BalanceVisibility(hidden: value, child: child!),
              ),
              child: child,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dompet operasional 2'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Dompet operasional 2')).dy,
        greaterThan(tester.getBottomLeft(find.text('Dompet operasional 1')).dy),
      );
      final strings = AppLocalizations.of(
        tester.element(find.byType(DashboardPanel)),
      )!;
      for (final label in [
        strings.walletsTitle,
        strings.debtTitle,
        strings.reportsTitle,
      ]) {
        final shortcut = find.widgetWithText(InkWell, label).first;
        expect(tester.getSemantics(shortcut).flagsCollection.isButton, isTrue);
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      for (final label in ['Dompet operasional 1', 'Dompet operasional 2']) {
        final node = tester.getSemantics(find.text(label));
        expect(node.flagsCollection.isButton, isTrue);
        expect(node.label, contains(label));
        expect(node.label, contains('Rp'));
      }
      hidden.value = true;
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Rp')), findsNothing);
    });
  }
  for (final more in [true, false]) {
    testWidgets('Bill progress requires the complete month, more=$more', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: DashboardPanel()),
          ),
        ],
      );
      addTearDown(router.dispose);
      final reports = _Reports()..fail = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => reports),
            walletListProvider.overrideWith(
              (ref, _) async =>
                  (wallets: <Wallet>[], total: '0', hasMore: false),
            ),
            checklistProvider.overrideWith(
              (ref, _) async => (
                more: more,
                paid: '120',
                remaining: more ? '80' : '0',
                total: more ? '200' : '120',
                unknown: 0,
                estimated: 0,
                items: [
                  Occurrence.fromJson({
                    'id': 'o',
                    'name': 'Fixture',
                    'kind': 'recurring',
                    'template_id': 't',
                    'period': '2026-04',
                    'category_id': 'c',
                    'paid_amount': '120',
                    'paid_periods': 1,
                    'status': 'paid',
                    'overdue': false,
                    'revision': 1,
                    'template_revision': 1,
                    'actual_target': '120',
                    'remaining': '0',
                  }),
                ],
              ),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fixture'), findsOneWidget);
      expect(find.text('Paid 1/1'), more ? findsNothing : findsOneWidget);
      expect(
        find.byType(LinearProgressIndicator),
        more ? findsNothing : findsOneWidget,
      );
      if (more) expect(find.text('Outstanding · Rp 80'), findsOneWidget);
    });
  }

  testWidgets(
    'Dashboard hides loaded amounts visually and from semantics without refetching',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 3000);
      addTearDown(tester.view.reset);
      final repo = _Reports()..fail = false;
      final hide = ValueNotifier(false);
      addTearDown(hide.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => repo),
          ],
          child: MaterialApp(
            theme: CakarTheme.dark,
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: ValueListenableBuilder(
              valueListenable: hide,
              builder: (context, hidden, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: BalanceVisibility(hidden: hidden, child: child!),
              ),
              child: const Scaffold(body: DashboardPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp 7.500.000'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'7\.500\.000')), findsWidgets);
      hide.value = true;
      await tester.pumpAndSettle();
      final money = RegExp(
        r'Rp|7\.?500\.?000|500\.?000|8\.?000\.?000|100\.?000|6\.?000\.?000',
      );
      expect(find.textContaining(money), findsNothing);
      expect(find.bySemanticsLabel(money), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Disembunyikan')), findsWidgets);
      hide.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Rp 7.500.000'), findsOneWidget);
      expect(repo.months, [null]);
    },
  );

  testWidgets('A restored session can dismiss an optional update', (
    tester,
  ) async {
    final repo = _Reports()..fail = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWith((ref) async => repo),
          announcementsProvider.overrideWith((ref) async => []),
          identityViewModelProvider.overrideWith(
            _SignedInWithOptionalUpdate.new,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A newer build is available'), findsOneWidget);
    expect(find.text('Rp 7,500,000'), findsOneWidget);

    final strings = AppLocalizations.of(tester.element(find.byType(HomePage)))!;
    expect(find.text(strings.homeHello('Rani')), findsOneWidget);
    expect(find.byTooltip(strings.announcementTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, strings.updateLater));
    await tester.pumpAndSettle();
    expect(find.text('A newer build is available'), findsNothing);
    expect(find.text('Rp 7,500,000'), findsOneWidget);
  });

  testWidgets(
    'Dashboard retries and labels negative estimates and unknown debt',
    (tester) async {
      final repo = _Reports();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => repo),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: DashboardPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load the overview.'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();
      expect(repo.months, [null, null]);
      expect(find.text('Rp 7,500,000'), findsOneWidget);
      expect(find.text('2026-04'), findsOneWidget);
      expect(find.text('Rp −500,000'), findsOneWidget);
      expect(find.text('Unknown 2'), findsOneWidget);
      expect(find.text('Arrears with unknown amounts 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();
      expect(repo.months, [null, null, null]);
    },
  );
}
