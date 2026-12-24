import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/utils/json_parse.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoice_repository.dart';

/// Implementasi HTTP untuk invoice (backend: InvoicesController).
/// Semua respons pakai envelop `{statusCode, message, data, meta?}`.
class HttpInvoiceRepository implements InvoiceRepository {
  HttpInvoiceRepository({required this.dio});

  final Dio dio;

  Invoice _toInvoice(dynamic body) {
    final data = unwrapApiData(body);
    if (data is! Map<String, dynamic>) {
      throw Exception('Format data invoice tidak valid.');
    }
    return Invoice.fromJson(data);
  }

  @override
  Future<({List<Invoice> data, int total})> listInvoices({
    String? status,
    String? projectId,
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.invoices,
        queryParameters: {
          if (status != null) 'status': status,
          if (projectId != null) 'projectId': projectId,
          if (search != null) 'search': search,
          'page': page,
          'limit': limit,
        },
      );
      final raw = unwrapApiData(response.data);
      List<Invoice> items;
      int total;
      if (raw is Map<String, dynamic>) {
        items = (raw['data'] as List?)
                ?.map((e) => Invoice.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
        total = parseJsonInt(raw['meta']?['total'], fallback: items.length);
      } else if (raw is List) {
        items = raw
            .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
            .toList();
        total = items.length;
      } else {
        throw Exception('Format daftar invoice tidak valid.');
      }
      return (data: items, total: total);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat daftar invoice.'),
      );
    }
  }

  @override
  Future<List<Invoice>> listInvoicesByProject(String projectId) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.invoicesByProject(projectId),
      );
      final data = unwrapApiData(response.data);
      if (data is! List) {
        throw Exception('Format daftar invoice proyek tidak valid.');
      }
      return data
          .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat invoice proyek.'),
      );
    }
  }

  @override
  Future<Invoice> getInvoice(String id) async {
    try {
      final response = await dio.get<dynamic>(
        '${ApiEndpoints.invoices}/$id',
      );
      return _toInvoice(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat detail invoice.'),
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getPreview(String id) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.invoicePreview(id),
      );
      final raw = unwrapApiData(response.data);
      if (raw is! Map<String, dynamic>) {
        throw Exception('Format preview invoice tidak valid.');
      }
      return Map<String, dynamic>.from(raw);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat preview invoice.'),
      );
    }
  }

  @override
  Future<void> createInvoice(Map<String, dynamic> payload) async {
    try {
      await dio.post<dynamic>(ApiEndpoints.invoices, data: payload);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal membuat invoice.'),
      );
    }
  }

  @override
  Future<void> updateInvoice(String id, Map<String, dynamic> payload) async {
    try {
      await dio.patch<dynamic>(
        '${ApiEndpoints.invoices}/$id',
        data: payload,
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memperbarui invoice.'),
      );
    }
  }

  @override
  Future<void> updateInvoiceStatus(
    String id, {
    required String status,
    String? note,
  }) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.invoiceStatus(id),
        data: {'status': status, if (note != null) 'note': note},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mengubah status invoice.'),
      );
    }
  }
}
