import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_manpower_repository.dart';
import '../../data/repositories/mock_manpower_repository.dart';
import '../../domain/entities/manpower.dart';
import '../../domain/repositories/manpower_repository.dart';

// Set ke 'true' hanya untuk pengembangan offline
const bool _useMockData = false;

final manpowerRepositoryProvider = Provider<ManpowerRepository>((ref) {
  if (_useMockData) {
    return MockManpowerRepository();
  }
  final dio = ref.watch(dioProvider);
  return HttpManpowerRepository(dio: dio);
});

final manpowerSearchProvider = StateProvider<String>((ref) => '');

final manpowerListProvider = FutureProvider.autoDispose<List<Manpower>>((ref) {
  final query = ref.watch(manpowerSearchProvider);
  return ref.watch(manpowerRepositoryProvider).fetchManpower(query: query);
});

final manpowerControllerProvider =
    StateNotifierProvider<ManpowerController, AsyncValue<void>>((ref) {
  return ManpowerController(ref);
});

class ManpowerController extends StateNotifier<AsyncValue<void>> {
  ManpowerController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  Future<bool> createManpower(Manpower manpower) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(manpowerRepositoryProvider).createManpower(manpower);
      state = const AsyncValue.data(null);
      _ref.invalidate(manpowerListProvider);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateManpower(Manpower manpower) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(manpowerRepositoryProvider).updateManpower(manpower);
      state = const AsyncValue.data(null);
      _ref.invalidate(manpowerListProvider);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> deleteManpower(String id) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(manpowerRepositoryProvider).deleteManpower(id);
      state = const AsyncValue.data(null);
      _ref.invalidate(manpowerListProvider);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}
