import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device_settings.dart';

final appearanceProvider =
    AsyncNotifierProvider<AppearanceViewModel, Appearance>(
      AppearanceViewModel.new,
      retry: (_, _) => null,
    );

class AppearanceViewModel extends AsyncNotifier<Appearance> {
  @override
  Future<Appearance> build() => ref.watch(deviceSettingsProvider).appearance();

  Future<void> save(Appearance settings) async {
    await ref.read(deviceSettingsProvider).saveAppearance(settings);
    if (ref.mounted) state = AsyncData(settings);
  }
}
