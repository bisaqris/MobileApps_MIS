import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../projects/presentation/providers/project_providers.dart';
import '../../domain/entities/approval_item.dart';
import 'production_cost_pdf.dart';

class ProductionCostPreviewPage extends ConsumerWidget {
  const ProductionCostPreviewPage({super.key, required this.item});

  final ApprovalItem item;

  String _formatDateOnly(DateTime? d) {
    if (d == null) return '-';
    final local = d.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final canViewContractValue = role == UserRole.director || role == UserRole.finance || role == UserRole.sales;
    final projectAsync = ref.watch(projectDetailProvider(item.projectId));

    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Preview PDF Biaya Produksi'),
      ),
      body: () {
        final data = projectAsync.when(
          loading: () => ProductionCostPdfData(
            item: item,
            projectName: item.projectName,
            projectOfficer: item.createdByName ?? '-',
            venue: '-',
            eventDate: '-',
            clientName: '-',
            eoName: '-',
            contractValue: 0,
            canViewContractValue: canViewContractValue,
          ),
          error: (_, __) => ProductionCostPdfData(
            item: item,
            projectName: item.projectName,
            projectOfficer: item.createdByName ?? '-',
            venue: '-',
            eventDate: '-',
            clientName: '-',
            eoName: '-',
            contractValue: 0,
            canViewContractValue: canViewContractValue,
          ),
          data: (project) => ProductionCostPdfData(
            item: item,
            projectName: project.name.isNotEmpty ? project.name : item.projectName,
            projectOfficer: project.manager.isNotEmpty ? project.manager : (item.createdByName ?? '-'),
            venue: (project.venue?.isNotEmpty == true) ? project.venue! : '-',
            eventDate: _formatDateOnly(project.eventDate ?? project.startDate ?? project.endDate),
            clientName: project.clientName.isNotEmpty ? project.clientName : '-',
            eoName: project.clientName.isNotEmpty ? project.clientName : '-',
            contractValue: project.contractValue,
            canViewContractValue: canViewContractValue,
          ),
        );
        final safeName = item.projectName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '-').toLowerCase();
        return PdfPreview(
          build: (format) async => (await buildProductionCostPdf(data)).save(),
          canChangeOrientation: false,
          canChangePageFormat: false,
          allowPrinting: true,
          allowSharing: true,
          pdfFileName: 'biaya-produksi-$safeName.pdf',
          loadingWidget: const Center(child: CircularProgressIndicator()),
          onError: (context, error) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Gagal membuat PDF: $error', textAlign: TextAlign.center),
            ),
          ),
        );
      }(),
    );
  }
}
