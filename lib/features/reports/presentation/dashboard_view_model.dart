import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';

final dashboardProvider = FutureProvider.autoDispose.family<Dashboard, String?>(
  (ref, month) async =>
      (await ref.watch(dashboardRepositoryProvider.future)).read(month),
  retry: (_, _) => null,
);
