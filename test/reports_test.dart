import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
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
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(_Profile.new),
            reportRepositoryProvider.overrideWith((_) async => repo),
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
      await tester.tap(find.text('Spending categories'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 40 · 40.0%'), findsOneWidget);
      expect(repo.queries.single.category, isNull);
      expect(repo.trends, 0);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(repo.queries.last.category, 'c');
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
      expect(repo.queries.last.month, '2026-01');
    },
  );
}
