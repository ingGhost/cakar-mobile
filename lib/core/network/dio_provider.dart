import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(environmentProvider).apiBaseUrl;
  if (baseUrl == null) throw StateError('API_BASE_URL belum dikonfigurasi.');

  final client = Dio(
    BaseOptions(
      baseUrl: baseUrl.toString(),
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      followRedirects: false,
    ),
  );
  ref.onDispose(() => client.close(force: true));
  return client;
});
