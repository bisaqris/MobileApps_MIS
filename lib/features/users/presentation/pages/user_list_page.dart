import 'package:flutter/material.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/entities/user.dart';
import '../providers/user_providers.dart';

class UserListPage extends ConsumerWidget {
  const UserListPage({super.key});

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String _roleLabel(UserRole role) => role.label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWriteUser(role);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(usersProvider.future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Manajemen Pengguna',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(
              onSearch: (v) => ref.read(userSearchProvider.notifier).state = v,
              onAdd: canWrite ? () => _showUserForm(context, ref) : null,
            ),
            const SizedBox(height: 16),
            usersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (items) => ResponsiveDataView<UserAccount>(
                items: items,
                columns: _buildColumns(context, ref, canWrite: canWrite),
                emptyMessage: 'Belum ada data pengguna.',
                footer: Text(
                  'Menampilkan ${items.length} pengguna',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<UserAccount>> _buildColumns(
    BuildContext context,
    WidgetRef ref, {
    required bool canWrite,
  }) =>
      [
        DataColumnDef(
          label: 'Nama',
          flex: 2,
          isTitle: true,
          cell: (_, c) =>
              Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Email',
          flex: 2,
          cell: (_, c) => Text(c.email.isEmpty ? '-' : c.email),
        ),
        DataColumnDef(
          label: 'Role',
          flex: 2,
          cell: (_, c) => Text(_roleLabel(c.role)),
        ),
        DataColumnDef(
          label: 'Status',
          flex: 1,
          cell: (_, c) => Chip(
            label: Text(c.isActive ? 'Aktif' : 'Nonaktif',
                style: const TextStyle(fontSize: 12)),
            color: WidgetStateProperty.resolveWith(
                (states) => c.isActive ? AppColors.primary : AppColors.gray300),
          ),
        ),
        if (canWrite)
          DataColumnDef(
            label: 'Aksi',
            flex: 1,
            isAction: true,
            cell: (ctx, c) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _showUserForm(ctx, ref, user: c),
                  icon: const Icon(Iconsax.edit_2, size: 20),
                  color: AppColors.gray500,
                ),
                IconButton(
                  tooltip: c.isActive ? 'Nonaktifkan' : 'Aktifkan',
                  onPressed: () async {
                    final ctrl = ref.read(userControllerProvider.notifier);
                    final ok = await ctrl.updateUser(c.copyWith(
                      isActive: !c.isActive,
                    ));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(ok
                          ? 'Akun "${c.name}" ${c.isActive ? 'diaktifkan' : 'dinonaktifkan'}.'
                          : 'Gagal mengubah status: ${ctrl.errorMessage}'),
                      backgroundColor: ok ? null : AppColors.danger,
                    ));
                  },
                  icon: Icon(c.isActive ? Icons.check_circle : Icons.cancel,
                      size: 20,
                      color:
                          c.isActive ? AppColors.primary : AppColors.gray500),
                  color: c.isActive ? AppColors.danger : AppColors.primary,
                ),
              ],
            ),
          ),
      ];

  Future<void> _showUserForm(BuildContext context, WidgetRef ref,
      {UserAccount? user}) async {
    final isEdit = user != null;
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final passwordCtrl = TextEditingController();
    UserRole selectedRole = user?.role ?? UserRole.sales;
    bool isActive = user?.isActive ?? true;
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
                    isEdit ? 'Edit Pengguna' : 'Tambah Pengguna',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Lengkap'),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return 'Wajib diisi';
                      if (value.length < 2) return 'Minimal 2 karakter';
                      if (value.length > 80) return 'Maksimal 80 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Email (wajib, unik)'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'Wajib diisi';
                      return _emailRegex.hasMatch(value)
                          ? null
                          : 'Format email tidak valid';
                    },
                  ),
                  if (!isEdit) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Password (minimal 8 karakter)',
                      ),
                      obscureText: true,
                      validator: (v) {
                        final value = v ?? '';
                        if (value.isEmpty) return 'Wajib diisi';
                        if (value.length < 8) return 'Minimal 8 karakter';
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<UserRole>(
                    isExpanded: true,
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: UserRole.values
                        .map((r) => DropdownMenuItem(
                              value: r,
                              child: Text(_roleLabel(r)),
                            ))
                        .toList(),
                    onChanged: (v) => setSheetState(() => selectedRole = v!),
                  ),
                  if (isEdit) ...[
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Akun aktif',
                          style: TextStyle(fontSize: 14)),
                      value: isActive,
                      onChanged: (v) => setSheetState(() => isActive = v),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      if (!isEdit && passwordCtrl.text.isEmpty) {
                        showValidationToast(ctx, 'Password wajib diisi.');
                        return;
                      }
                      final ctrl = ref.read(userControllerProvider.notifier);
                      final ok = isEdit
                          ? await ctrl.updateUser(user.copyWith(
                              name: nameCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              role: selectedRole,
                              isActive: isActive,
                            ))
                          : await ctrl.createUser(
                              name: nameCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              password: passwordCtrl.text,
                              role: selectedRole,
                            );
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(isEdit
                              ? 'Pengguna berhasil diperbarui.'
                              : 'Pengguna berhasil ditambahkan.'),
                        ));
                      } else {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(
                              'Gagal menyimpan pengguna: ${ctrl.errorMessage}'),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
                    child: Text(isEdit ? 'Update' : 'Simpan'),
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
        hintText: 'Cari nama atau email...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final add = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Tambah Pengguna'),
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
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
                if (onAdd != null) ...[
                  const SizedBox(height: 12),
                  actions,
                ],
              ],
            )
          : Row(children: [
              Expanded(child: search),
              if (onAdd != null) ...[
                const SizedBox(width: 12),
                actions,
              ],
            ]),
    );
  }
}
