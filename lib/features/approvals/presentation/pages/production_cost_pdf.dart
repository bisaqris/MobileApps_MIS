import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/approval_item.dart';

class ProductionCostPdfData {
  const ProductionCostPdfData({
    required this.item,
    required this.projectName,
    required this.projectOfficer,
    required this.venue,
    required this.eventDate,
    required this.clientName,
    required this.eoName,
    required this.contractValue,
    required this.canViewContractValue,
  });

  final ApprovalItem item;
  final String projectName;
  final String projectOfficer;
  final String venue;
  final String eventDate;
  final String clientName;
  final String eoName;
  final int contractValue;
  final bool canViewContractValue;
}

String _rupiah(num value) {
  final f = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  return f.format(value).replaceAll('\u00A0', ' ');
}

String _date(DateTime d) {
  final local = d.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _statusLabel(String raw) {
  switch (raw.toUpperCase()) {
    case 'APPROVED':
      return 'Disetujui';
    case 'REJECTED':
      return 'Ditolak';
    case 'PENDING':
      return 'Menunggu Persetujuan';
    default:
      return raw;
  }
}

pw.Widget _kv(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(value, style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );
}

pw.Widget _summaryBox(String label, String value, PdfColor bg, PdfColor border, {String? note}) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: bg,
      border: pw.Border.all(color: border, width: 0.8),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        if (note != null) ...[
          pw.SizedBox(height: 3),
          pw.Text(note, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
        ],
      ],
    ),
  );
}

Future<pw.Document> buildProductionCostPdf(ProductionCostPdfData data) async {
  final doc = pw.Document();
  final item = data.item;
  final estimateCost = item.amount;
  final estimateProfit = data.contractValue - estimateCost;
  final costPercent = data.contractValue > 0 ? (estimateCost / data.contractValue) * 100 : 0.0;
  final profitMargin = data.contractValue > 0 ? (estimateProfit / data.contractValue) * 100 : 0.0;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 1)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('MAKROMEDIA', style: const pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                pw.SizedBox(height: 2),
                pw.Text('Dokumen Pengajuan Biaya Produksi', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('BIAYA PRODUKSI', style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text('Tanggal: ${_date(item.createdAt)}', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('Status: ${_statusLabel(item.status.apiValue)}', style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              ]),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                _kv('Nama Project Officer', data.projectOfficer),
                _kv('Nama Project / Event', data.projectName),
                _kv('Nama Klien Utama', data.clientName),
              ])),
              pw.SizedBox(width: 12),
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                _kv('Venue / Lokasi', data.venue),
                _kv('Tanggal Pelaksanaan', data.eventDate),
                _kv('Nama EO / Instansi', data.eoName),
              ])),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (data.canViewContractValue)
              pw.Expanded(child: _summaryBox('Nilai Kontrak', _rupiah(data.contractValue), PdfColors.blue50, PdfColors.blue200)),
            if (data.canViewContractValue) pw.SizedBox(width: 10),
            pw.Expanded(child: _summaryBox('Estimasi Biaya Produksi', _rupiah(estimateCost), PdfColors.red50, PdfColors.red200,
                note: data.canViewContractValue ? 'Persentase: ${costPercent.toStringAsFixed(2)}%' : null)),
          ],
        ),
        if (data.canViewContractValue) ...[
          pw.SizedBox(height: 10),
          _summaryBox('Estimasi Keuntungan Proyek', _rupiah(estimateProfit), PdfColors.green50, PdfColors.green200,
              note: 'Margin: ${profitMargin.toStringAsFixed(2)}%'),
        ],
        pw.SizedBox(height: 16),
        pw.Text('Rincian Biaya Produksi', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: const {
            0: pw.FlexColumnWidth(2.4),
            1: pw.FlexColumnWidth(1.8),
            2: pw.FlexColumnWidth(1.3),
            3: pw.FlexColumnWidth(0.8),
            4: pw.FlexColumnWidth(0.7),
            5: pw.FlexColumnWidth(1.0),
            6: pw.FlexColumnWidth(1.3),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                for (final h in ['Nama Item / Jenis Pekerjaan', 'Nama Pelaksana / Toko', 'Harga Satuan', 'Jumlah', 'Freq', 'Periode', 'Sub Total'])
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(h, style: const pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                  ),
              ],
            ),
            pw.TableRow(
              children: [
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('1. ${item.category}', style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800))),
                for (var i = 0; i < 6; i++) pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('')),
              ],
            ),
            pw.TableRow(
              children: [
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(item.description.isNotEmpty ? item.description : item.category, style: const pw.TextStyle(fontSize: 8))),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(item.executorName.isNotEmpty ? item.executorName : '-', style: const pw.TextStyle(fontSize: 8))),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(_rupiah(item.unitPrice), style: const pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.right)),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${item.quantity}', style: const pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${item.frequency}', style: const pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(item.period?.isNotEmpty == true ? item.period! : '-', style: const pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
                pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(_rupiah(item.amount), style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 220,
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Biaya Produksi', style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.Text(_rupiah(item.amount), style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Text('Diajukan oleh: ${item.createdByName ?? '-'}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        if (item.rejectionNote != null && item.rejectionNote!.isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(color: PdfColors.red50, border: pw.Border.all(color: PdfColors.red200)),
            child: pw.Text('Catatan penolakan: ${item.rejectionNote}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.red900)),
          ),
        ],
      ],
    ),
  );

  return doc;
}
