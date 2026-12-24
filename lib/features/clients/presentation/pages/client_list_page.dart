import 'package:flutter/material.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../companies/presentation/providers/company_providers.dart';
import '../../domain/entities/client.dart';
import '../providers/client_providers.dart';

class ClientListPage extends ConsumerWidget {
  const ClientListPage({super.key});

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientsAsync = ref.watch(clientsProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWriteClient(role);
    final canDelete = Access.canDeleteClient(role);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(allClientsProvider.future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data Klien',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              onSearch: (v) =>
                  ref.read(clientSearchProvider.notifier).state = v,
              onAdd: canWrite ? () => _showClientForm(context, ref) : null,
              onImport: canWrite ? () => _showImportDialog(context, ref) : null,
            ),
            const SizedBox(height: 16),
            clientsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (items) => ResponsiveDataView<Client>(
                items: items,
                columns: _buildColumns(
                  context,
                  ref,
                  canWrite: canWrite,
                  canDelete: canDelete,
                ),
                emptyMessage: 'Belum ada data client.',
                footer: Text(
                  'Menampilkan ${items.length} client',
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
    BuildContext context,
    WidgetRef ref, {
    required bool canWrite,
    required bool canDelete,
  }) =>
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
          cell: (_, c) => Text(c.email.isEmpty ? '-' : c.email),
        ),
        DataColumnDef(
          label: 'Phone',
          flex: 2,
          cell: (_, c) => Text(c.phone.isEmpty ? '-' : c.phone),
        ),
        if (canWrite || canDelete)
          DataColumnDef(
            label: 'Action',
            flex: 2,
            isAction: true,
            cell: (ctx, c) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canWrite)
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: () => _showClientForm(ctx, ref, client: c),
                    icon: const Icon(Iconsax.edit_2, size: 20),
                    color: AppColors.gray500,
                  ),
                if (canDelete)
                  IconButton(
                    tooltip: 'Hapus',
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
    if (confirm != true) return;
    final ctrl = ref.read(clientControllerProvider.notifier);
    final ok = await ctrl.deleteClient(client.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Client "${client.name}" berhasil dihapus.'
            : 'Gagal menghapus client: ${ctrl.errorMessage}'),
        backgroundColor: ok ? null : AppColors.danger,
      ));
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
                  Consumer(builder: (context, ref, _) {
                    final companiesAsync = ref.watch(companiesProvider);
                    return companiesAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Memuat daftar perusahaan...',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.gray500)),
                              SizedBox(height: 8),
                              LinearProgressIndicator(),
                            ],
                          ),
                        ),
                        error: (e, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gagal memuat perusahaan: ${e.toString().replaceFirst('Exception: ', '')}',
                              style: const TextStyle(color: AppColors.danger),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => ref.invalidate(companiesProvider),
                              icon: const Icon(Iconsax.refresh, size: 16),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                        data: (companies) {
                          final validIds = companies.map((c) => c.id).toSet();
                          final currentVal = validIds.contains(selectedCompanyId)
                              ? selectedCompanyId
                              : null;
                          return DropdownButtonFormField<String>(
                            initialValue: currentVal,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Perusahaan (wajib)'),
                            items: companies
                                .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name,
                                          overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            validator: (v) => v == null || v.isEmpty
                                ? 'Perusahaan wajib dipilih'
                                : null,
                            onChanged: (v) =>
                                setSheetState(() => selectedCompanyId = v),
                          );
                        },
                      );
                  }),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama PIC (Penanggung Jawab)'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Email (opsional)'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return null;
                      return _emailRegex.hasMatch(value)
                          ? null
                          : 'Format email tidak valid';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                        labelText: 'No. Telepon (opsional)'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Alamat (opsional)'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      if (selectedCompanyId == null ||
                          selectedCompanyId!.trim().isEmpty) {
                        showValidationToast(ctx,
                            'Perusahaan wajib dipilih. Pastikan daftar perusahaan sudah dimuat.');
                        return;
                      }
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
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(client == null
                              ? 'Klien berhasil ditambahkan.'
                              : 'Klien berhasil diperbarui.'),
                        ));
                      } else {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(
                              'Gagal menyimpan klien: ${ctrl.errorMessage}'),
                          backgroundColor: AppColors.danger,
                        ));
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

  Future<void> _showImportDialog(BuildContext context, WidgetRef ref) async {
    final csvCtrl = TextEditingController();
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Impor Client (CSV)'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tempel data CSV dengan kolom: companyName, name, email, '
                  'phone, address. Baris judul opsional. Satu baris = satu client.',
                  style: TextStyle(fontSize: 12, color: AppColors.gray600),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: csvCtrl,
                  maxLines: 10,
                  minLines: 6,
                  decoration: const InputDecoration(
                    hintText:
                        'companyName,name,email,phone,address\nPT Contoh,Budi,budi@contoh.id,0812,Jalan...',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: AppColors.danger)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final parsed = _parseCsv(csvCtrl.text);
                if (parsed.error != null) {
                  setDialogState(() => error = parsed.error);
                  return;
                }
                final ctrl = ref.read(clientControllerProvider.notifier);
                final imported = await ctrl.importClients(parsed.items);
                if (!ctx.mounted) return;
                if (imported >= 0) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Berhasil mengimpor $imported client.'),
                  ));
                } else {
                  setDialogState(
                      () => error = 'Gagal impor: ${ctrl.errorMessage}');
                }
              },
              child: const Text('Impor'),
            ),
          ],
        ),
      ),
    );
  }

  static ({List<Map<String, dynamic>> items, String? error}) _parseCsv(
      String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      return (items: const [], error: 'Data CSV masih kosong.');
    }
    final items = <Map<String, dynamic>>[];
    for (var i = 0; i < lines.length; i++) {
      final cols = _splitCsvLine(lines[i]).map((c) => c.trim()).toList();
      if (i == 0 &&
          cols.isNotEmpty &&
          cols.first.toLowerCase() == 'companyname') {
        continue;
      }
      if (cols.length < 2 ||
          cols[0].isEmpty ||
          cols[1].isEmpty) {
        return (
          items: const [],
          error: 'Baris ${i + 1}: companyName dan name wajib diisi.'
        );
      }
      final email = cols.length > 2 ? cols[2] : '';
      if (email.isNotEmpty && !_emailRegex.hasMatch(email)) {
        return (
          items: const [],
          error: 'Baris ${i + 1}: format email "$email" tidak valid.'
        );
      }
      items.add({
        'companyName': cols[0],
        'name': cols[1],
        if (email.isNotEmpty) 'email': email,
        if (cols.length > 3 && cols[3].isNotEmpty) 'phone': cols[3],
        if (cols.length > 4 && cols[4].isNotEmpty) 'address': cols[4],
      });
    }
    if (items.isEmpty) {
      return (items: const [], error: 'Tidak ada data client untuk diimpor.');
    }
    if (items.length > 5000) {
      return (items: const [], error: 'Maksimal 5000 baris per impor.');
    }
    return (items: items, error: null);
  }

  static List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final current = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        result.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString());
    return result;
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.onSearch,
    required this.onAdd,
    required this.onImport,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback? onAdd;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onSearch,
      decoration: const InputDecoration(
        hintText: 'Cari nama, perusahaan, email, atau telepon...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final add = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Tambah Klien'),
    );
    final import = OutlinedButton.icon(
      onPressed: onImport,
      icon: const Icon(Iconsax.document_upload, size: 18),
      label: const Text('Impor CSV'),
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (onImport != null) import,
        if (onAdd != null) add,
      ],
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
                if (onAdd != null || onImport != null) ...[
                  const SizedBox(height: 12),
                  actions,
                ],
              ],
            )
          : Row(children: [
              Expanded(child: search),
              if (onAdd != null || onImport != null) ...[
                const SizedBox(width: 12),
                actions,
              ],
            ]),
    );
  }
}
