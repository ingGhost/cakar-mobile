import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/debts/data/debt_repository.dart';
import 'package:cakar/features/debts/presentation/debt_screen.dart';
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

class _Loans extends DebtRepository {
  _Loans() : super(PrivateApi(Dio(), (_) async => null));
  final requests = <LoanFilter>[];
  final inputs = <Map<String, Object?>>[];
  int reads = 0;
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

Future<void> _launch(WidgetTester tester, _Loans repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        debtRepositoryProvider.overrideWith((ref) async => repo),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DebtScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Loans retain server precision, reset page on filter and load payments only inside detail',
    (tester) async {
      final repo = _Loans();
      await _launch(tester, repo);
      expect(repo.reads, 0);
      expect(find.textContaining('9007199254740992'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(repo.requests.last.page, 2);
      await tester.tap(find.text('Partial'));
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
      expect(repo.inputs.single['principal'], '9007199254740993');
      expect(repo.inputs.single['origin_kind'], 'existing');
      expect(repo.inputs.single.containsKey('wallet_id'), isFalse);
    },
  );
}
