import '../../domain/entities/quotation.dart';

/// Kontrak akses data quotation (backend: QuotationsController).
///
/// Endpoint backend:
///   GET    /quotations?status=&projectId=&search=&skip=&take=
///   GET    /quotations/project/:projectId
///   GET    /quotations/:id
///   GET    /quotations/:id/preview
///   POST   /quotations            {projectId, quotationNumber, discountPercent?, discountAmount?, taxAmount?, notes?, items:[...]}
///   PATCH  /quotations/:id        {quotationNumber?, discountPercent?, discountAmount?, taxAmount?, notes?, items?}
///   PATCH  /quotations/:id/status {status: 'APPROVED'|'REJECTED', note?}
abstract class QuotationRepository {
  /// Daftar quotation lintas proyek (terfilter/status/search).
  ///
  /// [status] : 'DRAFT'|'SENT'|'APPROVED'|'REJECTED' (opsional)
  /// [projectId] : filter berdasarkan proyek (opsional)
  /// [search] : cari quotationNumber / nama project (opsional)
  /// [skip] / [take] : pagination (default 0 / 10)
  Future<
      ({
        List<Quotation> data,
        int total,
      })> listQuotations({
    String? status,
    String? projectId,
    String? search,
    int page,
    int limit,
  });

  Future<List<Quotation>> listQuotationsByProject(String projectId);

  Future<Quotation> getQuotation(String id);

  /// Data lengkap untuk preview dokumen quotation (termasuk klien/perusahaan).
  Future<Map<String, dynamic>> getPreview(String id);

  Future<void> createQuotation(Map<String, dynamic> payload);

  Future<void> updateQuotation(String id, Map<String, dynamic> payload);

  Future<void> updateQuotationStatus(
    String id, {
    required String status,
    String? note,
  });
}
