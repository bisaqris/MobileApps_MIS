import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../storage/secure_storage.dart';
import 'api_endpoints.dart';
import 'api_response.dart';

/// Interceptor otentikasi dengan auto-refresh token + single-flight queue.
///
/// Desain:
/// - Bukan `QueuedInterceptor`: semua request berjalan parallel; request yang
///   kena 401 menunggu satu refresh bersamaan (single-flight) lewat
///   `Completer<String?>`.
/// - Panggilan `/auth/refresh` dan retry memakai `Dio` terpisah
///   (`_plainDio`) yang TANPA `AuthInterceptor` supaya tidak terjadi
///   rekursi/deadlock. Request awal tetap di-retry via plain dio dengan
///   header baru; guard `_retried` mencegah loop.
/// - `forceLogout()` hanya dipanggil saat: refresh token tidak ada,
///   server refresh menolak (401/403), payload refresh tidak valid, atau
///   retry tetap 401. Timeout/koneksi error TIDAK memaksa logout.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.ref});

  final Ref ref;

  static const _publicPaths = [
    ApiEndpoints.login,
    ApiEndpoints.refresh,
    ApiEndpoints.health,
    '/register',
    '/forgot-password',
  ];

  /// Dio tanpa interceptor, dipakai khusus untuk refresh & retry.
  /// Base/timeout/header disamakan dengan `dio_client.dart` (_baseUrl);
  /// jaga tetap sinkron bila konfigurasi base berubah.
  Dio? _plainDio;

  /// Single-flight: satu refresh untuk banyak request 401 bersamaan.
  Completer<String?>? _refreshCompleter;

  bool _isPublic(String path) => _publicPaths.any((p) => path.contains(p));

  Dio _getPlainDio() {
    final existing = _plainDio;
    if (existing != null) return existing;
    final dio = Dio(BaseOptions(
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://projectmakro-api.zetech.id/api/v1',
      ),
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));
    _plainDio = dio;
    return dio;
  }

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
      token = await storage
          .read(key: StorageKeys.accessToken)
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
          error: 'Gagal membaca sesi (timeout). Silakan coba lagi.',
        ),
      );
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
    final options = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    final alreadyRetried = options.extra['_retried'] == true;

    if (!is401 || _isPublic(options.path)) {
      return handler.next(err);
    }

    // Retry sudah pernah dijalankan dan tetap 401 -> sesi tidak valid.
    if (alreadyRetried) {
      ref.read(authProvider.notifier).forceLogout();
      return handler.next(err);
    }

    _handleRefresh(err, handler);
  }

  void _handleRefresh(DioException err, ErrorInterceptorHandler handler) {
    final existing = _refreshCompleter;
    if (existing != null && !existing.isCompleted) {
      // Refresh lain sedang berjalan: tunggu token yang sama.
      existing.future.then((token) {
        if (token == null) return handler.next(err);
        _retryRequest(err, token, handler);
      }, onError: (Object _) => handler.next(err));
      return;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    _performRefresh().then((token) {
      if (!completer.isCompleted) completer.complete(token);
      if (identical(_refreshCompleter, completer)) _refreshCompleter = null;
      if (token == null) return handler.next(err);
      _retryRequest(err, token, handler);
    }, onError: (Object _) {
      if (!completer.isCompleted) completer.complete(null);
      if (identical(_refreshCompleter, completer)) _refreshCompleter = null;
      handler.next(err);
    });
  }

  /// Coba refresh. Mengembalikan access token baru, atau `null`.
  /// `null` + forceLogout hanya untuk kasus auth dianggap tidak valid;
  /// untuk transient (timeout/koneksi) return null TANPA forceLogout.
  Future<String?> _performRefresh() async {
    final storage = ref.read(secureStorageProvider);
    String? refresh;
    try {
      refresh = await storage
          .read(key: StorageKeys.refreshToken)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    }
    if (refresh == null || refresh.isEmpty) {
      ref.read(authProvider.notifier).forceLogout();
      return null;
    }

    try {
      final response = await _getPlainDio().post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refreshToken': refresh},
      );
      final payload = unwrapApiData(response.data);
      if (payload is! Map<String, dynamic>) {
        ref.read(authProvider.notifier).forceLogout();
        return null;
      }
      final access =
          (payload['accessToken'] ?? payload['token'] ?? '').toString();
      final newRefresh = (payload['refreshToken'] ?? '').toString();
      if (access.isEmpty) {
        ref.read(authProvider.notifier).forceLogout();
        return null;
      }
      await storage.write(key: StorageKeys.accessToken, value: access);
      if (newRefresh.isNotEmpty) {
        await storage.write(key: StorageKeys.refreshToken, value: newRefresh);
      }
      return access;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        ref.read(authProvider.notifier).forceLogout();
        return null;
      }
      // Timeout/connection/5xx: transient — tetap paksa request asli gagal
      // tanpa logout (user boleh coba lagi / jaringan diperbaiki).
      return null;
    } catch (_) {
      return null;
    }
  }

  void _retryRequest(
    DioException err,
    String token,
    ErrorInterceptorHandler handler,
  ) {
    final options = err.requestOptions;
    options.extra['_retried'] = true;
    options.headers['Authorization'] = 'Bearer $token';
    _getPlainDio().fetch<dynamic>(options).then(
      (response) => handler.resolve(response),
      onError: (Object e) {
        if (e is DioException && e.response?.statusCode == 401) {
          ref.read(authProvider.notifier).forceLogout();
        }
        handler.next(e is DioException ? e : err);
      },
    );
  }
}
