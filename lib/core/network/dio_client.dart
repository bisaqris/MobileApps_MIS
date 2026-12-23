import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_interceptor.dart';

const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://projectmakro-api.zetech.id/api/v1',
);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ));

  dio.interceptors.add(AuthInterceptor(ref: ref));

  assert(() {
    // Body dan header tidak dicetak: memuat password dan token.
    dio.interceptors.add(LogInterceptor(
      requestHeader: false,
      requestBody: false,
      responseBody: false,
      error: true,
    ));
    return true;
  }());

  return dio;
});
