import '../../domain/entities/invoice.dart';

/// Kontrak akses data invoice (backend: InvoicesController).
///
/// Endpoint backend:
///   GET    /invoices?status=&projectId=&search=&skip=&take=
///   GET    /invoices/project/:projectId
///   GET    /invoices/:id
///   GET    /invoices/:id/preview
///   POST   /invoices            {projectId, quotationId?, invoiceNumber, dueDate?, paymentInstruction?, notes?, downPayment?, discountAmount?, taxPercent?, taxAmount?, paymentTermLabel?, termsOfCondition?, items:[...]}
///   PATCH  /invoices/:id        {invoiceNumber?, dueDate?, paymentInstruction?, notes?, downPayment?, discountAmount?, taxPercent?, taxAmount?, paymentTermLabel?, termsOfCondition?, items?}
///   PATCH  /invoices/:id/status {status: 'APPROVED'|'REJECTED'|'PAID'|'OVERDUE', note?}
abstract class InvoiceRepository {
  /// Daftar invoice lintas proyek.
  ///
  /// [status] : 'DRAFT'|'APPROVED'|'REJECTED'|'PAID'|'OVERDUE' (opsional)
  /// [projectId] / [search] : filter (opsional)
  /// [skip] / [take] : pagination (default 0 / 10)
  Future<
      ({
        List<Invoice> data,
        int total,
      })> listInvoices({
    String? status,
    String? projectId,
    String? search,
    int page,
    int limit,
  });

  Future<List<Invoice>> listInvoicesByProject(String projectId);

  Future<Invoice> getInvoice(String id);

  Future<Map<String, dynamic>> getPreview(String id);

  Future<void> createInvoice(Map<String, dynamic> payload);

  Future<void> updateInvoice(String id, Map<String, dynamic> payload);

  Future<void> updateInvoiceStatus(
    String id, {
    required String status,
    String? note,
  });
}
