import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/utils/json_parse.dart';
import '../../domain/entities/quotation.dart';
import '../../domain/repositories/quotation_repository.dart';

/// Implementasi HTTP untuk quotation (backend: QuotationsController).
///
/// Semua respons pakai envelop `{statusCode, message, data, meta?}`.
class HttpQuotationRepository implements QuotationRepository {
  HttpQuotationRepository({required this.dio});

  final Dio dio;

  Quotation _toQuotation(dynamic body) {
    final data = unwrapApiData(body);
    if (data is! Map<String, dynamic>) {
      throw Exception('Format data quotation tidak valid.');
    }
    return Quotation.fromJson(data);
  }

  @override
  Future<({List<Quotation> data, int total})> listQuotations({
    String? status,
    String? projectId,
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.quotations,
        queryParameters: {
          if (status != null) 'status': status,
          if (projectId != null) 'projectId': projectId,
          if (search != null) 'search': search,
          'page': page,
          'limit': limit,
        },
      );
      final raw = unwrapApiData(response.data);
      final List<Quotation> items;
      final int total;
      if (raw is Map<String, dynamic>) {
        items = (raw['data'] as List?)
                ?.map((e) => Quotation.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
        total = parseJsonInt(raw['meta']?['total'], fallback: items.length);
      } else if (raw is List) {
        items = raw
            .map((e) => Quotation.fromJson(e as Map<String, dynamic>))
            .toList();
        total = items.length;
      } else {
        throw Exception('Format daftar quotation tidak valid.');
      }
      return (data: items, total: total);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat daftar quotation.'),
      );
    }
  }

  @override
  Future<List<Quotation>> listQuotationsByProject(String projectId) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.quotationsByProject(projectId),
      );
      final data = unwrapApiData(response.data);
      if (data is! List) {
        throw Exception('Format daftar quotation proyek tidak valid.');
      }
      return data
          .map((e) => Quotation.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat quotation proyek.'),
      );
    }
  }

  @override
  Future<Quotation> getQuotation(String id) async {
    try {
      final response = await dio.get<dynamic>(
        '${ApiEndpoints.quotations}/$id',
      );
      return _toQuotation(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat detail quotation.'),
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getPreview(String id) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.quotationPreview(id),
      );
      final raw = unwrapApiData(response.data);
      if (raw is! Map<String, dynamic>) {
        throw Exception('Format preview quotation tidak valid.');
      }
      return Map<String, dynamic>.from(raw);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat preview quotation.'),
      );
    }
  }

  @override
  Future<void> createQuotation(Map<String, dynamic> payload) async {
    try {
      await dio.post<dynamic>(
        ApiEndpoints.quotations,
        data: payload,
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal membuat quotation.'),
      );
    }
  }

  @override
  Future<void> updateQuotation(String id, Map<String, dynamic> payload) async {
    try {
      await dio.patch<dynamic>(
        '${ApiEndpoints.quotations}/$id',
        data: payload,
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memperbarui quotation.'),
      );
    }
  }

  @override
  Future<void> updateQuotationStatus(
    String id, {
    required String status,
    String? note,
  }) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.quotationStatus(id),
        data: {'status': status, if (note != null) 'note': note},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mengubah status quotation.'),
      );
    }
  }
}
