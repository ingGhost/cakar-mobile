import 'package:cakar/features/transactions/data/transaction_repository.dart';
import 'package:cakar/features/transactions/presentation/history_screen.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/catalog/data/catalog_repository.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _Profile extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': false,
      'min_supported_build': 1,
      'latest_build': 1,
    }),
  );
}

Entry entry(String id, {bool linked = false}) => Entry.fromJson({
  'id': id,
  'kind': 'expense',
  'amount': '50000',
  'revision': 1,
  'effective_date': '2026-12-26',
  'source_kind': 'manual',
  'wallet_id': 'wallet',
  'category_id': 'category',
  'category_name': 'Lunch',
  'wallet_name': 'Cash',
  'linked': linked,
});

class _Transactions extends TransactionRepository {
  _Transactions() : super(PrivateApi(Dio(), (_) async => null));
  final inputs = <Map<String, Object?>>[];
  final filters = <HistoryFilter>[];
  @override
  Future<HistoryPage> history(HistoryFilter filter, String? cursor) async {
    filters.add(filter);
    return (
      income: '0',
      expense: '9223372036854775808',
      items: cursor == null ? [entry('a')] : [entry('a'), entry('b')],
      next: cursor == null ? 'cursor' : null,
    );
  }

  @override
  Future<Suggestions> suggestions(CatalogKind type) async => (
    categories: [
      CatalogItem(
        id: 'category',
        name: 'Lunch',
        kind: type,
        icon: 'coffee',
        archived: false,
      ),
    ],
    places: <CatalogItem>[],
    walletId: 'wallet',
  );
  @override
  Future<Entry> write(
    Map<String, Object?> input, {
    Entry? prior,
    bool cancel = false,
    String? confirmation,
  }) async {
    inputs.add(input);
    return entry('new');
  }
}

Future<void> _launch(WidgetTester tester, _Transactions server) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(_Profile.new),
        transactionRepositoryProvider.overrideWith((ref) async => server),
        walletDetailProvider.overrideWith(
          (ref, id) async => (
            wallet: Wallet.fromJson({
              'id': id,
              'name': 'Cash',
              'balance': '100000',
              'opening_date': '2026-01-01',
              'type': 'cash',
              'archived': false,
              'revision': 1,
            }),
            openingBalance: '100000',
            history: <Map<String, dynamic>>[],
          ),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'Linked source cannot be edited or canceled by a manual command',
    () async {
      final repo = TransactionRepository(PrivateApi(Dio(), (_) async => null));
      expect(entry('a', linked: true).editable, isFalse);
      await expectLater(
        repo.write({}, prior: entry('a', linked: true), cancel: true),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'Server totals are not recomputed across pages and search changes the cursor scope',
    (tester) async {
      final server = _Transactions();
      await _launch(tester, server);
      expect(find.textContaining('9223372036854775808'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'eat');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(server.filters.last.query, 'eat');
      expect(find.text('Lunch'), findsOneWidget);
    },
  );

  testWidgets(
    'First entry uses suggested wallet, category and exact IDR, place optional',
    (tester) async {
      final server = _Transactions();
      await _launch(tester, server);
      await tester.tap(find.text('New transaction'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '0');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(server.inputs, isEmpty);
      await tester.enterText(find.byType(TextField).first, '70000');
      await tester.tap(find.text('Lunch'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(server.inputs.single, containsPair('amount', '70000'));
      expect(server.inputs.single, containsPair('wallet_id', 'wallet'));
      expect(server.inputs.single, containsPair('merchant_id', null));
      expect(server.inputs.single, containsPair('category_id', 'category'));
    },
  );
}
