import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/user.dart';
import '../datasources/dummy_accounts.dart';
import '../models/auth_response.dart';

const _useMockAuth = bool.fromEnvironment('USE_MOCK', defaultValue: false);

class AuthRepository {
  AuthRepository({required this.dio, required this.storage});

  final Dio dio;
  final FlutterSecureStorage storage;

  bool get isMockMode => _useMockAuth;

  Future<User> login({
    required String email,
    required String password,
  }) async {
    if (_useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 500));
      final user = DummyAccounts.authenticate(email, password);
      if (user == null) {
        throw Exception('Email atau password salah.');
      }
      await _persistSession(
        accessToken:
            'dummy_token_${user.id}_${DateTime.now().millisecondsSinceEpoch}',
        refreshToken: 'dummy_refresh_${user.id}',
        user: user,
      );
      return user;
    }

    final response = await dio.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      data: {'email': email, 'password': password},
    );

    final payload = unwrapApiData(response.data);
    if (payload is! Map<String, dynamic>) {
      throw Exception('Format response login tidak valid.');
    }

    final auth = AuthResponse.fromJson(payload);
    if (auth.accessToken.isEmpty) {
      throw Exception('Access token tidak ditemukan pada response.');
    }

    await _persistSession(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
      user: auth.user,
    );

    return auth.user;
  }

  Future<User> fetchMe() async {
    final response = await dio.get<Map<String, dynamic>>(ApiEndpoints.me);
    final payload = unwrapApiData(response.data);
    if (payload is! Map<String, dynamic>) {
      throw Exception('Format response profil tidak valid.');
    }
    final user = User.fromJson(payload);
    await storage.write(
      key: StorageKeys.userData,
      value: jsonEncode(user.toJson()),
    );
    return user;
  }

  Future<void> _persistSession({
    required String accessToken,
    required String refreshToken,
    required User user,
  }) async {
    // Tulis berurutan (bukan Future.wait). Di flutter_secure_storage_web,
    // penulisan paralel saat key enkripsi belum ada bisa membuat tiap key
    // memakai kunci enkripsi berbeda sehingga token tidak bisa dibaca.
    await storage.write(key: StorageKeys.accessToken, value: accessToken);
    if (refreshToken.isNotEmpty) {
      await storage.write(key: StorageKeys.refreshToken, value: refreshToken);
    }
    await storage.write(
      key: StorageKeys.userData,
      value: jsonEncode(user.toJson()),
    );
  }

  Future<String?> getAccessToken() async {
    try {
      return await storage.read(key: StorageKeys.accessToken);
    } catch (_) {
      return null;
    }
  }

  Future<User?> getStoredUser() async {
    try {
      final data = await storage.read(key: StorageKeys.userData);
      if (data == null) return null;
      return User.fromJson(jsonDecode(data) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearTokens() async {
    for (final key in const [
      StorageKeys.accessToken,
      StorageKeys.refreshToken,
      StorageKeys.userData,
    ]) {
      try {
        await storage.delete(key: key);
      } catch (_) {
        // Abaikan kegagalan hapus satu key agar key lain tetap dibersihkan.
      }
    }
  }

  /// Logout: cabut refresh token di server (best-effort), lalu hapus sesi lokal.
  Future<void> logout() async {
    try {
      final refresh = await storage.read(key: StorageKeys.refreshToken);
      if (!_useMockAuth && refresh != null && refresh.isNotEmpty) {
        await dio.post<dynamic>(
          ApiEndpoints.logout,
          data: {'refreshToken': refresh},
        );
      }
    } catch (_) {
      // Best-effort: tetap bersihkan sesi lokal meski revoke gagal.
    } finally {
      await clearTokens();
    }
  }

  Future<void> refreshToken() async {
    final refresh = await storage.read(key: StorageKeys.refreshToken);
    if (refresh == null || refresh.isEmpty) {
      throw Exception('Refresh token tidak tersedia.');
    }
    final response = await dio.post<Map<String, dynamic>>(
      ApiEndpoints.refresh,
      data: {'refreshToken': refresh},
    );
    final payload = unwrapApiData(response.data);
    if (payload is! Map<String, dynamic>) {
      throw Exception('Format response refresh token tidak valid.');
    }
    final accessToken =
        (payload['accessToken'] ?? payload['token'] ?? '').toString();
    final newRefresh = (payload['refreshToken'] ?? '').toString();
    if (accessToken.isEmpty) {
      throw Exception('Access token kosong pada response refresh.');
    }
    await storage.write(key: StorageKeys.accessToken, value: accessToken);
    if (newRefresh.isNotEmpty) {
      await storage.write(key: StorageKeys.refreshToken, value: newRefresh);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(dioProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
