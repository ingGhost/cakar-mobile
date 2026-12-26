import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/cakar_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../features/foundation/presentation/foundation_screen.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const FoundationScreen())],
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
