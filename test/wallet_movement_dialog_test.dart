import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_movement_dialog.dart';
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

final class _Server extends WalletRepository {
  _Server() : super(PrivateApi(Dio(), (_) async => null));

  final calls =
      <({String key, String? confirmation, Map<String, Object?> data})>[];

  @override
  Future<void> move(
    String kind,
    String operation,
    Map<String, Object?> data,
    String key, {
    String? id,
    String? confirmation,
  }) async {
    calls.add((key: key, confirmation: confirmation, data: data));
    if (confirmation == null) {
      final request = RequestOptions(path: '/api/v1/adjustments');
      throw DioException.badResponse(
        statusCode: 422,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 422,
          data: {
            'code': 'ADJUSTMENT_CONFIRMATION_REQUIRED',
            'confirmation_token': 'synthetic-proof',
            'preview': {
              'recorded_balance': '100000',
              'actual_balance': '90000',
              'delta': '-10000',
            },
          },
        ),
      );
    }
  }
}

void main() {
  testWidgets(
    'Adjustment uses the server delta and the same key for confirmation',
    (tester) async {
      final repository = _Server();
      final wallet = Wallet.fromJson({
        'id': 'wallet',
        'name': 'Kas',
        'type': 'cash',
        'balance': '100000',
        'opening_date': '2026-01-01',
        'archived': false,
        'revision': 1,
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [identityViewModelProvider.overrideWith(_Profile.new)],
          child: MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDialog<bool>(
                    context: context,
                    builder: (_) => WalletMovementDialog(
                      repository: repository,
                      wallet: wallet,
                      options: const {'wallet': 'Kas'},
                      kind: 'adjustment',
                      operation: 'create',
                    ),
                  ),
                  child: const Text('Open fixture'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open fixture'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '90000');
      await tester.enterText(fields.at(1), '2026-01-02');
      await tester.enterText(fields.at(2), 'Synthetic adjustment');
      await tester.tap(find.text('Tinjau mutasi'));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(1));
      expect(find.text('Selisih dari server: IDR -10000'), findsOneWidget);
      await tester.tap(find.text('Konfirmasi dan simpan'));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(2));
      expect(repository.calls.last.key, repository.calls.first.key);
      expect(repository.calls.last.data, repository.calls.first.data);
      expect(repository.calls.last.confirmation, 'synthetic-proof');
    },
  );
}
