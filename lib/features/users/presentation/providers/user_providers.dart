import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_user_repository.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/user_repository.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return HttpUserRepository(dio: ref.watch(dioProvider));
});

final userSearchProvider = StateProvider<String>((ref) => '');

/// Seluruh pengguna dari server (hanya DIREKTUR boleh baca).
final usersProvider = FutureProvider.autoDispose<List<UserAccount>>((ref) {
  final query = ref.watch(userSearchProvider).trim().toLowerCase();
  return ref.watch(userRepositoryProvider).fetchUsers().then((list) {
    if (query.isEmpty) return list;
    return list.where((u) {
      return u.name.toLowerCase().contains(query) ||
          u.email.toLowerCase().contains(query);
    }).toList();
  });
});

/// Project Manager aktif untuk dropdown/filter formulir proyek.
final projectManagersProvider =
    FutureProvider.autoDispose<List<UserAccount>>((ref) {
  return ref.watch(userRepositoryProvider).fetchProjectManagers();
});

/// Tim Produksi aktif untuk assign task & anggota tim proyek.
final productionTeamProvider =
    FutureProvider.autoDispose<List<UserAccount>>((ref) {
  return ref.watch(userRepositoryProvider).fetchProductionTeam();
});

final userControllerProvider =
    StateNotifierProvider<UserController, AsyncValue<void>>((ref) {
  return UserController(ref);
});

class UserController extends StateNotifier<AsyncValue<void>> {
  UserController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate() {
    _ref.invalidate(usersProvider);
    _ref.invalidate(projectManagersProvider);
    _ref.invalidate(productionTeamProvider);
  }

  Future<bool> createUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(userRepositoryProvider).createUser(
            UserAccount(
              id: '',
              name: name,
              email: email,
              role: role,
              isActive: true,
            ),
            password: password,
          );
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateUser(UserAccount user) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(userRepositoryProvider).updateUser(user.id, user);
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}
