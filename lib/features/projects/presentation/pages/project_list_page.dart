import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:mis_app/features/projects/presentation/widget/project_form_sheet.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/entities/project.dart';
import '../providers/project_providers.dart';

/// Contoh implementasi pola "Tabel di layar lebar, List of Cards di layar kecil".
/// Pola yang sama dipakai ulang untuk Data SDM, Data Klien, Persetujuan, dst.
class ProjectListPage extends ConsumerWidget {
  const ProjectListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final role = ref.watch(authProvider).user?.role;
    final isFinancialRole = role == UserRole.director ||
        role == UserRole.finance ||
        role == UserRole.sales;
    final canAdd = Access.canCreateProject(role);
    final canEdit = Access.canUpdateProject(role);
    final canDelete = Access.canDeleteProject(role);
    final canComplete = Access.canCompleteProject(role);
    final hasAnyAction = canEdit || canDelete || canComplete;
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(projectsProvider),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daftar Proyek',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              canAdd: canAdd,
              onSearch: (v) =>
                  ref.read(projectSearchProvider.notifier).state = v,
            ),
            const SizedBox(height: 16),
            projects.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (items) => ResponsiveDataView<Project>(
                items: items,
                columns: _buildColumns(
                  context,
                  ref,
                  isFinancialRole: isFinancialRole,
                  canEdit: canEdit,
                  canDelete: canDelete,
                  canComplete: canComplete,
                  hasAnyAction: hasAnyAction,
                ),
                onRowTap: (p) {
                  context.push('/projects/${p.id}');
                },
                footer: Text(
                    'Menampilkan ${items.length} proyek',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<Project>> _buildColumns(
    BuildContext context,
    WidgetRef ref, {
    required bool isFinancialRole,
    required bool canEdit,
    required bool canDelete,
    required bool canComplete,
    required bool hasAnyAction,
  }) =>
      [
        DataColumnDef(
          label: 'Project name',
          flex: 3,
          isTitle: true,
          cell: (_, p) =>
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
            label: 'Category', flex: 2, cell: (_, p) => Text(p.category.label)),
        DataColumnDef(
            label: 'Project manager', flex: 2, cell: (_, p) => Text(p.manager)),
        if (isFinancialRole)
          DataColumnDef(
              label: 'Contract Value',
              flex: 2,
              cell: (_, p) => Text(Formatters.rupiah(p.contractValue))),
        DataColumnDef(
          label: 'Event date',
          flex: 2,
          cell: (_, p) => Text(
            p.eventDate != null ? Formatters.date(p.eventDate!) : '-',
          ),
        ),
        DataColumnDef(
          label: 'Status',
          flex: 2,
          cell: (_, p) => switch (p.status) {
            ProjectStatus.draft =>
              const StatusBadge(label: 'New', tone: BadgeTone.info),
            ProjectStatus.active =>
              const StatusBadge(label: 'Sedang Berjalan', tone: BadgeTone.progress),
            ProjectStatus.onHold =>
              const StatusBadge(label: 'On hold', tone: BadgeTone.neutral),
            ProjectStatus.completed =>
              const StatusBadge(label: 'Done', tone: BadgeTone.success),
            ProjectStatus.cancelled =>
              const StatusBadge(label: 'Cancelled', tone: BadgeTone.danger),
          },
        ),
        if (hasAnyAction)
          DataColumnDef(
            label: 'Action',
            flex: 2,
            isAction: true,
            cell: (context, p) => Row(mainAxisSize: MainAxisSize.min, children: [
              if (canEdit)
                IconButton(
                    tooltip: 'Edit',
                    onPressed: () =>
                        ProjectFormSheet.show(context, project: p),
                    icon: const Icon(Iconsax.edit_2, size: 20),
                    color: AppColors.gray500),
              if (canComplete && !p.isLocked)
                IconButton(
                    tooltip: 'Tandai Selesai',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                                title: const Text('Tandai Proyek Selesai'),
                                content: Text(
                                    'Yakin menandai proyek "${p.name}" selesai? '
                                    'Seluruh task proyek harus sudah berstatus DONE.'),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Batal')),
                                  FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Tandai Selesai'))
                                ],
                              ));
                      if (confirm != true) return;
                      final controller = ref.read(
                          projectControllerProvider.notifier);
                      final ok = await controller.completeProject(p.id);
                      if (!context.mounted) return;
                      if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(controller.errorMessage),
                          backgroundColor: AppColors.danger,
                        ));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Proyek ditandai selesai.')),
                        );
                      }
                    },
                    icon: const Icon(Iconsax.tick_circle, size: 20),
                    color: AppColors.success),
              if (canDelete)
                IconButton(
                    tooltip: 'Hapus',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                                title: const Text('Hapus Proyek'),
                                content: Text(
                                    'Yakin ingin menghapus proyek "${p.name}"?'),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Batal')),
                                  FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Hapus'))
                                ],
                              ));
                      if (confirm != true) return;
                      final controller =
                          ref.read(projectControllerProvider.notifier);
                      final ok = await controller.deleteProject(p.id);
                      if (!context.mounted) return;
                      if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(controller.errorMessage),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
                    icon: const Icon(Iconsax.trash, size: 20),
                    color: AppColors.danger),
            ]),
          ),
      ];
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.onSearch, required this.canAdd});
  final ValueChanged<String> onSearch;
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategory = ref.watch(projectCategoryFilterProvider);
    final selectedPm = ref.watch(projectManagerFilterProvider);
    final selectedMonth = ref.watch(projectMonthFilterProvider);
    final allProjects = ref.watch(allProjectsProvider).valueOrNull ?? [];
    final pmList = allProjects
        .map((p) => p.manager)
        .where((m) => m.trim().isNotEmpty && m != '-')
        .toSet()
        .toList()
      ..sort();

    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Cari nama proyek...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final add = FilledButton.icon(
      onPressed: () => ProjectFormSheet.show(context),
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Tambah Proyek'),
    );

    final filtersRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'All',
            isSelected: selectedCategory == null,
            onSelected: () =>
                ref.read(projectCategoryFilterProvider.notifier).state = null,
          ),
          const SizedBox(width: 6),
          for (final cat in ProjectCategory.values) ...[
            _buildChip(
              label: cat.label,
              isSelected: selectedCategory == cat,
              onSelected: () =>
                  ref.read(projectCategoryFilterProvider.notifier).state = cat,
            ),
            const SizedBox(width: 6),
          ],
          const SizedBox(width: 8),
          DropdownButton<String?>(
            value: pmList.contains(selectedPm) ? selectedPm : null,
            hint: const Text('Semua PM', style: TextStyle(fontSize: 12)),
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Semua PM', style: TextStyle(fontSize: 12)),
              ),
              for (final pm in pmList)
                DropdownMenuItem<String?>(
                  value: pm,
                  child: Text(pm, style: const TextStyle(fontSize: 12)),
                ),
            ],
            onChanged: (v) =>
                ref.read(projectManagerFilterProvider.notifier).state = v,
          ),
          const SizedBox(width: 8),
          DropdownButton<int?>(
            value: selectedMonth,
            hint: const Text('Semua Bulan', style: TextStyle(fontSize: 12)),
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Semua Bulan', style: TextStyle(fontSize: 12)),
              ),
              for (var m = 1; m <= 12; m++)
                DropdownMenuItem<int?>(
                  value: m,
                  child: Text(const ['','Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'][m], style: const TextStyle(fontSize: 12)),
                ),
            ],
            onChanged: (v) =>
                ref.read(projectMonthFilterProvider.notifier).state = v,
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          context.isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                      search,
                      if (canAdd) ...[const SizedBox(height: 12), add],
                    ])
              : Row(children: [
                  Expanded(child: search),
                  if (canAdd) ...[const SizedBox(width: 12), add],
                ]),
          const SizedBox(height: 12),
          filtersRow,
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: AppColors.primary50,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.gray600,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 11,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.stroke,
      ),
    );
  }
}
