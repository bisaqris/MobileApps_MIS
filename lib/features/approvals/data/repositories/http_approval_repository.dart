import 'package:dio/dio.dart';
import 'package:mis_app/core/network/api_endpoints.dart';
import 'package:mis_app/core/network/api_response.dart';
import 'package:mis_app/features/approvals/data/repositories/approval_model.dart';
import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';
import 'package:mis_app/features/approvals/domain/entities/cost_review.dart';
import 'package:mis_app/features/approvals/domain/repositories/approval_repository.dart';

class HttpApprovalRepository implements ApprovalRepository {
  HttpApprovalRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<ApprovalItem>> fetchApprovals(
      {String query = '', ApprovalStatus? status}) async {
    try {
      // `GET /production-costs/applications` menerima query `status` dan
      // `search`; filter tetap dilakukan juga di sisi aplikasi agar hasil
      // konsisten saat backend mengabaikan salah satu parameter.
      final response = await dio.get<dynamic>(
        ApiEndpoints.productionCostApplications,
        queryParameters: {
          if (status != null) 'status': status.apiValue,
          if (query.trim().isNotEmpty) 'search': query.trim(),
        },
      );
      final data = response.data;
      List<dynamic> list = [];

      if (data is List) {
        list = data;
      } else if (data is Map && data['data'] is List) {
        list = data['data'] as List;
      }

      final items = list
          .map((item) => ApprovalModel.fromJson(item as Map<String, dynamic>))
          .toList();

      final q = query.trim().toLowerCase();
      return items.where((item) {
        final matchQuery = q.isEmpty ||
            item.projectName.toLowerCase().contains(q) ||
            item.category.toLowerCase().contains(q) ||
            item.description.toLowerCase().contains(q) ||
            item.executorName.toLowerCase().contains(q);
        final matchStatus = status == null || item.status == status;
        return matchQuery && matchStatus;
      }).toList();
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat daftar approval.',
      ));
    }
  }

  @override
  Future<ApprovalItem> getApprovalById(String id) async {
    // Backend tidak menyediakan `GET /production-costs/:id`; ambil dari daftar
    // aplikasi yang memang memuat seluruh field pengajuan.
    final items = await fetchApprovals();
    for (final item in items) {
      if (item.id == id) return item;
    }
    throw Exception('Data pengajuan biaya tidak ditemukan.');
  }

  @override
  Future<CostReview> fetchReview(String id) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.productionCostReview(id),
        // Mode agent bisa berjalan lebih lama dari timeout global 15 detik.
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      final data = unwrapApiData(response.data);
      if (data is Map<String, dynamic>) return CostReview.fromJson(data);
      throw Exception('Format analisis tidak valid.');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat analisis pengajuan.',
      ));
    }
  }

  @override
  Future<void> approveCost(String id, {String? note}) async {
    try {
      await dio.patch('/production-costs/$id/approve',
          data: note == null ? null : {'note': note});
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menyetujui pengajuan.',
      ));
    }
  }

  @override
  Future<void> rejectCost(String id, String note) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.productionCostReject(id),
        data: {'rejectionNote': note},
      );
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menolak pengajuan.',
      ));
    }
  }
}
