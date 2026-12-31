import 'package:cakar/features/bills/presentation/payoff_screen.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/features/bills/data/bill_repository.dart';
import 'package:cakar/features/bills/presentation/bill_payment_form.dart';
import 'package:cakar/features/bills/presentation/bill_screen.dart';
import 'package:cakar/features/bills/presentation/bill_view_model.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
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

Occurrence occurrence({
  String? actual,
  String? estimate,
  String? wallet,
  String paid = "0",
  String status = 'unpaid',
}) => Occurrence.fromJson({
  'id': 'o',
  'name': 'Fixture',
  'kind': 'installment',
  'template_id': 't',
  'period': '2024-02',
  'category_id': 'c',
  'wallet_id': wallet,
  'paid_amount': paid,
  'status': status,
  'overdue': true,
  'revision': 1,
  'template_revision': 1,
  'period_count': 6,
  'position': 2,
  'paid_periods': 1,
  'actual_target': actual,
  'estimated_amount': estimate,
  'remaining': actual == null
      ? estimate
      : (BigInt.parse(actual) - BigInt.parse(paid)).toString(),
});

class _Bills extends BillRepository {
  _Bills() : super(PrivateApi(Dio(), (_) async => null));
  final queries = <BillQuery>[];
  int scheduleReads = 0;
  String scheduleState = 'active';
  int scheduleRevision = 1;
  @override
  Future<Schedule> template(String id) async {
    scheduleReads++;
    return Schedule.fromJson({
      'id': id,
      'name': 'Fixture',
      'kind': 'installment',
      'status': scheduleState,
      'category_id': 'c',
      'start_month': '2024-01',
      'period_count': 6,
      'revision': scheduleRevision,
    });
  }

  int details = 0;
  Occurrence item = occurrence();
  String? action;
  Map<String, Object?>? payment;

  @override
  Future<BillPayment> pay(
    Occurrence row,
    Map<String, Object?> payload,
    String? proof,
  ) async {
    payment = payload;
    return BillPayment.fromJson({
      'id': 'payment',
      'kind': 'direct',
      'amount': payload['amount'],
      'effective_date': payload['effective_date'],
      'revision': 1,
      'allocations': [],
    });
  }

  @override
  Future<SchedulePage> templates(int page) async => (
    items: [
      for (final kind in ['recurring', 'installment'])
        Schedule.fromJson({
          'id': kind,
          'name': kind,
          'category_id': 'c',
          'kind': kind,
          'start_month': '2024-01',
          'revision': 2,
          'status': 'active',
        }),
    ],
    more: false,
  );
  @override
  Future<List<Occurrence>> remaining(Schedule schedule) async => [occurrence()];
  @override
  Future<void> change(
    Schedule schedule,
    String action,
    Map<String, Object?> fields,
  ) async {
    this.action = action;
  }

  @override
  Future<BillPayments> history(String id, int page) async =>
      (items: <BillPayment>[], more: false);
  @override
  Future<BillPage> list(BillQuery filter) async {
    queries.add(filter);
    return (
      items: [item],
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

Future<void> _launch(
  WidgetTester tester,
  _Bills repo, {
  bool hidden = false,
  Widget home = const BillScreen(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        billRepositoryProvider.overrideWith((ref) async => repo),
        walletDetailProvider.overrideWith(
          (ref, id) async => (
            wallet: Wallet.fromJson({
              'id': id,
              'name': 'Fixture wallet',
              'type': 'cash',
              'balance': '200000',
              'opening_date': '2024-01-01',
              'archived': false,
              'revision': 1,
            }),
            openingBalance: '200000',
            history: <Map<String, dynamic>>[],
          ),
        ),
      ],
      child: MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => BalanceVisibility(hidden: hidden, child: child!),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Review actions remain usable at 320 dp with enlarged Indonesian text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await billReview(
                    context,
                    'Konfirmasi pembayaran',
                    'Rp 125.000',
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );
      final s = AppLocalizations.of(tester.element(find.text('Buka')))!;
      for (final choice in [false, true]) {
        await tester.tap(find.text('Buka'));
        await tester.pumpAndSettle();
        final button = find
            .text(choice ? s.trxConfirm : s.cancelDeletion)
            .hitTestable();
        expect(button, findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(result, choice);
      }
    },
  );

  testWidgets('Month controls and arrears remain reachable at 320 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Bills();
    await _launch(tester, repo);
    final first = repo.queries.last.month;
    final strings = AppLocalizations.of(
      tester.element(find.byType(BillScreen)),
    )!;
    final next = find.text(strings.walletNext).hitTestable();
    final arrears = find.text(strings.billArrears).hitTestable();
    expect(next, findsOneWidget);
    expect(arrears, findsOneWidget);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(repo.queries.last.month, isNot(first));
    await tester.tap(arrears);
    await tester.pumpAndSettle();
    expect(repo.queries.last.arrears, isTrue);
  });

  testWidgets(
    'Instalment progress uses paid count and the selected period separately',
    (tester) async {
      final repo = _Bills();
      await _launch(
        tester,
        repo,
        home: const BillScreen(template: 't', selectedPeriod: '2024-02'),
      );
      expect(repo.queries.single.template, 't');
      expect(find.text('2024-02 · 2/6'), findsOneWidget);
      expect(find.text('Settled 1/6'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1 / 6,
      );
      expect(repo.scheduleReads, 1);
      await tester.tap(find.text('Early payoff'));
      await tester.pumpAndSettle();
      expect(find.byType(PayoffScreen), findsOneWidget);
      expect(repo.payment, isNull);
    },
  );

  for (final stale in [true, false]) {
    testWidgets('Payoff blocked for changed or ended schedule, stale=$stale', (
      tester,
    ) async {
      final repo = _Bills()
        ..scheduleRevision = stale ? 2 : 1
        ..scheduleState = stale ? 'active' : 'ended';
      await _launch(tester, repo, home: const BillScreen(template: 't'));
      expect(find.text('Early payoff'), findsNothing);
      if (stale) {
        expect(find.text('Bill changed. Refresh details.'), findsOneWidget);
      }
      expect(repo.payment, isNull);
    });
  }
  testWidgets('Checklist opens review without recording a payment', (
    tester,
  ) async {
    final repo = _Bills();
    await _launch(tester, repo);
    final box = find.byType(Checkbox);
    expect(tester.widget<Checkbox>(box).value, isFalse);
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(find.byType(BillPaymentForm), findsOneWidget);
    expect(repo.payment, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(box).value, isFalse);
    expect(repo.payment, isNull);
  });

  for (final status in ['partial', 'paid']) {
    testWidgets('Checklist reflects $status from the server', (tester) async {
      final repo = _Bills()
        ..item = occurrence(
          actual: '100',
          paid: status == 'paid' ? '100' : '30',
          status: status,
        );
      await _launch(tester, repo);
      final box = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(box.value, status == 'paid' ? isTrue : isNull);
      expect(box.onChanged, status == 'paid' ? isNull : isNotNull);
      expect(repo.payment, isNull);
    });
  }

  testWidgets('Checklist rows mask amounts when balances are hidden', (
    tester,
  ) async {
    await _launch(tester, _Bills(), hidden: true);
    await tester.tap(find.text('Fixture · 2/6'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rp 120,000'), findsNothing);
    expect(find.text('Estimate'), findsWidgets);
    expect(find.text('Hidden'), findsWidgets);
  });
  test(
    'Early payoff requires a confirmed value and retains exact large amounts',
    () {
      expect(
        () => payoffParts([occurrence(estimate: '250')], {}),
        throwsFormatException,
      );
      final part = payoffParts(
        [occurrence()],
        {'o': '9007199254740993'},
      ).single;
      expect(part['amount'], '9007199254740993');
      expect(part['revision'], 1);
    },
  );
  testWidgets('A schedule opens only its own periods and history at 320 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Bills();
    await _launch(tester, repo);
    await tester.tap(find.byTooltip('Manage schedules'));
    await tester.pumpAndSettle();
    expect(find.text('Recurring · Active'), findsOneWidget);
    expect(find.text('Instalments · Active'), findsOneWidget);
    await tester.tap(find.text('View periods and history').first);
    await tester.pumpAndSettle();
    expect(repo.queries.last.template, 'recurring');
    expect(repo.queries.last.month, isNull);
    expect(repo.action, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Pausing is explicit and explains the history boundary', (
    tester,
  ) async {
    final repo = _Bills();
    await _launch(tester, repo);
    await tester.tap(find.byTooltip('Manage schedules'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(find.textContaining('arrears are preserved'), findsOneWidget);
    expect(repo.action, isNull);
    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();
    expect(repo.action, 'pause');
  });
  testWidgets(
    'Early payoff displays unknown targets and blocks incomplete submission',
    (tester) async {
      await _launch(tester, _Bills());
      await tester.tap(find.byTooltip('Manage schedules'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Early payoff'));
      await tester.pumpAndSettle();
      expect(find.textContaining('every unknown period'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Confirmed amount · 2024-02'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Confirm payment'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Confirm payment'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Check the wallet'), findsOneWidget);
    },
  );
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
      expect(find.text('Estimate'), findsOneWidget);
      expect(find.text('Rp 120,000'), findsOneWidget);
    },
  );
  testWidgets(
    'Unknown and explicit zero differ and instalment input has a 15 year limit',
    (tester) async {
      final repo = _Bills();
      await _launch(tester, repo);
      final context = tester.element(find.byType(BillScreen));
      final s = AppLocalizations.of(context)!;
      expect(billAmount(context, s, occurrence()), 'Unknown');
      expect(
        billAmount(context, s, occurrence(estimate: '0')),
        'Estimate Rp 0',
      );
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
    await repo.undo(result, null);
    expect(calls.last.path, '/api/v1/bill-payments/p/unlink');
    expect(calls.last.data, {'revision': 1});
  });

  testWidgets(
    'a partial bill checks the allocation before review and masks the paid summary',
    (tester) async {
      final repo = _Bills();
      await _launch(
        tester,
        repo,
        hidden: true,
        home: BillPaymentForm(
          occurrence(actual: '50000', paid: '12000', wallet: 'wallet'),
        ),
      );
      expect(find.text('Paid Hidden'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(1), '38001');
      await tester.scrollUntilVisible(
        find.text('Confirm payment'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm payment'));
      await tester.pumpAndSettle();
      expect(find.text('Payment exceeds the remaining bill.'), findsOneWidget);
      expect(find.byType(BillReviewDetails), findsNothing);
      await tester.enterText(find.byType(TextField).at(1), '38000');
      final submit = find.text('Confirm payment');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.byType(BillReviewDetails), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Payment exceeds the remaining bill.'), findsNothing);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.byType(BillReviewDetails), findsOneWidget);
      expect(repo.payment, isNull);
    },
  );

  testWidgets(
    'Payment review shows the resolved wallet and keeps fee separate',
    (tester) async {
      final repo = _Bills();
      await _launch(
        tester,
        repo,
        home: BillPaymentForm(occurrence(actual: '50000', wallet: 'wallet')),
      );
      await tester.enterText(find.byType(TextField).at(1), '30000');
      await tester.scrollUntilVisible(
        find.text('Fee or interest paid'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField).at(2), '1500');
      final confirm = find.text('Confirm payment');
      await tester.scrollUntilVisible(
        confirm,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      final summary = find.byType(BillReviewDetails);
      expect(summary, findsOneWidget);
      for (final value in [
        'Fixture wallet',
        'Rp 50,000',
        'Rp 30,000',
        'Rp 1,500',
      ]) {
        expect(
          find.descendant(of: summary, matching: find.text(value)),
          findsOneWidget,
        );
      }
      expect(repo.payment, isNull);
      await tester.tap(find.text('I understand, continue'));
      await tester.pumpAndSettle();
      expect(repo.payment, containsPair('wallet_id', 'wallet'));
      expect(repo.payment, containsPair('amount', '30000'));
      expect(repo.payment, containsPair('fee', '1500'));
    },
  );
}
