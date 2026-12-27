import 'dart:async';

import 'package:cakar/design_system/collection_loading.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_screen.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Verified extends IdentityViewModel {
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

void main() {
  testWidgets(
    'Wallets display the server total and preserve archived history',
    (tester) async {
      final wallet = Wallet.fromJson({
        'id': 'fixture',
        'name': 'Dana',
        'type': 'cash',
        'balance': '9223372036854775807',
        'opening_date': '2026-01-01',
        'archived': true,
        'revision': 2,
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(_Verified.new),
            walletListProvider.overrideWith(
              (ref, filter) async => (
                wallets: filter.includeArchived ? [wallet] : <Wallet>[],
                total: '18446744073709551614',
                hasMore: false,
              ),
            ),
            walletDetailProvider.overrideWith(
              (ref, id) async => (
                wallet: wallet,
                openingBalance: '9223372036854775807',
                history: [
                  {
                    'effective_date': '2026-01-01',
                    'type': 'opening',
                    'amount': '9223372036854775807',
                  },
                ],
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: WalletScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp 18.446.744.073.709.551.614'), findsOneWidget);
      expect(find.text('Dana'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.textContaining('Diarsipkan'), findsOneWidget);
      await tester.tap(find.text('Dana'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat mutasi terakhir'), findsOneWidget);
      expect(find.text('Aktifkan kembali'), findsOneWidget);
      expect(find.text('Rp 9.223.372.036.854.775.807'), findsOneWidget);
      expect(find.text('IDR 9223372036854775807'), findsOneWidget);
    },
  );

  testWidgets('Wallet pagination is on demand and ignores duplicated IDs', (
    tester,
  ) async {
    final requests = <int>[];
    var failNext = true;

    Wallet row(String id) => Wallet.fromJson({
      'id': id,
      'name': id,
      'type': 'cash',
      'balance': '0',
      'opening_date': '2026-01-01',
      'archived': false,
      'revision': 1,
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          identityViewModelProvider.overrideWith(_Verified.new),
          walletListProvider.overrideWith((ref, filter) async {
            requests.add(filter.page);
            if (filter.page == 2 && failNext) {
              failNext = false;
              throw StateError('Simulated network failure');
            }
            return (
              wallets: [
                row('First wallet'),
                if (filter.page == 2) row('Second wallet'),
              ],
              total: '0',
              hasMore: filter.page == 1,
            );
          }),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests, [1]);
    await tester.tap(find.text('Load more wallets'));
    await tester.pumpAndSettle();
    expect(find.text('First wallet'), findsOneWidget);
    expect(find.text('Wallets could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(requests, [1, 2, 2]);
    expect(find.text('First wallet'), findsOneWidget);
    expect(find.text('Second wallet'), findsOneWidget);
    expect(find.text('Load more wallets'), findsNothing);
  });
  testWidgets('A late page cannot replace a filtered or refreshed list', (
    tester,
  ) async {
    final pending = Completer<WalletList>();
    final nextPage = Completer<WalletList>();
    final queries = <({bool includeArchived, int page})>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          identityViewModelProvider.overrideWith(_Verified.new),
          walletListProvider.overrideWith((ref, filter) async {
            queries.add(filter);
            if (queries.length == 1) return pending.future;
            if (filter.page == 2) return nextPage.future;
            return (wallets: <Wallet>[], total: '22', hasMore: false);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CollectionLoading), findsOneWidget);
    expect(find.textContaining('IDR'), findsNothing);
    pending.complete((wallets: <Wallet>[], total: '10', hasMore: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load more wallets'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    nextPage.complete((wallets: <Wallet>[], total: '777', hasMore: true));
    await tester.pumpAndSettle();
    expect(find.text('Rp 22'), findsOneWidget);
    expect(find.text('Load more wallets'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 380));
    await tester.pumpAndSettle();
    expect(queries, [
      (includeArchived: false, page: 1),
      (includeArchived: false, page: 2),
      (includeArchived: true, page: 1),
      (includeArchived: true, page: 1),
    ]);
  });
}
