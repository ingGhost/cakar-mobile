import 'package:cakar/core/config/app_environment.dart';
import 'package:cakar/core/network/dio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Every Android flavor starts without a default API', () {
    for (final flavor in Flavor.values) {
      final environment = AppEnvironment.parse(flavor.name, '');
      expect(environment.flavor, flavor);
      expect(environment.apiBaseUrl, isNull);
    }
  });

  test('Missing flavor and invalid URLs are rejected', () {
    expect(() => AppEnvironment.parse(null, ''), throwsArgumentError);
    expect(() => AppEnvironment.parse('release', ''), throwsArgumentError);
    expect(() => AppEnvironment.parse('dev', '/api/v1'), throwsFormatException);
  });

  test('Dio uses the explicitly configured URL without making a request', () {
    final environment = AppEnvironment.parse(
      'local',
      'http://127.0.0.1:8000/api/v1/',
    );
    final container = ProviderContainer.test(
      overrides: [environmentProvider.overrideWithValue(environment)],
    );
    expect(
      container.read(dioProvider).options.baseUrl,
      environment.apiBaseUrl.toString(),
    );
  });

  test(
    'only the exact Android debug bridge is a valid development HTTP origin',
    () {
      const origin = 'http://127.0.0.1:8002';
      expect(AppEnvironment.parse('dev', origin).apiBaseUrl.toString(), origin);
      for (final invalid in [
        'http://127.0.0.1:8001',
        'http://127.0.0.1:19080',
        'http://192.168.1.2:8002',
        'http://10.0.2.2:8002',
        '$origin/api',
        '$origin?next=other',
        'http://user@127.0.0.1:8002',
      ]) {
        expect(
          () => AppEnvironment.parse('dev', invalid),
          throwsFormatException,
        );
      }
      for (final stage in ['prod', 'staging']) {
        expect(
          () => AppEnvironment.parse(stage, origin),
          throwsFormatException,
        );
      }
    },
  );

  test('Remote development, staging and production require HTTPS', () {
    for (final flavor in [Flavor.dev, Flavor.staging, Flavor.prod]) {
      expect(
        () => AppEnvironment.parse(flavor.name, 'http://example.invalid'),
        throwsFormatException,
      );
      expect(
        AppEnvironment.parse(
          flavor.name,
          'https://example.invalid',
        ).apiBaseUrl?.scheme,
        'https',
      );
    }
  });
}
