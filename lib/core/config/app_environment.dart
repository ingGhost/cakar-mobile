import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Flavor { local, dev, staging, prod }

class AppEnvironment {
  const AppEnvironment(this.flavor, {this.apiBaseUrl});

  factory AppEnvironment.fromBuild() => AppEnvironment.parse(
    appFlavor,
    const String.fromEnvironment('API_BASE_URL'),
  );

  factory AppEnvironment.parse(String? flavorName, String baseUrl) {
    if (!Flavor.values.any((value) => value.name == flavorName)) {
      throw ArgumentError('Pilih flavor local, dev, staging, atau prod.');
    }
    final flavor = Flavor.values.byName(flavorName!);
    if (baseUrl.isEmpty) return AppEnvironment(flavor);

    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        (uri.scheme != 'https' &&
            !(flavor == Flavor.local && uri.scheme == 'http')) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'API_BASE_URL memerlukan HTTPS, kecuali untuk flavor local.',
      );
    }
    return AppEnvironment(flavor, apiBaseUrl: uri);
  }

  final Flavor flavor;
  final Uri? apiBaseUrl;
}

final environmentProvider = Provider<AppEnvironment>((ref) {
  throw StateError('Environment harus disediakan saat bootstrap.');
});
