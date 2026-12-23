import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../domain/entities/skill.dart';
import '../../domain/repositories/skill_repository.dart';
import 'skill_model.dart';

class HttpSkillRepository implements SkillRepository {
  HttpSkillRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<Skill>> fetchSkills({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>('/manpower/skills');
      final data = response.data;
      List<dynamic> list = const [];

      if (data is List) {
        list = data;
      } else if (data is Map && data['data'] is List) {
        list = data['data'] as List;
      }

      final items = list
          .map((item) => SkillModel.fromJson(item as Map<String, dynamic>))
          .toList();

      final q = query.trim().toLowerCase();
      if (q.isEmpty) return items;
      return items.where((s) => s.name.toLowerCase().contains(q)).toList();
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal mengambil data skill.',
      ));
    }
  }

  @override
  Future<Skill> createSkill(String name, {bool isActive = true}) async {
    try {
      final response = await dio.post<dynamic>(
        '/manpower/skills',
        data: {'name': name.trim(), 'isActive': isActive},
      );
      final payload = unwrapApiData(response.data);
      if (payload is Map<String, dynamic>) {
        return SkillModel.fromJson(payload);
      }
      return Skill(
          id: '',
          name: name.trim(),
          isActive: isActive,
          createdAt: DateTime.now());
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menambah skill.',
      ));
    }
  }

  @override
  Future<Skill> updateSkill(String id, String name,
      {bool isActive = true}) async {
    try {
      final response = await dio.patch<dynamic>(
        '/manpower/skills/$id',
        data: {'name': name.trim(), 'isActive': isActive},
      );
      final payload = unwrapApiData(response.data);
      if (payload is Map<String, dynamic>) {
        return SkillModel.fromJson(payload);
      }
      return Skill(id: id, name: name.trim(), isActive: isActive);
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memperbarui skill.',
      ));
    }
  }

  @override
  Future<void> deleteSkill(String id) async {
    try {
      await dio.delete<dynamic>('/manpower/skills/$id');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menghapus skill.',
      ));
    }
  }
}
