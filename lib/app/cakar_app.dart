import '../features/reports/presentation/reports_screen.dart';
import '../features/bills/presentation/bill_screen.dart';
import '../features/debts/presentation/debt_screen.dart';
import '../features/transactions/presentation/history_screen.dart';
import '../features/catalog/presentation/catalog_screen.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_environment.dart';
import '../features/identity/data/identity_repository.dart';
import '../features/identity/presentation/identity_screen.dart';
import '../features/identity/presentation/identity_view_model.dart';
import '../design_system/bootstrap_status.dart';
import '../design_system/cakar_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../features/wallets/presentation/wallet_screen.dart';

class _RouteRefresh extends ChangeNotifier {
  void update() => notifyListeners();
}

final _routerProvider = Provider<GoRouter>((ref) {
  final environment = ref.watch(environmentProvider);
  final hasIdentity = identityConfigured(environment);
  final refresh = _RouteRefresh();
  if (hasIdentity) {
    ref.listen(identityViewModelProvider, (_, _) => refresh.update());
  }
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (_, route) {
      if (route.uri.path == '/') return null;
      if (!hasIdentity) return '/';
      final identity = ref.read(identityViewModelProvider);
      if (identity.isLoading &&
          identity.value?.stage == IdentityStage.profile) {
        return null;
      }
      return identity.asData?.value.stage == IdentityStage.profile ? null : '/';
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => hasIdentity
            ? const IdentityScreen()
            : ConfigurationRecoveryScreen(
                localDebug: environment.flavor == Flavor.local,
              ),
      ),
      if (hasIdentity)
        GoRoute(
          path: '/reports',
          builder: (_, state) {
            final month = state.uri.queryParameters['month'];
            return ReportsScreen(
              month:
                  month != null &&
                      RegExp(r'^(?!0000)[0-9]{4}-(0[1-9]|1[0-2])$')
                          .hasMatch(month)
                  ? month
                  : null,
            );
          },
        ),
      if (hasIdentity)
        GoRoute(path: '/bills', builder: (_, _) => const BillScreen()),
      if (hasIdentity)
        GoRoute(
          path: '/transactions',
          builder: (_, _) => const HistoryScreen(),
        ),
      if (hasIdentity)
        GoRoute(path: '/debts', builder: (_, _) => const DebtScreen()),
      if (hasIdentity)
        GoRoute(path: '/catalog', builder: (_, _) => const CatalogScreen()),
      if (hasIdentity)
        GoRoute(path: '/wallets', builder: (_, _) => const WalletScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(refresh.dispose);
  return router;
});

class CakarApp extends ConsumerWidget {
  const CakarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: CakarTheme.light,
    darkTheme: CakarTheme.dark,
    debugShowCheckedModeBanner: false,
    routerConfig: ref.watch(_routerProvider),
  );
}
