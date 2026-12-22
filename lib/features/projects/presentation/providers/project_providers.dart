import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mis_app/core/network/api_endpoints.dart';
import 'package:mis_app/core/network/api_response.dart';
import 'package:mis_app/core/network/dio_client.dart';
import 'package:mis_app/features/projects/data/repositories/http_project_repository.dart';
import 'package:mis_app/features/projects/data/repositories/mock_project_repository.dart';

import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

// Set ke 'true' hanya untuk pengembangan offline
const bool _useMockData = false;

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  if (_useMockData) {
    return MockProjectRepository();
  }
  final dio = ref.watch(dioProvider);
  return HttpProjectRepository(dio: dio);
});

final projectSearchProvider = StateProvider<String>((ref) => '');
final projectCategoryFilterProvider =
    StateProvider<ProjectCategory?>((ref) => null);
final projectManagerFilterProvider = StateProvider<String?>((ref) => null);
final projectMonthFilterProvider = StateProvider<int?>((ref) => null);

final projectsProvider = FutureProvider.autoDispose<List<Project>>((ref) async {
  final query = ref.watch(projectSearchProvider);
  final category = ref.watch(projectCategoryFilterProvider);
  final manager = ref.watch(projectManagerFilterProvider);
  final month = ref.watch(projectMonthFilterProvider);
  final list =
      await ref.watch(projectRepositoryProvider).fetchProjects(query: query);
  return list.where((p) {
    final matchCat = category == null || p.category == category;
    final matchPm = manager == null || p.manager == manager;
    final matchMonth = month == null || p.referenceDate.month == month;
    return matchCat && matchPm && matchMonth;
  }).toList();
});

final allProjectsProvider = FutureProvider.autoDispose<List<Project>>((ref) {
  return ref.watch(projectRepositoryProvider).fetchProjects();
});

/// Daftar Project Manager dari endpoint khusus (bukan `GET /users` yang
/// dibatasi untuk DIREKTUR).
final projectManagersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectManagers);
  final data = unwrapApiData(res.data);
  if (data is List) {
    return data.whereType<Map<String, dynamic>>().toList();
  }
  if (data is Map && data['data'] is List) {
    return (data['data'] as List).whereType<Map<String, dynamic>>().toList();
  }
  return [];
});

final projectDetailProvider =
    FutureProvider.autoDispose.family<Project, String>((ref, id) {
  return ref.watch(projectRepositoryProvider).getProjectById(id);
});

final projectControllerProvider =
    StateNotifierProvider<ProjectController, AsyncValue<void>>((ref) {
  return ProjectController(ref);
});

final historySearchProvider = StateProvider<String>((ref) => '');
final historyCategoryFilterProvider =
    StateProvider<ProjectCategory?>((ref) => null);
final historyYearFilterProvider = StateProvider<int?>((ref) => null);

final allHistoryProjectsProvider = FutureProvider<List<Project>>((ref) async {
  return ref.watch(projectRepositoryProvider).fetchProjects();
});

final historyProjectsProvider =
    Provider.autoDispose<AsyncValue<List<Project>>>((ref) {
  final allAsync = ref.watch(allHistoryProjectsProvider);
  final search = ref.watch(historySearchProvider).trim().toLowerCase();
  final category = ref.watch(historyCategoryFilterProvider);
  final year = ref.watch(historyYearFilterProvider);

  return allAsync.whenData((allProjects) {
    return allProjects.where((p) {
      final isCompleted = p.status == ProjectStatus.completed;
      final matchSearch = search.isEmpty ||
          p.name.toLowerCase().contains(search) ||
          p.clientName.toLowerCase().contains(search) ||
          p.manager.toLowerCase().contains(search);

      final matchCategory = category == null || p.category == category;

      final matchYear = year == null || p.referenceDate.year == year;
      return isCompleted && matchSearch && matchCategory && matchYear;
    }).toList();
  });
});

class ProjectController extends StateNotifier<AsyncValue<void>> {
  ProjectController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get _errorText {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidateAll(String? id) {
    _ref.invalidate(projectsProvider);
    _ref.invalidate(allProjectsProvider);
    _ref.invalidate(allHistoryProjectsProvider);
    if (id != null) _ref.invalidate(projectDetailProvider(id));
  }

  Future<bool> createProject(Project project) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(projectRepositoryProvider).createProject(project);
      state = const AsyncValue.data(null);
      _invalidateAll(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateProject(Project project, {bool statusOnly = false}) async {
    state = const AsyncValue.loading();
    try {
      await _ref
          .read(projectRepositoryProvider)
          .updateProject(project, statusOnly: statusOnly);
      state = const AsyncValue.data(null);
      _invalidateAll(project.id);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> completeProject(String id) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(projectRepositoryProvider).completeProject(id);
      state = const AsyncValue.data(null);
      _invalidateAll(id);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> deleteProject(String id) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(projectRepositoryProvider).deleteProject(id);
      state = const AsyncValue.data(null);
      _invalidateAll(id);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  String get errorMessage => _errorText;
}
