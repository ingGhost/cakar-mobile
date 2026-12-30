import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reports/data/dashboard_repository.dart';
import 'package:cakar/features/reports/data/report_repository.dart';
import 'package:cakar/features/reports/presentation/report_view_model.dart';
import 'package:cakar/features/reports/presentation/reports_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Profile extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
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
  bool emptyTrend = false;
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
    if (emptyTrend) return [];
    return [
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
  Future<Reconciliation> reconcile(StatementQuery filter) async =>
      Reconciliation.fromJson({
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
    'current_month_remaining_estimate': '0',
    'estimated_obligation_count': 0,
    'unknown_obligation_count': 0,
    'arrears_known_amount': '0',
    'arrears_unknown_count': 0,
    'recent_transactions': <Map<String, dynamic>>[],
  });
}

Future<void> _mountReports(WidgetTester tester, _Reports repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        reportRepositoryProvider.overrideWith((_) async => repo),
        dashboardRepositoryProvider.overrideWith((_) async => _Dashboard()),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ReportsScreen(month: '2026-02'),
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
    },
  );

  testWidgets('Empty trend provides a distinct message', (tester) async {
    await _mountReports(tester, _Reports()..emptyTrend = true);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Monthly trend'));
    await tester.pumpAndSettle();
    expect(find.text('No monthly trend data for this period.'), findsOneWidget);
  });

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
