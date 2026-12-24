import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';
import 'package:mis_app/features/approvals/presentation/pages/production_cost_pdf.dart';

void main() {
  ApprovalItem makeItem() {
    return ApprovalItem(
      id: 'cost-1',
      projectId: 'proj-1',
      projectName: 'Project Alpha',
      category: 'Transport',
      description: 'Sewa mobil',
      executorName: 'Vendor A',
      unitPrice: 50000,
      quantity: 2,
      frequency: 1,
      period: '1 hari',
      amount: 100000,
      status: ApprovalStatus.pending,
      createdByName: 'Budi',
      createdAt: DateTime(2026, 1, 2),
    );
  }

  test('buildProductionCostPdf menghasilkan bytes PDF non-kosong', () async {
    final doc = await buildProductionCostPdf(ProductionCostPdfData(
      item: makeItem(),
      projectName: 'Project Alpha',
      projectOfficer: 'Budi',
      venue: 'Jakarta',
      eventDate: '02/01/2026',
      clientName: 'PT Klien',
      eoName: 'PT Klien',
      contractValue: 1000000,
      canViewContractValue: true,
    ));

    final bytes = await doc.save();
    expect(bytes, isNotEmpty);
    // PDF header
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('buildProductionCostPdf tetap aman saat contract value disembunyikan', () async {
    final doc = await buildProductionCostPdf(ProductionCostPdfData(
      item: makeItem(),
      projectName: 'Project Alpha',
      projectOfficer: '-',
      venue: '-',
      eventDate: '-',
      clientName: '-',
      eoName: '-',
      contractValue: 0,
      canViewContractValue: false,
    ));

    final bytes = await doc.save();
    expect(bytes, isNotEmpty);
  });
}
