import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../domain/entities/position.dart';
import '../providers/position_providers.dart';

class PositionListPage extends ConsumerWidget {
  const PositionListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionsAsync = ref.watch(positionsProvider);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(positionsProvider),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data Position',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              onSearch: (v) =>
                  ref.read(positionSearchProvider.notifier).state = v,
              onAdd: () => _showPositionForm(context, ref),
            ),
            const SizedBox(height: 16),
            positionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Gagal memuat data position: $e'),
              data: (items) => ResponsiveDataView<Position>(
                items: items,
                columns: _buildColumns(context, ref),
                emptyMessage: 'Belum ada data position.',
                footer: Text(
                  'Showing ${items.length} positions',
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
          BuildContext context, WidgetRef ref) =>
      [
        DataColumnDef(
          label: 'Position Name',
          flex: 2,
          isTitle: true,
          cell: (_, p) =>
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Description',
          flex: 3,
          cell: (_, p) => Text(p.description ?? '-'),
        ),
        DataColumnDef(
          label: 'Action',
          flex: 2,
          isAction: true,
          cell: (ctx, p) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showPositionForm(ctx, ref, position: p),
                icon: const Icon(Iconsax.edit_2, size: 20),
                color: AppColors.gray500,
              ),
              IconButton(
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
        title: const Text('Hapus Position'),
        content: Text('Yakin ingin menghapus position "${position.name}"?'),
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
    if (confirm == true) {
      await ref
          .read(positionControllerProvider.notifier)
          .deletePosition(position.id);
    }
  }

  Future<void> _showPositionForm(BuildContext context, WidgetRef ref,
      {Position? position}) async {
    final nameCtrl = TextEditingController(text: position?.name ?? '');
    final descCtrl = TextEditingController(text: position?.description ?? '');
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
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
                  position == null ? 'Tambah Position' : 'Edit Position',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Position'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final payload = Position(
                      id: position?.id ?? '',
                      name: nameCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                    );
                    final ctrl = ref.read(positionControllerProvider.notifier);
                    final ok = position == null
                        ? await ctrl.createPosition(payload)
                        : await ctrl.updatePosition(payload);
                    if (ctx.mounted && ok) {
                      Navigator.pop(ctx);
                    }
                  },
                  child: Text(position == null ? 'Simpan' : 'Update'),
                ),
              ],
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
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Search position...',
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
              children: [search, const SizedBox(height: 12), add])
          : Row(children: [
              Expanded(child: search),
              const SizedBox(width: 12),
              add,
            ]),
    );
  }
}
