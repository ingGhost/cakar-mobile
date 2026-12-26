import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';

const androidBuild = int.fromEnvironment(
  'CAKAR_ANDROID_BUILD',
  defaultValue: 1,
);

const androidBuildHeaders = {
  'X-App-Platform': 'android',
  'X-App-Build': '$androidBuild',
};

final appAccessLoaderProvider = Provider<Future<AppAccessConfig> Function()>((
  ref,
) {
  final dio = ref.watch(dioProvider);
  return () async {
    final response = await dio.get<Map<String, dynamic>>(
      '/api/v1/app-config',
      options: Options(headers: androidBuildHeaders, followRedirects: false),
    );
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Missing app configuration.');
    }
    return AppAccessConfig.fromJson(data);
  };
});

enum AppAccess { available, maintenance, updateRequired }

final class AppAccessConfig {
  AppAccessConfig.fromJson(Map<String, dynamic> json)
    : maintenance = _required<bool>(json, 'maintenance'),
      maintenanceMessage = _message(json, 'maintenance_message'),
      registrationAllowed = _required<bool>(json, 'allow_registration'),
      minimumBuild = _required<int>(json, 'min_supported_build'),
      latestBuild = _required<int>(json, 'latest_build'),
      updateMessage = _message(json, 'message'),
      updateUrl = _httpsUrl(json['update_url']) {
    if (minimumBuild < 1 ||
        latestBuild < minimumBuild ||
        latestBuild > 2147483647) {
      throw const FormatException('Invalid Android build policy.');
    }
  }

  final bool maintenance;
  final bool registrationAllowed;
  final int minimumBuild;
  final int latestBuild;
  final String? maintenanceMessage;
  final String? updateMessage;
  final Uri? updateUrl;

  AppAccess accessFor(int build) {
    if (maintenance) return AppAccess.maintenance;
    if (build < minimumBuild) return AppAccess.updateRequired;
    return AppAccess.available;
  }

  static T _required<T>(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! T) throw FormatException('Invalid $key.');
    return value;
  }

  static String? _message(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) throw FormatException('Invalid $key.');
    return value.trim().isEmpty ? null : value;
  }

  static Uri? _httpsUrl(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }
}
