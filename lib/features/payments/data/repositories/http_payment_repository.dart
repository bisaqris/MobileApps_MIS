import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/payment.dart';
import '../../domain/repositories/payment_repository.dart';

/// Implementasi HTTP untuk pembayaran proyek (backend: PaymentsController).
///
/// Respons GET `projects/:projectId/payments`:
///   { payments: [...], summary: { contractValue, totalPaid, restOfBill } }
class HttpPaymentRepository implements PaymentRepository {
  HttpPaymentRepository({required this.dio});

  final Dio dio;

  List<Payment> _toPaymentList(dynamic body) {
    final raw = unwrapApiData(body);
    if (raw is! Map<String, dynamic>) {
      throw Exception('Format pembayaran tidak valid.');
    }
    final list = raw['payments'];
    if (list is! List) {
      throw Exception('Format daftar pembayaran tidak valid.');
    }
    return list
        .map((e) => Payment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Payment>> listPayments(String projectId) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.projectPayments(projectId),
      );
      return _toPaymentList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat daftar pembayaran.'),
      );
    }
  }

  @override
  Future<PaymentSummary> getPaymentSummary(String projectId) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.projectPayments(projectId),
      );
      final raw = unwrapApiData(response.data);
      if (raw is! Map<String, dynamic>) {
        throw Exception('Format ringkasan pembayaran tidak valid.');
      }
      return PaymentSummary.fromJson(raw['summary'] ?? {});
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat ringkasan pembayaran.'),
      );
    }
  }

  @override
  Future<void> createPayment(String projectId, Map<String, dynamic> payload) async {
    try {
      await dio.post<dynamic>(
        ApiEndpoints.projectPayments(projectId),
        data: payload,
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mencatat pembayaran.'),
      );
    }
  }
}
