import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Flavor { local, dev, staging, prod }

class AppEnvironment {
  const AppEnvironment(this.flavor, {this.apiBaseUrl});

  factory AppEnvironment.fromBuild() => AppEnvironment.parse(
    appFlavor,
    const String.fromEnvironment('API_BASE_URL'),
  );

  // adb reverse maps this device loopback port to the native API. Never allow
  // a cleartext LAN destination for real development identities.
  static bool devLoopback(Flavor flavor, Uri uri) =>
      kDebugMode &&
      flavor == Flavor.dev &&
      uri.toString() == 'http://127.0.0.1:8002';

  factory AppEnvironment.parse(String? flavorName, String baseUrl) {
    if (!Flavor.values.any((value) => value.name == flavorName)) {
      throw ArgumentError('Pilih flavor local, dev, staging, atau prod.');
    }
    final flavor = Flavor.values.byName(flavorName!);
    if (baseUrl.isEmpty) return AppEnvironment(flavor);

    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        (uri.scheme != 'https' &&
            !devLoopback(flavor, uri) &&
            !(flavor == Flavor.local && uri.scheme == 'http')) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'API_BASE_URL memerlukan HTTPS, kecuali untuk emulator lokal atau loopback debug.',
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
