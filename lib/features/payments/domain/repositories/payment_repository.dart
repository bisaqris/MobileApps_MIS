import '../../domain/entities/payment.dart';

/// Kontrak akses data pembayaran proyek (backend: PaymentsController).
///
/// Endpoint backend:
///   GET  /projects/:projectId/payments   -> daftar pembayaran + ringkasan
///   POST /projects/:projectId/payments   -> {amount, paymentMethod?, bankTo?, bankAccount?, note?, paidAt?}
abstract class PaymentRepository {
  /// Daftar pembayaran pada suatu proyek (terbaru dulu).
  Future<List<Payment>> listPayments(String projectId);

  /// Ringkasan pembayaran: contractValue, totalPaid, restOfBill.
  Future<PaymentSummary> getPaymentSummary(String projectId);

  /// Catat pembayaran baru untuk suatu proyek.
  Future<void> createPayment(String projectId, Map<String, dynamic> payload);
}
