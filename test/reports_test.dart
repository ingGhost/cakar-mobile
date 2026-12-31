import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reports/data/dashboard_repository.dart';
import 'package:cakar/features/reports/data/report_repository.dart';
import 'package:cakar/features/reports/presentation/report_view_model.dart';
import 'package:cakar/features/reports/presentation/reports_screen.dart';
import 'package:cakar/features/transactions/data/transaction_repository.dart';
import 'package:cakar/features/transactions/presentation/transaction_view_model.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Profile extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: null,
    registrationAllowed: false,
    email: 'test@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': false,
      'min_supported_build': 1,
      'latest_build': 1,
    }),
  );
}

class _Reports extends ReportRepository {
  _Reports() : super(PrivateApi(Dio(), (_) async => null));

  final queries = <CategoryQuery>[];
  int trends = 0;
  int statements = 0;
  final summaries = <String?>[];
  String summaryPeriod = '2026-02';
  final filters = <HistoryFilter>[];
  bool offline = false;
  bool emptyTrend = false;
  bool multipleMonths = false;
  bool earlierMonths = false;
  String difference = '0';
  final CategoryTotal food = CategoryTotal.fromJson({
    'category_id': 'c',
    'name': 'Food',
    'icon_key': 'utensils',
    'amount': '40',
  });

  @override
  Future<CategoryPage> categories(CategoryQuery filter) async {
    queries.add(filter);
    return (
      month: filter.month ?? '2026-02',
      totals: filter.category != null
          ? [food]
          : [
              food,
              CategoryTotal.fromJson({
                'category_id': 'fee',
                'name': 'Fees',
                'icon_key': 'receipt',
                'amount': '60',
              }),
            ],
      postings: filter.category == null
          ? <CategoryPosting>[]
          : [
              CategoryPosting.fromJson({
                'event_id': 'e',
                'effective_date': '2026-02-08',
                'amount': filter.page == 1 ? '-10' : '50',
                'type': filter.page == 1 ? 'reversal' : 'expense',
              }),
            ],
      more: filter.category != null && filter.page == 1,
    );
  }

  @override
  Future<List<ReportTotals>> trend(String? month) async {
    trends++;
    if (offline) throw StateError("offline");
    if (emptyTrend) return [];
    return [
      if (earlierMonths)
        for (final month in ['2025-12', '2025-11'])
          ReportTotals.fromJson({
            'month': month,
            'income': '45',
            'expense': '45',
            'net': '0',
            'month_end_balance': '0',
          }),
      if (multipleMonths)
        ReportTotals.fromJson({
          'month': '2026-02',
          'income': '223',
          'expense': '67',
          'net': '156',
          'month_end_balance': '156',
        }),
      ReportTotals.fromJson({
        'month': '2026-01',
        'income': '0',
        'expense': '0',
        'net': '0',
        'month_end_balance': '0',
      }),
    ];
  }

  @override
  Future<ReportTotals> summary(String? month) async {
    summaries.add(month);
    if (offline) throw StateError('offline');
    return ReportTotals.fromJson({
      'month': summaryPeriod,
      'income': '2',
      'expense': '0',
      'net': '2',
      'month_end_balance': '102',
    });
  }

  @override
  Future<Reconciliation> reconcile(StatementQuery filter) async {
    statements++;
    return Reconciliation.fromJson({
      'period': filter.month ?? '2026-02',
      'opening_cash': '100',
      'closing_cash': '102',
      'cash_change': '2',
      'income': '2',
      'expense': '0',
      'principal_net': '0',
      'opening_movements': '0',
      'adjustments': '0',
      'transfer_net': '0',
      'difference': difference,
    });
  }
}

class _Dashboard extends DashboardRepository {
  _Dashboard() : super(PrivateApi(Dio(), (_) async => null));

  @override
  Future<Dashboard> read(String? month) async => Dashboard.fromJson({
    'month': month ?? '2026-02',
    'current_month': '2026-02',
    'balance_as_of': '2026-02-13',
    'current_wallet_total': '100',
    'available_estimate': '92',
    'income': '3',
    'expense': '2',
    'debt_remaining': '0',
    'receivable_remaining': '0',
    'current_month_remaining_estimate': '8',
    'estimated_obligation_count': 1,
    'unknown_obligation_count': 2,
    'arrears_known_amount': '31',
    'arrears_unknown_count': 1,
    'recent_transactions': <Map<String, dynamic>>[],
  });
}

Future<void> _mountReports(
  WidgetTester tester,
  _Reports repo, {
  String? month = '2026-02',
  bool hidden = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        historyProvider.overrideWith((ref, query) async {
          repo.filters.add(query.filter);
          return (items: <Entry>[], next: null, income: '0', expense: '0');
        }),
        walletListProvider.overrideWith(
          (ref, filter) async => (
            total: '0',
            hasMore: false,
            wallets: [
              Wallet.fromJson({
                'id': 'w',
                'name': 'Archive',
                'balance': '0',
                'opening_date': '2026-01-01',
                'type': 'cash',
                'revision': 1,
                'archived': true,
              }),
            ],
          ),
        ),
        reportRepositoryProvider.overrideWith((_) async => repo),
        dashboardRepositoryProvider.overrideWith((_) async => _Dashboard()),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: BalanceVisibility(
          hidden: hidden,
          child: ReportsScreen(month: month),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('Chart handles zero and keeps proportions for amounts larger than signed 64 bits', () {
    expect(barFraction('0', BigInt.zero), 0);
    final scale = largestMagnitude([
      '100000000000000000000',
      '-60000000000000000000',
    ]);
    expect(barFraction('-60000000000000000000', scale), .6);
  });

  testWidgets(
    'Expense breakdown loads details on demand and paginates reversals',
    (tester) async {
      final repo = _Reports();
      await _mountReports(tester, repo);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Spending categories'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 40 · 40.0%'), findsOneWidget);
      expect(repo.queries.single.category, isNull);
      expect(repo.trends, 0);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(repo.queries.last.category, 'c');
      expect(
        find.ancestor(of: find.text('Food'), matching: find.byType(ListView)),
        findsOneWidget,
      );
      expect(find.text('2026-02-08 · Reversal'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 50'), findsOneWidget);
      expect(repo.queries.last.page, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monthly trend'));
      await tester.pumpAndSettle();
      expect(repo.trends, 1);
      await tester.tap(find.text('2026-01'));
      await tester.pumpAndSettle();
      expect(find.text('Selected period · 2026-01'), findsOneWidget);
      expect(find.text('Current month · 2026-02'), findsOneWidget);
      expect(repo.queries.last.month, '2026-02');
      await tester.drag(find.byType(ListView).last, const Offset(0, -270));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();
      expect(repo.filters.single.month, '2026-01');
      expect(repo.filters.single.wallet, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, 320));
      await tester.pumpAndSettle();
      expect(find.text('Selected period · 2026-01'), findsOneWidget);
    },
  );

  for (final hidden in [false, true]) {
    testWidgets(
      'Historical overview keeps current arrears separate, hidden=$hidden',
      (tester) async {
        await _mountReports(
          tester,
          _Reports(),
          month: '2026-01',
          hidden: hidden,
        );
        expect(find.text('Selected period · 2026-01'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Arrears with unknown amounts 1'),
          110,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Current month · 2026-02'), findsOneWidget);
        expect(find.text('Estimate 1'), findsOneWidget);
        expect(find.text('Unknown 2'), findsOneWidget);
        expect(
          find.text(hidden ? 'Outstanding · Hidden' : 'Outstanding · Rp 8'),
          findsOneWidget,
        );
        expect(
          find.text(hidden ? 'Arrears · Hidden' : 'Arrears · Rp 31'),
          findsOneWidget,
        );
        if (hidden) {
          expect(find.bySemanticsLabel(RegExp(r'Rp\s')), findsNothing);
        }
      },
    );
  }

  testWidgets('Reconciliation opens history for the exact wallet and period', (
    tester,
  ) async {
    final repo = _Reports();
    await _mountReports(tester, repo);
    final tab = find.widgetWithText(ChoiceChip, 'Cash reconciliation');
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All wallets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    final link = find.text('Transactions');
    await tester.scrollUntilVisible(
      link,
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(repo.summaries, ['2026-02']);
    expect(repo.filters.single.wallet, 'w');
    expect(repo.filters.single.month, '2026-02');
  });

  testWidgets('Offline report retries the same query', (tester) async {
    final repo = _Reports()..offline = true;
    await _mountReports(tester, repo);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Monthly trend'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the report.'), findsOneWidget);
    repo.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('2026-01'), findsOneWidget);
    expect(repo.trends, 2);
  });

  testWidgets(
    'Trend tab stays visible on narrow screens and zero bars have neutral tracks',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _mountReports(tester, _Reports());
      final link = find.widgetWithText(ListTile, 'Monthly trend').hitTestable();
      await tester.scrollUntilVisible(
        link,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(link, findsOneWidget);
      await tester.tap(link);
      await tester.pumpAndSettle();
      final tab = find.widgetWithText(ChoiceChip, 'Monthly trend');
      expect(tester.getRect(tab).left, greaterThanOrEqualTo(0));
      expect(tester.getRect(tab).right, lessThanOrEqualTo(320));
      final bars = tester.widgetList<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bars, hasLength(2));
      for (final bar in bars) {
        expect(bar.value, 0);
        expect(
          bar.backgroundColor,
          Theme.of(tester.element(tab)).colorScheme.outlineVariant,
        );
        expect(bar.backgroundColor, isNot(equals(bar.color)));
      }
      await tester.tap(find.text('2026-01'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ChoiceChip, 'Overview').hitTestable(),
        findsOneWidget,
      );
    },
  );

  for (final hidden in [true, false]) {
    testWidgets('Paired monthly bars respect balance privacy, hidden=$hidden', (
      tester,
    ) async {
      final repo = _Reports()..multipleMonths = true;
      await _mountReports(tester, repo, hidden: hidden);
      expect(repo.trends, 0);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Monthly trend'));
      await tester.pumpAndSettle();
      expect(repo.trends, 1);
      expect(
        find.text('February 2026'),
        hidden ? findsNothing : findsOneWidget,
      );
      expect(
        find.textContaining('Rp 223'),
        hidden ? findsNothing : findsOneWidget,
      );
      expect(
        find.byType(LinearProgressIndicator),
        hidden ? findsNothing : findsNWidgets(4),
      );
    });
  }

  for (final hidden in [true, false]) {
    testWidgets(
      'Summary loads the preview only in view and shares trend data, hidden=$hidden',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 680));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repo = _Reports()
          ..multipleMonths = true
          ..earlierMonths = true;
        await _mountReports(tester, repo, hidden: hidden);
        expect(repo.trends, 0);
        final link = find.widgetWithText(ListTile, 'Monthly trend');
        await tester.scrollUntilVisible(
          link,
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(repo.trends, hidden ? 0 : 1);
        expect(find.text('Feb'), hidden ? findsNothing : findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Rp 223')),
          hidden ? findsNothing : findsWidgets,
        );
        expect(find.text('Dec'), hidden ? findsNothing : findsOneWidget);
        expect(find.text('Nov'), findsNothing);
        if (!hidden) {
          final first = tester.getCenter(find.text('Dec'));
          final last = tester.getCenter(find.text('Feb'));
          expect(last.dx - first.dx, greaterThan(180));
        }
        await tester.ensureVisible(link);
        await tester.pumpAndSettle();
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(repo.trends, 1);
        final list = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(list.position.pixels, 0);
        expect(find.widgetWithText(ListTile, '2026-02'), findsOneWidget);
      },
    );
  }

  testWidgets('Empty trend provides a distinct message', (tester) async {
    await _mountReports(tester, _Reports()..emptyTrend = true);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Monthly trend'));
    await tester.pumpAndSettle();
    expect(find.text('No monthly trend data for this period.'), findsOneWidget);
  });

  testWidgets(
    'Net income retries only the failed summary and rejects another period',
    (tester) async {
      final repo = _Reports()..offline = true;
      await _mountReports(tester, repo, month: null);
      final tab = find.widgetWithText(ChoiceChip, 'Cash reconciliation');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('Reconciled'), findsOneWidget);
      final retry = find.byTooltip('Try again');
      final error = find.text('Could not load the report.');
      await tester.scrollUntilVisible(
        retry,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      expect(error, findsOneWidget);
      repo.offline = false;
      repo.summaryPeriod = '2026-01';
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(retry, findsOneWidget);
      expect(error, findsOneWidget);
      repo.summaryPeriod = '2026-02';
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(retry, findsNothing);
      expect(error, findsNothing);
      expect(
        find.widgetWithText(ListTile, 'Net income less expense'),
        findsOneWidget,
      );
      expect(repo.summaries, ['2026-02', '2026-02', '2026-02']);
      expect(repo.statements, 1);
    },
  );

  testWidgets('Reconciliation distinguishes an exact discrepancy', (
    tester,
  ) async {
    await _mountReports(tester, _Reports()..difference = '9007199254740993');
    final tab = find.widgetWithText(ChoiceChip, 'Cash reconciliation');
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.text('Discrepancy detected'), findsOneWidget);
    expect(find.text('Reconciled'), findsNothing);
    final amount = find.text('Rp 9,007,199,254,740,993');
    await tester.scrollUntilVisible(
      amount,
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(amount, findsOneWidget);
  });
}
