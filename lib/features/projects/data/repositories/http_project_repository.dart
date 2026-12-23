import 'package:dio/dio.dart';
import 'package:mis_app/core/network/api_response.dart';
import 'package:mis_app/features/projects/data/repositories/project_model.dart';
import 'package:mis_app/features/projects/domain/entities/project.dart';
import 'package:mis_app/features/projects/domain/repositories/project_repository.dart';

class HttpProjectRepository implements ProjectRepository {
  HttpProjectRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<Project>> fetchProjects({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>(
        '/projects',
        queryParameters: {
          'limit': 100,
          if (query.trim().isNotEmpty) 'search': query.trim(),
        },
      );
      final data = response.data;
      if (data is List) {
        return data
            .map((item) => ProjectModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (data is Map && data['data'] is List) {
        return (data['data'] as List)
            .map((item) => ProjectModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return [];
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal mengambil data proyek.',
      ));
    }
  }

  @override
  Future<Project> getProjectById(String id) async {
    try {
      final response = await dio.get<dynamic>('/projects/$id');
      final raw = unwrapApiData(response.data);
      if (raw is Map<String, dynamic>) {
        final data = raw['project'] is Map<String, dynamic>
            ? raw['project'] as Map<String, dynamic>
            : raw;
        return ProjectModel.fromJson(data);
      }
      throw Exception('Format data proyek tidak valid');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat detail proyek.',
      ));
    }
  }

  @override
  Future<void> createProject(Project project) async {
    try {
      final model = ProjectModel.fromProject(project);
      await dio.post('/projects', data: model.toCreateJson());
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menambah proyek.',
      ));
    }
  }

  @override
  Future<void> updateProject(Project project, {bool statusOnly = false}) async {
    try {
      final model = ProjectModel.fromProject(project);
      await dio.patch(
        '/projects/${project.id}',
        data: model.toUpdateJson(statusOnly: statusOnly),
      );
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memperbarui proyek.',
      ));
    }
  }

  @override
  Future<void> completeProject(String id) async {
    try {
      await dio.patch('/projects/$id/complete');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menandai proyek selesai.',
      ));
    }
  }

  @override
  Future<void> deleteProject(String id) async {
    try {
      await dio.delete('/projects/$id');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menghapus proyek.',
      ));
    }
  }
}
