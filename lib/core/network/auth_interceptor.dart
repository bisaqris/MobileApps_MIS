import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../storage/secure_storage.dart';
import 'api_endpoints.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.ref});

  final Ref ref;

  static const _publicPaths = [
    ApiEndpoints.login,
    ApiEndpoints.health,
    '/register',
    '/forgot-password',
  ];

  bool _isPublic(String path) => _publicPaths.any((p) => path.contains(p));

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isPublic(options.path)) {
      return handler.next(options);
    }

    final storage = ref.read(secureStorageProvider);
    String? token;
    try {
      token = await storage.read(key: StorageKeys.accessToken);
    } catch (_) {
      // Token korup/tidak bisa didekripsi: paksa logout daripada request
      // menggantung tanpa pernah dikirim.
      ref.read(authProvider.notifier).forceLogout();
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: 'Sesi tidak dapat dibaca. Silakan login kembali.',
        ),
      );
    }

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401 &&
        !_isPublic(err.requestOptions.path)) {
      ref.read(authProvider.notifier).forceLogout();
    }
    handler.next(err);
  }
}
