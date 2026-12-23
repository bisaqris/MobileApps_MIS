import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../domain/entities/manpower.dart';
import '../../domain/repositories/manpower_repository.dart';
import 'manpower_model.dart';

class HttpManpowerRepository implements ManpowerRepository {
  HttpManpowerRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<Manpower>> fetchManpower({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>(
        '/manpower',
        queryParameters: {
          'limit': 100,
          if (query.trim().isNotEmpty) 'search': query.trim(),
        },
      );
      final data = response.data;
      List<dynamic> list = const [];

      if (data is List) {
        list = data;
      } else if (data is Map && data['data'] is List) {
        list = data['data'] as List;
      }

      return list
          .map((item) => ManpowerModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal mengambil data manpower.',
      ));
    }
  }

  @override
  Future<Manpower> getManpowerById(String id) async {
    try {
      final response = await dio.get<dynamic>('/manpower/$id');
      final payload = unwrapApiData(response.data);
      if (payload is Map<String, dynamic>) {
        return ManpowerModel.fromJson(payload);
      }
      throw Exception('Format data manpower tidak valid.');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat detail manpower.',
      ));
    }
  }

  @override
  Future<void> createManpower(Manpower manpower) async {
    try {
      final model = ManpowerModel.fromEntity(manpower);
      final response = await dio.post<dynamic>(
        '/manpower',
        data: model.toUpsertJson(),
      );
      final payload = unwrapApiData(response.data);
      final createdId = payload is Map ? payload['id']?.toString() : null;

      if (createdId != null &&
          createdId.isNotEmpty &&
          manpower.skillIds.isNotEmpty) {
        await dio.put<dynamic>(
          '/manpower/$createdId/skills',
          data: {'skillIds': manpower.skillIds},
        );
      }
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menambah manpower.',
      ));
    }
  }

  @override
  Future<void> updateManpower(Manpower manpower) async {
    try {
      final model = ManpowerModel.fromEntity(manpower);
      await dio.patch<dynamic>(
        '/manpower/${manpower.id}',
        data: model.toUpsertJson(),
      );
      // Selalu sinkronkan relasi skill, termasuk saat dikosongkan.
      await dio.put<dynamic>(
        '/manpower/${manpower.id}/skills',
        data: {'skillIds': manpower.skillIds},
      );
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memperbarui manpower.',
      ));
    }
  }

  @override
  Future<void> deleteManpower(String id) async {
    try {
      await dio.delete<dynamic>('/manpower/$id');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menghapus manpower.',
      ));
    }
  }
}
