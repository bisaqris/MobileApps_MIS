import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../auth/domain/entities/user.dart';
import '../../data/repositories/http_production_cost_repository.dart';
import '../../domain/entities/production_cost.dart';
import '../../domain/repositories/production_cost_repository.dart';

final productionCostRepositoryProvider =
    Provider<ProductionCostRepository>((ref) {
  return HttpProductionCostRepository(dio: ref.watch(dioProvider));
});

/// Daftar biaya produksi proyek (dipakai tab / project detail).
final productionCostsByProjectProvider = FutureProvider.autoDispose
    .family<List<ProductionCost>, String>((ref, projectId) async {
  final repo = ref.watch(productionCostRepositoryProvider);
  return repo.listByProject(projectId);
});

/// Pengajuan untuk approval Direktur (UC09).
final costApplicationsProvider = FutureProvider.autoDispose
    .family<List<ProductionCost>, String?>((ref, status) async {
  final repo = ref.watch(productionCostRepositoryProvider);
  return repo.listApplications(status: status);
});

class ProductionCostController extends StateNotifier<AsyncValue<void>> {
  ProductionCostController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate(String projectId) {
    _ref.invalidate(productionCostsByProjectProvider(projectId));
    _ref.invalidate(costApplicationsProvider);
  }

  Future<bool> create({
    required String projectId,
    required String category,
    required double unitPrice,
    int quantity = 1,
    int frequency = 1,
    String? description,
    String? executorName,
    String? period,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).create(
            ProductionCost(
              id: '',
              projectId: projectId,
              category: category,
              description: description,
              executorName: executorName,
              unitPrice: unitPrice,
              quantity: quantity,
              frequency: frequency,
              period: period,
              amount: unitPrice * quantity * frequency,
            ),
          );
      _invalidate(projectId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> update(String id, ProductionCost cost) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).update(id, cost);
      _invalidate(cost.projectId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> submit(String id, {String? note, String? projectId}) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).submit(id, note: note);
      if (projectId != null) {
        _ref.invalidate(productionCostsByProjectProvider(projectId));
      }
      _ref.invalidate(costApplicationsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> approve(String id, {String? note, String? projectId}) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).approve(id, note: note);
      if (projectId != null) {
        _ref.invalidate(productionCostsByProjectProvider(projectId));
      }
      _ref.invalidate(costApplicationsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> reject(String id, String rejectionNote,
      {String? projectId}) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).reject(
            id,
            rejectionNote: rejectionNote,
          );
      if (projectId != null) {
        _ref.invalidate(productionCostsByProjectProvider(projectId));
      }
      _ref.invalidate(costApplicationsProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> delete(String id, String projectId) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(productionCostRepositoryProvider).delete(id);
      _invalidate(projectId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final productionCostControllerProvider =
    StateNotifierProvider<ProductionCostController, AsyncValue<void>>((ref) {
  return ProductionCostController(ref);
});

/// Role yang boleh membuat/mengedit/menghapus biaya produksi.
bool canWriteCost(UserRole? role) =>
    role != null &&
    {UserRole.director, UserRole.finance, UserRole.projectManager}
        .contains(role);

/// PM boleh submit; Direktur approve/reject.
bool canSubmitCost(UserRole? role) =>
    role != null && role == UserRole.projectManager;

bool canDecideCost(UserRole? role) => role != null && role == UserRole.director;

bool canDeleteCost(UserRole? role) => canWriteCost(role);
