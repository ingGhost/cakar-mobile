import 'dart:async';

import 'package:dio/dio.dart';

import '../../l10n/generated/app_localizations.dart';

/// Keep HTTP rejections and domain failures on their own recovery paths.
String? connectionMessage(Object? error, AppLocalizations strings) {
  if (error is TimeoutException) return strings.requestTimeout;
  if (error is! DioException || error.response != null) return null;
  return switch (error.type) {
    DioExceptionType.connectionError => strings.networkUnavailable,
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => strings.requestTimeout,
    _ => null,
  };
}
