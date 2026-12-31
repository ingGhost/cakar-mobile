import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/features/debts/data/debt_repository.dart';
import 'package:cakar/features/debts/presentation/debt_screen.dart';
import 'package:cakar/features/debts/presentation/payment_form.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reports/presentation/dashboard_view_model.dart';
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

class _Loans extends DebtRepository {
  _Loans() : super(PrivateApi(Dio(), (_) async => null));
  final requests = <LoanFilter>[];
  final inputs = <Map<String, Object?>>[];
  int dashboardReads = 0;
  int reads = 0;
  int reversals = 0;
  @override
  Future<Instalment> pay(
    Loan loan,
    Instalment? prior,
    Map<String, Object?>? input,
    String? proof,
  ) async {
    if (input == null) {
      reversals++;
    } else {
      inputs.add(input);
    }
    return prior!;
  }

  final item = Loan.fromJson({
    'id': 'id',
    'kind': 'payable',
    'party': 'Fixture',
    'origin_date': '2026-01-01',
    'origin_kind': 'existing',
    'principal': '9007199254740993',
    'paid': '1',
    'remaining': '9007199254740992',
    'status': 'partial',
    'overdue': true,
    'revision': 1,
  });
  @override
  Future<DebtPage<Loan>> loans(LoanFilter filter) async {
    requests.add(filter);
    return (rows: [item], more: filter.page == 1);
  }

  @override
  Future<Loan> detail(String id) async => item;
  @override
  Future<DebtPage<Instalment>> payments(String id, int page) async {
    reads++;
    return (
      rows: [
        Instalment.fromJson({
          'id': 'p',
          'wallet_id': 'wallet',
          'effective_date': '2026-02-02',
          'fee': '70',
          'principal': '1',
          'revision': 1,
        }),
      ],
      more: false,
    );
  }

  @override
  Future<Loan> create(Map<String, Object?> body, String? proof) async {
    inputs.add(body);
    return item;
  }
}

Future<void> _launch(
  WidgetTester tester,
  _Loans repo, {
  Widget home = const DebtScreen(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        dashboardProvider(null).overrideWith((ref) async {
          repo.dashboardReads++;
          throw StateError('Synthetic offline dashboard');
        }),
        debtRepositoryProvider.overrideWith((ref) async => repo),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Reversing an existing loan states there is no opening cash reversal',
    (tester) async {
      final repo = _Loans();
      await _launch(
        tester,
        repo,
        home: PaymentForm(repo.item, cancelLoan: true),
      );
      await tester.tap(find.widgetWithText(TextButton, 'Reverse loan'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('wallet balance will stay the same'),
        findsOneWidget,
      );
      expect(repo.reversals, 0);
    },
  );

  testWidgets(
    'Loans retain server precision, reset page on filter and load payments only inside detail',
    (tester) async {
      final repo = _Loans();
      await _launch(tester, repo);
      expect(repo.reads, 0);
      expect(find.textContaining('9,007,199,254,740,992'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(repo.requests.last.page, 2);
      await tester.tap(find.widgetWithText(FilterChip, 'Partial'));
      await tester.pumpAndSettle();
      expect(repo.requests.last, (kind: 'payable', status: 'partial', page: 1));
      await tester.tap(find.text('Fixture'));
      await tester.pumpAndSettle();
      expect(repo.reads, 1);
      expect(find.textContaining('Fee or interest Rp 70'), findsOneWidget);
      expect(find.textContaining('Partial · Overdue'), findsOneWidget);
    },
  );
  testWidgets(
    'New loan requires a wallet, existing principal submits without a cash account',
    (tester) async {
      final repo = _Loans();
      await _launch(tester, repo);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DebtScreen)),
        listen: false,
      );
      final subscription = container.listen(dashboardProvider(null), (_, _) {});
      addTearDown(subscription.close);
      await tester.tap(find.text('Add loan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Fixture');
      await tester.enterText(find.byType(TextField).at(1), '9007199254740993');
      Future<void> save() async {
        await tester.scrollUntilVisible(
          find.text('Save'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }

      await save();
      expect(repo.dashboardReads, 1);
      expect(repo.inputs, isEmpty);
      await tester.scrollUntilVisible(
        find.byType(Switch),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Wallet'), findsNothing);
      await save();
      expect(repo.dashboardReads, 2);
      expect(repo.inputs.single['principal'], '9007199254740993');
      expect(repo.inputs.single['origin_kind'], 'existing');
      expect(repo.inputs.single.containsKey('wallet_id'), isFalse);
    },
  );

  testWidgets('Hidden balances keep principal estimate private', (
    tester,
  ) async {
    final repo = _Loans();
    await _launch(
      tester,
      repo,
      home: BalanceVisibility(hidden: true, child: PaymentForm(repo.item)),
    );
    await tester.enterText(find.byType(TextField).first, '1');
    await tester.pumpAndSettle();
    expect(find.textContaining('Estimated remaining principal'), findsNothing);
    expect(find.textContaining('9,007,199,254,740,991'), findsNothing);
  });

  testWidgets(
    'correction checks the remaining principal plus the original payment exactly',
    (tester) async {
      final repo = _Loans();
      await _launch(tester, repo);
      await tester.tap(find.text('Fixture'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(ListTile, 'Rp 1'));
      await tester.tap(find.widgetWithText(ListTile, 'Rp 1'));
      await tester.pumpAndSettle();
      Future<void> preview(String value) async {
        await tester.ensureVisible(find.byType(TextField).first);
        await tester.enterText(find.byType(TextField).first, value);
        await tester.ensureVisible(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }

      await preview('9007199254740994');
      expect(
        find.text('Payment exceeds outstanding principal.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      await preview('9007199254740993');
      expect(find.text('Payment exceeds outstanding principal.'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Payment exceeds outstanding principal.'), findsNothing);
      await preview('9007199254740993');
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(repo.inputs, isEmpty);
    },
  );

  testWidgets(
    'Correction sends principal and fee separately and cancellation requires confirmation',
    (tester) async {
      final repo = _Loans();
      await _launch(tester, repo);
      Future<void> tapText(String value) async {
        final target = value == 'Rp 1'
            ? find.widgetWithText(ListTile, value)
            : find.text(value);
        await tester.scrollUntilVisible(
          target,
          130,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tapText('Fixture');
      await tapText('Rp 1');
      await tester.enterText(find.byType(TextField).first, '300000');
      await tester.enterText(find.byType(TextField).at(1), '900');
      await tapText('Save');
      expect(find.text('Principal: Rp 300,000'), findsOneWidget);
      expect(find.text('Fee or interest paid: Rp 900'), findsOneWidget);
      expect(repo.inputs, isEmpty);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(repo.inputs, isEmpty);
      await tapText('Save');
      await tester.tap(find.text('I understand, continue'));
      await tester.pumpAndSettle();
      expect(repo.inputs.single, containsPair('fee', '900'));
      expect(repo.inputs.single, containsPair('principal', '300000'));
      await tapText('Rp 1');
      await tester.enterText(find.byType(TextField).at(1), '999');
      await tapText('Reverse payment');
      expect(find.text('Fee or interest paid: Rp 70'), findsOneWidget);
      expect(find.text('Fee or interest paid: Rp 999'), findsNothing);
      expect(find.textContaining('2026-02-02'), findsWidgets);
      expect(repo.reversals, 0);
      await tester.tap(find.text('I understand, continue'));
      await tester.pumpAndSettle();
      expect(repo.reversals, 1);
    },
  );
  test(
    'Payment retries keep key, revision and original principal unchanged',
    () async {
      final dio = Dio();
      final calls = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (req, handler) {
            calls.add(req);
            if (calls.length == 1) {
              handler.reject(
                DioException(
                  requestOptions: req,
                  type: DioExceptionType.connectionError,
                ),
              );
            } else {
              handler.resolve(
                Response(
                  requestOptions: req,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'data': {
                      'id': 'p',
                      'wallet_id': 'wallet',
                      'principal': '300000',
                      'effective_date': '2026-02-02',
                      'fee': '500',
                      'revision': 2,
                    },
                  },
                ),
              );
            }
          },
        ),
      );
      final repo = DebtRepository(PrivateApi(dio, (_) async => 'fixture'));
      final fixture = _Loans();
      final prior = (await fixture.payments('id', 1)).rows.single;
      Future<Instalment> correct() => repo.pay(fixture.item, prior, {
        'principal': '300000',
        'fee': '500',
        'wallet_id': 'wallet',
        'effective_date': '2026-02-02',
      }, null);
      await expectLater(correct(), throwsA(isA<DioException>()));
      expect((await correct()).revision, 2);
      expect(calls.first.headers['Idempotency-Key'], isNotNull);
      expect(
        calls.last.headers['Idempotency-Key'],
        calls.first.headers['Idempotency-Key'],
      );
      expect(calls.last.path, '/api/v1/debts/id/payments/p/correct');
      expect(calls.last.data['revision'], 1);
    },
  );
}
