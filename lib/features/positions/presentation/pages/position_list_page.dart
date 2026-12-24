import 'package:flutter/material.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/entities/position.dart';
import '../providers/position_providers.dart';

class PositionListPage extends ConsumerWidget {
  const PositionListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionsAsync = ref.watch(positionsProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWritePosition(role);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(positionsProvider),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data Jabatan',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              onSearch: (v) =>
                  ref.read(positionSearchProvider.notifier).state = v,
              onAdd: canWrite ? () => _showPositionForm(context, ref) : null,
            ),
            const SizedBox(height: 16),
            positionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (items) => ResponsiveDataView<Position>(
                items: items,
                columns: _buildColumns(context, ref, canWrite: canWrite),
                emptyMessage: 'Belum ada data jabatan.',
                footer: Text(
                  'Menampilkan ${items.length} jabatan',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<Position>> _buildColumns(
          BuildContext context, WidgetRef ref, {required bool canWrite}) =>
      [
        DataColumnDef(
          label: 'Position Name',
          flex: 3,
          isTitle: true,
          cell: (_, p) =>
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Status',
          flex: 2,
          cell: (_, p) => StatusBadge(
            label: p.isActive ? 'Aktif' : 'Nonaktif',
            tone: p.isActive ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
        if (canWrite)
          DataColumnDef(
            label: 'Action',
            flex: 2,
            isAction: true,
            cell: (ctx, p) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _showPositionForm(ctx, ref, position: p),
                  icon: const Icon(Iconsax.edit_2, size: 20),
                  color: AppColors.gray500,
                ),
                IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => _confirmDelete(ctx, ref, p),
                  icon: const Icon(Iconsax.trash, size: 20),
                  color: AppColors.danger,
                ),
              ],
            ),
          ),
      ];

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Position position) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jabatan'),
        content: Text('Yakin ingin menghapus jabatan "${position.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (confirm != true) return;
    final ctrl = ref.read(positionControllerProvider.notifier);
    final ok = await ctrl.deletePosition(position.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Jabatan "${position.name}" berhasil dihapus.'
            : 'Gagal menghapus jabatan: ${ctrl.errorMessage}'),
        backgroundColor: ok ? null : AppColors.danger,
      ));
    }
  }

  Future<void> _showPositionForm(BuildContext context, WidgetRef ref,
      {Position? position}) async {
    final nameCtrl = TextEditingController(text: position?.name ?? '');
    var isActive = position?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            top: 24,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    position == null ? 'Tambah Jabatan' : 'Edit Jabatan',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Jabatan'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status Aktif'),
                    subtitle: const Text(
                      'Nonaktifkan jika posisi sudah tidak digunakan.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: isActive,
                    onChanged: (v) => setSheetState(() => isActive = v),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      final payload = Position(
                        id: position?.id ?? '',
                        name: nameCtrl.text.trim(),
                        isActive: isActive,
                      );
                      final ctrl = ref.read(positionControllerProvider.notifier);
                      final ok = position == null
                          ? await ctrl.createPosition(payload)
                          : await ctrl.updatePosition(payload);
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(position == null
                              ? 'Jabatan berhasil ditambahkan.'
                              : 'Jabatan diperbarui.'),
                        ));
                      } else {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(
                              'Gagal menyimpan jabatan: ${ctrl.errorMessage}'),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
                    child: Text(position == null ? 'Simpan' : 'Update'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.onSearch, required this.onAdd});

  final ValueChanged<String> onSearch;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Cari jabatan...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final add = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Tambah Posisi'),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: context.isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                if (onAdd != null) ...[const SizedBox(height: 12), add],
              ],
            )
          : Row(children: [
              Expanded(child: search),
              if (onAdd != null) ...[const SizedBox(width: 12), add],
            ]),
    );
  }
}
