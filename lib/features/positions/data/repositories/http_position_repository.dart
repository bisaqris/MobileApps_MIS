import 'package:dio/dio.dart';

import '../../domain/entities/position.dart';
import '../../domain/repositories/position_repository.dart';

class HttpPositionRepository implements PositionRepository {
  HttpPositionRepository({required this.dio});

  final Dio dio;
  static const _path = '/positions';

  @override
  Future<List<Position>> fetchPositions({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>(_path);
      final data = response.data;
      List<dynamic> rawList = [];
      if (data is List) {
        rawList = data;
      } else if (data is Map && data['data'] is List) {
        rawList = data['data'] as List;
      }
      final items = rawList
          .map((e) => Position.fromJson(e as Map<String, dynamic>))
          .toList();
      final q = query.trim().toLowerCase();
      if (q.isEmpty) return items;
      return items
          .where((p) => p.name.toLowerCase().contains(q))
          .toList();
    } on DioException catch (e) {
      throw Exception(
          'Gagal memuat data position: ${e.response?.statusMessage ?? e.message}');
    }
  }

  @override
  Future<void> createPosition(Position position) async {
    try {
      await dio.post(_path, data: position.toPayload());
    } on DioException catch (e) {
      throw Exception(
          'Gagal menambah position: ${e.response?.data ?? e.message}');
    }
  }

  @override
  Future<void> updatePosition(Position position) async {
    try {
      await dio.patch('$_path/${position.id}', data: position.toPayload());
    } on DioException catch (e) {
      throw Exception(
          'Gagal mengubah position: ${e.response?.data ?? e.message}');
    }
  }

  @override
  Future<void> deletePosition(String id) async {
    try {
      await dio.delete('$_path/$id');
    } on DioException catch (e) {
      throw Exception(
          'Gagal menghapus position: ${e.response?.data ?? e.message}');
    }
  }
}
