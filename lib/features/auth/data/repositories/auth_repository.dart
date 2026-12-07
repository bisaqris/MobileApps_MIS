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
    await Future.wait([
      storage.write(key: StorageKeys.accessToken, value: accessToken),
      if (refreshToken.isNotEmpty)
        storage.write(key: StorageKeys.refreshToken, value: refreshToken),
      storage.write(key: StorageKeys.userData, value: jsonEncode(user.toJson())),
    ]);
  }

  Future<String?> getAccessToken() =>
      storage.read(key: StorageKeys.accessToken);

  Future<User?> getStoredUser() async {
    final data = await storage.read(key: StorageKeys.userData);
    if (data == null) return null;
    try {
      return User.fromJson(jsonDecode(data) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearTokens() async {
    await Future.wait([
      storage.delete(key: StorageKeys.accessToken),
      storage.delete(key: StorageKeys.refreshToken),
      storage.delete(key: StorageKeys.userData),
    ]);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(dioProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
