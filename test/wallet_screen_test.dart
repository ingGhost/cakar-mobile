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
      expect(find.text('IDR 18446744073709551614'), findsOneWidget);
      expect(find.text('Dana'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.textContaining('Diarsipkan'), findsOneWidget);
      await tester.tap(find.text('Dana'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat mutasi terakhir'), findsOneWidget);
      expect(find.text('Aktifkan kembali'), findsOneWidget);
      expect(find.text('IDR 9223372036854775807'), findsNWidgets(2));
    },
  );
}
