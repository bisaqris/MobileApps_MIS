import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_position_repository.dart';
import '../../domain/entities/position.dart';
import '../../domain/repositories/position_repository.dart';

final positionRepositoryProvider = Provider<PositionRepository>((ref) {
  return HttpPositionRepository(dio: ref.watch(dioProvider));
});

final positionSearchProvider = StateProvider<String>((ref) => '');

final positionsProvider = FutureProvider.autoDispose<List<Position>>((ref) {
  final query = ref.watch(positionSearchProvider);
  return ref.watch(positionRepositoryProvider).fetchPositions(query: query);
});

final positionControllerProvider =
    StateNotifierProvider<PositionController, AsyncValue<void>>((ref) {
  return PositionController(ref);
});

class PositionController extends StateNotifier<AsyncValue<void>> {
  PositionController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  Future<bool> createPosition(Position position) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(positionRepositoryProvider).createPosition(position);
      _ref.invalidate(positionsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updatePosition(Position position) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(positionRepositoryProvider).updatePosition(position);
      _ref.invalidate(positionsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> deletePosition(String id) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(positionRepositoryProvider).deletePosition(id);
      _ref.invalidate(positionsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}
