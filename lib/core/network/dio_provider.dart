import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(environmentProvider).apiBaseUrl;
  if (baseUrl == null) throw StateError('API_BASE_URL belum dikonfigurasi.');

  final client = Dio(BaseOptions(baseUrl: baseUrl.toString()));
  ref.onDispose(() => client.close(force: true));
  return client;
});
