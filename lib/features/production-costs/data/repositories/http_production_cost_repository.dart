import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/production_cost.dart';
import '../../domain/repositories/production_cost_repository.dart';

/// Implementasi HTTP untuk biaya produksi (backend: ProductionCostsController).
class HttpProductionCostRepository implements ProductionCostRepository {
  HttpProductionCostRepository({required this.dio});

  final Dio dio;

  List<ProductionCost> _toList(dynamic body) {
    final data = unwrapApiData(body);
    if (data is! List) {
      throw Exception('Format daftar biaya produksi tidak valid.');
    }
    return data
        .map((e) => ProductionCost.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<ProductionCost>> listByProject(String projectId) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.productionCostsByProject(projectId),
      );
      return _toList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat biaya produksi.'),
      );
    }
  }

  @override
  Future<List<ProductionCost>> listApplications({
    String? status,
    String? search,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        '${ApiEndpoints.productionCosts}/applications',
        queryParameters: {
          if (status != null) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      return _toList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat pengajuan biaya.'),
      );
    }
  }

  @override
  Future<void> create(ProductionCost cost) async {
    try {
      await dio.post<dynamic>(
        ApiEndpoints.productionCosts,
        data: cost.toJson(),
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mengajukan biaya produksi.'),
      );
    }
  }

  @override
  Future<void> update(String id, ProductionCost cost) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.productionCostById(id),
        data: cost.toUpdateJson(),
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e,
            fallback: 'Gagal memperbarui biaya produksi.'),
      );
    }
  }

  @override
  Future<void> submit(String id, {String? note}) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.productionCostSubmit(id),
        data: {if (note != null && note.isNotEmpty) 'note': note},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e,
            fallback: 'Gagal mengajukan biaya untuk approval.'),
      );
    }
  }

  @override
  Future<void> approve(String id, {String? note}) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.productionCostApprove(id),
        data: {if (note != null && note.isNotEmpty) 'note': note},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal menyetujui biaya produksi.'),
      );
    }
  }

  @override
  Future<void> reject(String id, {required String rejectionNote}) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.productionCostReject(id),
        data: {'rejectionNote': rejectionNote},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal menolak biaya produksi.'),
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await dio.delete<dynamic>(
        ApiEndpoints.productionCostById(id),
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal menghapus biaya produksi.'),
      );
    }
  }
}
