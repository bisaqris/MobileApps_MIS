import '../../domain/entities/production_cost.dart';

/// Kontrak akses biaya produksi (backend: ProductionCostsController).
///
/// Endpoint:
///   GET  /production-costs/project/:projectId      (SALES/FINANCE/PM/DIREKTUR)
///   GET  /production-costs/applications?status=&search=   (DIREKTUR)
///   POST /production-costs                          (PM/FINANCE/DIREKTUR)
///   PATCH /production-costs/:id                     (PM/FINANCE/DIREKTUR; bukan APPROVED)
///   PATCH /production-costs/:id/submit              (PM; body {note?})
///   PATCH /production-costs/:id/approve             (DIREKTUR; body {note?})
///   PATCH /production-costs/:id/reject              (DIREKTUR; body {rejectionNote})
///   DELETE /production-costs/:id                    (PM/FINANCE/DIREKTUR)
abstract class ProductionCostRepository {
  Future<List<ProductionCost>> listByProject(String projectId);

  /// Pengajuan untuk halaman approval Direktur (UC09).
  Future<List<ProductionCost>> listApplications({
    String? status,
    String? search,
  });

  Future<void> create(ProductionCost cost);

  Future<void> update(String id, ProductionCost cost);

  Future<void> submit(String id, {String? note});

  Future<void> approve(String id, {String? note});

  Future<void> reject(String id, {required String rejectionNote});

  Future<void> delete(String id);
}
