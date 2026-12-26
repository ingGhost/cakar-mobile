import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_environment.dart';
import '../features/identity/data/identity_repository.dart';
import '../features/identity/presentation/identity_screen.dart';
import '../design_system/cakar_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../features/foundation/presentation/foundation_screen.dart';
import '../features/wallets/presentation/wallet_screen.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  final hasIdentity = identityConfigured(ref.watch(environmentProvider));
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            hasIdentity ? const IdentityScreen() : const FoundationScreen(),
      ),
      if (hasIdentity)
        GoRoute(path: '/wallets', builder: (_, _) => const WalletScreen()),
    ],
  );
  ref.onDispose(router.dispose);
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
