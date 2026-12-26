import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/brand_colors.dart';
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
  Widget build(BuildContext context, WidgetRef ref) => WidgetsApp.router(
    title: 'CAKAR',
    color: BrandColors.graphite,
    debugShowCheckedModeBanner: false,
    routerConfig: ref.watch(_routerProvider),
  );
}
