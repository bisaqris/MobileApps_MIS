import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/entities/user.dart';
import 'auth_state.dart';

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({required this.repository}) : super(const AuthState());

  final AuthRepository repository;

  Future<void> checkAuthStatus() async {
    final token = await repository.getAccessToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        clearError: true,
        clearUser: true,
      );
      return;
    }

    final storedUser = await repository.getStoredUser();
    if (storedUser != null) {
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: storedUser,
        clearError: true,
      );
    }

    if (repository.isMockMode) {
      if (storedUser == null) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearError: true,
          clearUser: true,
        );
      }
      return;
    }

    try {
      final freshUser = await repository.fetchMe();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: freshUser,
        clearError: true,
      );
    } on DioException {
      if (storedUser == null && state.status != AuthStatus.unauthenticated) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearError: true,
          clearUser: true,
        );
      }
    } catch (_) {
      if (storedUser == null) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearError: true,
          clearUser: true,
        );
      }
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await repository.login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
        clearError: true,
      );
    } on DioException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        errorMessage: extractApiErrorMessage(e),
        clearUser: true,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
        clearUser: true,
      );
    }
  }

  Future<void> logout() async {
    await repository.logout();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      clearError: true,
      clearUser: true,
    );
  }

  void forceLogout() {
    // Paksa logout lokal (dipakai interceptor saat 401 / token korup).
    repository.clearTokens();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Sesi Anda telah berakhir. Silakan login kembali.',
      clearUser: true,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final notifier = AuthNotifier(repository: ref.watch(authRepositoryProvider));
  notifier.checkAuthStatus();
  return notifier;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authProvider).user;
});
