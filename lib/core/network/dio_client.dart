import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_interceptor.dart';

const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://projectmakro-api.zetech.id/api/v1',
);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(AuthInterceptor(ref: ref));

  if (kDebugMode) {
    // Tidak mencetak header/body (mengandung token & password).
    // Hanya method, path, status dan durasi untuk diagnosis latency.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.extra['_reqStartMs'] = DateTime.now().millisecondsSinceEpoch;
          debugPrint('[API] --> ${options.method} ${options.path}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          final start = response.requestOptions.extra['_reqStartMs'] as int?;
          final ms = start == null
              ? -1
              : DateTime.now().millisecondsSinceEpoch - start;
          debugPrint(
            '[API] <-- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.path} (${ms}ms)',
          );
          handler.next(response);
        },
        onError: (error, handler) {
          final start = error.requestOptions.extra['_reqStartMs'] as int?;
          final ms = start == null
              ? -1
              : DateTime.now().millisecondsSinceEpoch - start;
          debugPrint(
            '[API] ERR ${error.response?.statusCode ?? '-'} ${error.requestOptions.method} ${error.requestOptions.path} (${ms}ms) ${error.type.name}',
          );
          handler.next(error);
        },
      ),
    );
  }

  return dio;
});
