import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:mis_app/core/responsive/breakpoints.dart';
import 'package:mis_app/core/theme/app_colors.dart';
import 'package:mis_app/core/utils/formatters.dart';
import 'package:mis_app/core/widgets/responsive_data_view.dart';
import 'package:mis_app/core/widgets/status_badge.dart';
import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';
import 'package:mis_app/features/approvals/presentation/providers/approval_providers.dart';
import 'package:mis_app/features/approvals/presentation/pages/production_cost_preview_page.dart';
import 'package:mis_app/features/approvals/presentation/widget/approval_detail_sheet.dart';

class ApprovalListPage extends ConsumerWidget {
  const ApprovalListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approvalsAsync = ref.watch(approvalsProvider);
    final pad = context.pagePadding;

    return RefreshIndicator(
        onRefresh: () => ref.refresh(approvalsProvider.future),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Persetujuan Biaya Produksi',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(
                height: 4,
              ),
              const Text(
                  'Daftar pengajuan biaya operasional & produksi yang menunggu persetujuan.',
                  style: TextStyle(color: AppColors.gray500, fontSize: 13)),
              const SizedBox(
                height: 16,
              ),
              const _ApprovalToolbar(),
              const SizedBox(
                height: 16,
              ),
              approvalsAsync.when(
                  loading: () => const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                  error: (e, _) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          e.toString().replaceFirst('Exception: ', ''),
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ),
                  data: (items) => ResponsiveDataView<ApprovalItem>(
                        items: items,
                        columns: _buildColumns(context, ref),
                        onRowTap: (item) =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductionCostPreviewPage(item: item))),
                        emptyMessage: 'Belum ada pengajuan biaya.',
                        footer: Text('Menampilkan ${items.length} pengajuan',
                            style: Theme.of(context).textTheme.bodySmall),
                      )),
            ],
          ),
        ));
  }

  List<DataColumnDef<ApprovalItem>> _buildColumns(
          BuildContext context, WidgetRef ref) =>
      [
        DataColumnDef(
            label: 'Nama Proyek',
            flex: 3,
            isTitle: true,
            cell: (_, item) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.projectName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      item.category,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.gray500),
                    )
                  ],
                )),
        DataColumnDef(
            label: 'Deskripsi',
            flex: 3,
            cell: (_, item) => Text(item.description)),
        DataColumnDef(
            label: 'PIC / Vendor',
            flex: 2,
            cell: (_, item) => Text(item.executorName)),
        DataColumnDef(
            label: 'Total Biaya',
            flex: 2,
            cell: (_, item) => Text(
                  Formatters.rupiah(item.amount),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppColors.primary),
                )),
        DataColumnDef(
          label: 'Tanggal',
          flex: 2,
          cell: (_, item) => Text(DateFormat('dd MMM yyyy')
              .format(item.submittedAt ?? item.createdAt)),
        ),
        DataColumnDef(
            label: 'Status',
            flex: 2,
            cell: (_, item) => switch (item.status) {
                  ApprovalStatus.pending => const StatusBadge(
                      label: 'Menunggu',
                      tone: BadgeTone.progress,
                    ),
                  ApprovalStatus.approved => const StatusBadge(
                      label: 'Disetujui', tone: BadgeTone.success),
                  ApprovalStatus.rejected =>
                    const StatusBadge(label: 'Ditolak', tone: BadgeTone.danger)
                }),
        DataColumnDef(
          label: 'Aksi',
          flex: 3,
          isAction: true,
          cell: (ctx, item) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => ProductionCostPreviewPage(item: item)),
                ),
                icon: const Icon(Iconsax.document_text, size: 16),
                label: const Text('Preview PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => ApprovalDetailSheet.show(ctx, item: item),
                icon: const Icon(Iconsax.tick_square, size: 16),
                label: const Text('Detail / Proses'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.successDark,
                  side: const BorderSide(color: AppColors.successDark),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ];
}

class _ApprovalToolbar extends ConsumerWidget {
  const _ApprovalToolbar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(approvalStatusFilterProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.stroke)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (v) =>
                ref.read(approvalSearchProvider.notifier).state = v,
            decoration: const InputDecoration(
                hintText: 'Cari berdasarkan nama proyek, kategori, PIC...',
                prefixIcon: Icon(
                  Iconsax.search_normal,
                  size: 18,
                )),
          ),
          const SizedBox(
            height: 12,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(context,
                    label: 'Semua',
                    isSelected: selectedStatus == null,
                    onSelected: () => ref
                        .read(approvalStatusFilterProvider.notifier)
                        .state = null),
                const SizedBox(
                  width: 8,
                ),
                _buildFilterChip(
                  context,
                  label: 'Menunggu',
                  isSelected: selectedStatus == ApprovalStatus.pending,
                  onSelected: () => ref
                      .read(approvalStatusFilterProvider.notifier)
                      .state = ApprovalStatus.pending,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  label: 'Disetujui',
                  isSelected: selectedStatus == ApprovalStatus.approved,
                  onSelected: () => ref
                      .read(approvalStatusFilterProvider.notifier)
                      .state = ApprovalStatus.approved,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  label: 'Ditolak',
                  isSelected: selectedStatus == ApprovalStatus.rejected,
                  onSelected: () => ref
                      .read(approvalStatusFilterProvider.notifier)
                      .state = ApprovalStatus.rejected,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(BuildContext context,
      {required String label,
      required bool isSelected,
      required VoidCallback onSelected}) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: AppColors.primary50,
      labelStyle: TextStyle(
          color: isSelected ? AppColors.primary : AppColors.gray600,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12),
      side:
          BorderSide(color: isSelected ? AppColors.primary : AppColors.stroke),
    );
  }
}
