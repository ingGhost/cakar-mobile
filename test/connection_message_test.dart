import 'dart:async';

import 'package:cakar/core/network/connection_message.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    test('Network recovery messages preserve HTTP errors in $locale', () async {
      final strings = await AppLocalizations.delegate.load(locale);
      final request = RequestOptions(path: '/transactions');
      DioException error(DioExceptionType type) =>
          DioException(requestOptions: request, type: type);
      expect(
        connectionMessage(error(DioExceptionType.connectionError), strings),
        strings.networkUnavailable,
      );
      for (final timeout in [
        TimeoutException('timeout'),
        error(DioExceptionType.receiveTimeout),
        error(DioExceptionType.sendTimeout),
        error(DioExceptionType.connectionTimeout),
      ]) {
        expect(connectionMessage(timeout, strings), strings.requestTimeout);
      }
      expect(
        connectionMessage(error(DioExceptionType.cancel), strings),
        isNull,
      );
      for (final status in [401, 403, 409, 422, 503]) {
        final response = Response<void>(
          requestOptions: request,
          statusCode: status,
        );
        expect(
          connectionMessage(
            DioException.badResponse(
              statusCode: status,
              requestOptions: request,
              response: response,
            ),
            strings,
          ),
          isNull,
        );
      }
    });
  }
}
