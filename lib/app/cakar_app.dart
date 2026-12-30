import '../features/reminders/presentation/reminder_lifecycle.dart';
import '../features/reminders/presentation/reminder_settings_screen.dart';
import 'navigation/home_shell.dart';
import '../design_system/balance_visibility.dart';
import '../features/settings/presentation/appearance_view_model.dart';
import '../features/settings/presentation/device_lock_gate.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/bills/presentation/bill_screen.dart';
import '../features/debts/presentation/debt_screen.dart';
import '../features/transactions/presentation/history_screen.dart';
import '../features/transactions/data/receipt_picker.dart';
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

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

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
      if (!hasIdentity) return route.uri.path == '/' ? null : '/';
      final identity = ref.read(identityViewModelProvider);
      // Keep routes during routine polling only. A rejected access policy
      // reloads the dependency and must hide private screens immediately.
      if (identity.isRefreshing &&
          identity.value?.stage == IdentityStage.profile) {
        return null;
      }
      final profile = identity.asData?.value.stage == IdentityStage.profile;
      if (route.uri.path == '/') return profile ? '/home' : null;
      return profile ? null : '/';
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
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => HomeShell(shell: shell),
          branches: [
            for (final (path, screen) in [
              ('/home', const HomePage()),
              ('/transactions', const HistoryScreen()),
              ('/bills', const BillScreen()),
              ('/more', const MorePage()),
            ])
              StatefulShellBranch(
                routes: [GoRoute(path: path, builder: (_, _) => screen)],
              ),
          ],
        ),
      if (hasIdentity)
        GoRoute(
          path: '/reminders',
          builder: (_, _) => const ReminderSettingsScreen(),
        ),
      if (hasIdentity)
        GoRoute(
          path: '/reminder/:kind/:id',
          builder: (_, state) {
            final kind = state.pathParameters['kind'];
            final id = state.pathParameters['id']!;
            if (!_uuid.hasMatch(id)) {
              return const HomePage();
            }
            return switch (kind) {
              'bill' => BillDetail(id),
              'payable' || 'receivable' => DebtDetail(id),
              _ => const HomePage(),
            };
          },
        ),
      if (hasIdentity)
        GoRoute(path: '/account', builder: (_, _) => const IdentityScreen()),
      if (hasIdentity)
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      if (hasIdentity)
        GoRoute(path: '/debts', builder: (_, _) => const DebtScreen()),
      if (hasIdentity)
        GoRoute(path: '/catalog', builder: (_, _) => const CatalogScreen()),
      if (hasIdentity)
        GoRoute(
          path: '/wallets',
          builder: (_, state) {
            final id = state.uri.queryParameters['open'];
            return WalletScreen(
              open: id != null && _uuid.hasMatch(id) ? id : null,
            );
          },
        ),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(refresh.dispose);
  return router;
});

class CakarApp extends ConsumerWidget {
  const CakarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured = identityConfigured(ref.watch(environmentProvider));
    ref.watch(interruptedReceiptProvider);
    final appearance = ref.watch(appearanceProvider).asData?.value;
    return MaterialApp.router(
      locale: appearance?.locale == null ? null : Locale(appearance!.locale!),
      themeMode: switch (appearance?.theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      builder: (_, child) {
        final content = BalanceVisibility(
          hidden: appearance?.hide ?? true,
          child: child!,
        );
        return configured
            ? ReminderLifecycle(child: DeviceLockGate(child: content))
            : content;
      },
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: CakarTheme.light,
      darkTheme: CakarTheme.dark,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(_routerProvider),
    );
  }
}
