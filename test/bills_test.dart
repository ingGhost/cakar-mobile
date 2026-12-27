import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/bills/data/bill_repository.dart';
import 'package:cakar/features/bills/presentation/bill_screen.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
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

Occurrence occurrence({String? actual, String? estimate}) =>
    Occurrence.fromJson({
      'id': 'o',
      'name': 'Fixture',
      'kind': 'installment',
      'template_id': 't',
      'period': '2024-02',
      'category_id': 'c',
      'paid_amount': '0',
      'status': 'unpaid',
      'overdue': true,
      'revision': 1,
      'template_revision': 1,
      'period_count': 6,
      'position': 2,
      'paid_periods': 1,
      'actual_target': actual,
      'estimated_amount': estimate,
      'remaining': actual ?? estimate,
    });

class _Bills extends BillRepository {
  _Bills() : super(PrivateApi(Dio(), (_) async => null));
  final queries = <BillQuery>[];
  int details = 0;
  @override
  Future<BillPayments> history(String id, int page) async =>
      (items: <BillPayment>[], more: false);
  @override
  Future<BillPage> list(BillQuery filter) async {
    queries.add(filter);
    return (
      items: [occurrence()],
      more: false,
      paid: '0',
      total: '120000',
      remaining: '120000',
      unknown: 1,
      estimated: 1,
    );
  }

  @override
  Future<Occurrence> detail(String id) async {
    details++;
    return occurrence(estimate: '120000');
  }
}

Future<void> _launch(WidgetTester tester, _Bills repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        billRepositoryProvider.overrideWith((ref) async => repo),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BillScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Checklist separates month position from paid periods and loads detail on demand',
    (tester) async {
      final repo = _Bills();
      await _launch(tester, repo);
      expect(repo.details, 0);
      expect(find.textContaining('Unknown 1'), findsOneWidget);
      await tester.tap(find.text('Arrears'));
      await tester.pumpAndSettle();
      expect(repo.queries.last.arrears, isTrue);
      await tester.tap(find.text('Fixture · 2/6'));
      await tester.pumpAndSettle();
      expect(repo.details, 1);
      expect(find.textContaining('Settled 1/6'), findsOneWidget);
      expect(find.text('Confirmed amount Unknown'), findsOneWidget);
      expect(find.text('Estimate Rp 120000'), findsWidgets);
    },
  );
  testWidgets(
    'Unknown and explicit zero differ and instalment input has a 15 year limit',
    (tester) async {
      final repo = _Bills();
      await _launch(tester, repo);
      final s = AppLocalizations.of(tester.element(find.byType(BillScreen)))!;
      expect(billAmount(s, occurrence()), 'Unknown');
      expect(billAmount(s, occurrence(estimate: '0')), 'Estimate Rp 0');
      await tester.tap(find.text('Add bill'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Instalments'));
      await tester.pumpAndSettle();
      expect(find.text('Months (1–180)'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), '181');
      await tester.scrollUntilVisible(
        find.text('Save'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('cannot exceed 180'), findsOneWidget);
    },
  );

  testWidgets(
    'Linking shows the no-debit notice and requires an expense selection',
    (tester) async {
      await _launch(tester, _Bills());
      await tester.tap(find.text('Fixture · 2/6'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pay bill'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Link expense'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not debit'), findsOneWidget);
      await tester.tap(find.text('Confirm payment'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Check the wallet'), findsOneWidget);
    },
  );
  test('A manual link sends both revisions and no cash instruction', () async {
    final dio = Dio();
    final calls = <RequestOptions>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (req, handler) {
          calls.add(req);
          handler.resolve(
            Response(
              requestOptions: req,
              statusCode: 201,
              data: <String, dynamic>{
                'data': {
                  'id': 'p',
                  'kind': 'linked',
                  'effective_date': '2026-02-02',
                  'amount': '50000',
                  'revision': 1,
                  'allocations': [
                    {'occurrence_id': 'o', 'amount': '50000', 'revision': 2},
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    final repo = BillRepository(PrivateApi(dio, (_) async => 'fixture'));
    final result = await repo.pay(occurrence(), {
      'transaction_id': 'entry',
      'transaction_revision': 3,
      'confirmed_target': '50000',
    }, null);
    expect(result.portions['o'], '50000');
    expect(calls.single.path, '/api/v1/bill-occurrences/o/link');
    expect(calls.single.data, {
      'transaction_id': 'entry',
      'transaction_revision': 3,
      'revision': 1,
      'confirmed_target': '50000',
    });
  });
}
