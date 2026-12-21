import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../companies/presentation/providers/company_providers.dart';
import '../../domain/entities/client.dart';
import '../providers/client_providers.dart';

class ClientListPage extends ConsumerWidget {
  const ClientListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientsAsync = ref.watch(clientsProvider);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(clientsProvider),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data Client',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              onSearch: (v) =>
                  ref.read(clientSearchProvider.notifier).state = v,
              onAdd: () => _showClientForm(context, ref),
            ),
            const SizedBox(height: 16),
            clientsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Gagal memuat data client: $e'),
              data: (items) => ResponsiveDataView<Client>(
                items: items,
                columns: _buildColumns(context, ref),
                emptyMessage: 'Belum ada data client.',
                footer: Text(
                  'Showing ${items.length} clients',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<Client>> _buildColumns(
          BuildContext context, WidgetRef ref) =>
      [
        DataColumnDef(
          label: 'Name',
          flex: 2,
          isTitle: true,
          cell: (_, c) =>
              Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Company',
          flex: 2,
          cell: (_, c) => Text(c.companyName ?? '-'),
        ),
        DataColumnDef(
          label: 'Email',
          flex: 2,
          cell: (_, c) => Text(c.email),
        ),
        DataColumnDef(
          label: 'Phone',
          flex: 2,
          cell: (_, c) => Text(c.phone),
        ),
        DataColumnDef(
          label: 'Action',
          flex: 2,
          isAction: true,
          cell: (ctx, c) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _showClientForm(ctx, ref, client: c),
                icon: const Icon(Iconsax.edit_2, size: 20),
                color: AppColors.gray500,
              ),
              IconButton(
                onPressed: () => _confirmDelete(ctx, ref, c),
                icon: const Icon(Iconsax.trash, size: 20),
                color: AppColors.danger,
              ),
            ],
          ),
        ),
      ];

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Client client) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Client'),
        content: Text('Yakin ingin menghapus client "${client.name}"?'),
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
      await ref.read(clientControllerProvider.notifier).deleteClient(client.id);
    }
  }

  Future<void> _showClientForm(BuildContext context, WidgetRef ref,
      {Client? client}) async {
    final nameCtrl = TextEditingController(text: client?.name ?? '');
    final emailCtrl = TextEditingController(text: client?.email ?? '');
    final phoneCtrl = TextEditingController(text: client?.phone ?? '');
    final addressCtrl = TextEditingController(text: client?.address ?? '');
    String? selectedCompanyId = client?.companyId;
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
                    client == null ? 'Tambah Client' : 'Edit Client',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  ref.watch(companiesProvider).when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Gagal memuat company: $e'),
                        data: (companies) {
                          final validIds = companies.map((c) => c.id).toSet();
                          final currentVal = validIds.contains(selectedCompanyId)
                              ? selectedCompanyId
                              : null;
                          return DropdownButtonFormField<String>(
                            value: currentVal,
                            decoration: const InputDecoration(
                                labelText: 'Company (Opsional)'),
                            items: companies
                                .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name),
                                    ))
                                .toList(),
                            onChanged: (v) =>
                                setSheetState(() => selectedCompanyId = v),
                          );
                        },
                      ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama PIC'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'No. Telepon'),
                    keyboardType: TextInputType.phone,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Alamat'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final payload = Client(
                        id: client?.id ?? '',
                        name: nameCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        companyId: selectedCompanyId,
                        address: addressCtrl.text.trim(),
                      );
                      final ctrl = ref.read(clientControllerProvider.notifier);
                      final ok = client == null
                          ? await ctrl.createClient(payload)
                          : await ctrl.updateClient(payload);
                      if (ctx.mounted && ok) {
                        Navigator.pop(ctx);
                      }
                    },
                    child: Text(client == null ? 'Simpan' : 'Update'),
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
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Search client...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final add = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Tambah Klien'),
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
