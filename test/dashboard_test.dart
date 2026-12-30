import 'package:cakar/app/navigation/home_shell.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/balance_visibility.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:cakar/features/announcements/announcement_panel.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/reports/data/dashboard_repository.dart';
import 'package:cakar/features/reports/presentation/dashboard_panel.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Reports extends DashboardRepository {
  _Reports() : super(PrivateApi(Dio(), (_) async => null));

  bool fail = true;
  final months = <String?>[];

  @override
  Future<Dashboard> read(String? month) async {
    months.add(month);
    if (fail) throw StateError('Synthetic network failure');
    return Dashboard.fromJson({
      'month': month ?? '2026-04',
      'current_month': '2026-04',
      'balance_as_of': '2026-04-01',
      'current_wallet_total': '7500000',
      'available_estimate': '-500000',
      'income': month == null ? '0' : '500000',
      'expense': '0',
      'debt_remaining': '6000000',
      'receivable_remaining': '0',
      'current_month_remaining_estimate': '8000000',
      'estimated_obligation_count': 1,
      'unknown_obligation_count': 2,
      'arrears_known_amount': '100000',
      'arrears_unknown_count': 1,
      'recent_transactions': [],
    });
  }
}

class _SignedInWithOptionalUpdate extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': true,
      'min_supported_build': androidBuild,
      'latest_build': androidBuild + 1,
      'message': 'A newer build is available',
    }),
  );
}

void main() {
  testWidgets(
    'Dashboard hides loaded amounts visually and from semantics without refetching',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 3000);
      addTearDown(tester.view.reset);
      final repo = _Reports()..fail = false;
      final hide = ValueNotifier(false);
      addTearDown(hide.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => repo),
          ],
          child: MaterialApp(
            theme: CakarTheme.dark,
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: ValueListenableBuilder(
              valueListenable: hide,
              builder: (context, hidden, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: BalanceVisibility(hidden: hidden, child: child!),
              ),
              child: const Scaffold(body: DashboardPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp 7.500.000'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'7\.500\.000')), findsWidgets);
      hide.value = true;
      await tester.pumpAndSettle();
      final money = RegExp(
        r'Rp|7\.?500\.?000|500\.?000|8\.?000\.?000|100\.?000|6\.?000\.?000',
      );
      expect(find.textContaining(money), findsNothing);
      expect(find.bySemanticsLabel(money), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Disembunyikan')), findsWidgets);
      hide.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Rp 7.500.000'), findsOneWidget);
      expect(repo.months, [null]);
    },
  );

  testWidgets('A restored session can dismiss an optional update', (
    tester,
  ) async {
    final repo = _Reports()..fail = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWith((ref) async => repo),
          announcementsProvider.overrideWith((ref) async => []),
          identityViewModelProvider.overrideWith(
            _SignedInWithOptionalUpdate.new,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A newer build is available'), findsOneWidget);
    expect(find.text('Rp 7,500,000'), findsOneWidget);

    final strings = AppLocalizations.of(tester.element(find.byType(HomePage)))!;
    await tester.tap(find.widgetWithText(TextButton, strings.updateLater));
    await tester.pumpAndSettle();
    expect(find.text('A newer build is available'), findsNothing);
    expect(find.text('Rp 7,500,000'), findsOneWidget);
  });

  testWidgets(
    'Dashboard retries and labels negative estimates and unknown debt',
    (tester) async {
      final repo = _Reports();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => repo),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: DashboardPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load the overview.'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();
      expect(repo.months, [null, null]);
      expect(find.text('Rp 7,500,000'), findsOneWidget);
      expect(find.text('2026-04 · Rp −500,000'), findsOneWidget);
      expect(find.text('Unknown 2'), findsOneWidget);
      expect(find.text('Arrears with unknown amounts 1'), findsOneWidget);
    },
  );
}
