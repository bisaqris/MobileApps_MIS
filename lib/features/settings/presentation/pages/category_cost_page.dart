import 'package:dio/dio.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';

final costCategoriesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final res = await dio.get<dynamic>(ApiEndpoints.costCategories);
    final data = res.data;
    if (data is List) return data.cast<Map<String, dynamic>>();
    if (data is Map && data['data'] is List) {
      return (data['data'] as List).cast<Map<String, dynamic>>();
    }
    return [];
  } on DioException catch (e) {
    throw Exception(extractApiErrorMessage(
      e,
      fallback: 'Gagal memuat category cost.',
    ));
  }
});

final costCategorySearchProvider = StateProvider<String>((ref) => '');

/// null = semua status, true = aktif, false = nonaktif.
final costCategoryStatusFilterProvider = StateProvider<bool?>((ref) => null);

class CategoryCostPage extends ConsumerWidget {
  const CategoryCostPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCategories = ref.watch(costCategoriesProvider);
    final query = ref.watch(costCategorySearchProvider).trim().toLowerCase();
    final statusFilter = ref.watch(costCategoryStatusFilterProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWriteCategoryCost(role);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(costCategoriesProvider),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(builder: (context, c) {
              final narrow = c.maxWidth < 520;
              final title = Text(
                'Kategori Biaya',
                style: Theme.of(context).textTheme.headlineMedium,
              );
              final addBtn = !canWrite
                  ? null
                  : FilledButton.icon(
                      onPressed: () => _showForm(context, ref),
                      icon: const Icon(Iconsax.add, size: 18),
                      label: const Text('Tambah Kategori'),
                    );
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    if (addBtn != null) ...[
                      const SizedBox(height: 12),
                      SizedBox(width: double.infinity, child: addBtn),
                    ],
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: title),
                  if (addBtn != null) ...[const SizedBox(width: 12), addBtn],
                ],
              );
            }),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) =>
                  ref.read(costCategorySearchProvider.notifier).state = v,
              decoration: const InputDecoration(
                hintText: 'Cari nama kategori...',
                prefixIcon: Icon(Iconsax.search_normal, size: 18),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <String, bool?>{'Semua': null, 'Aktif': true, 'Nonaktif': false}
                  .entries
                  .map((entry) => FilterChip(
                        label: Text(entry.key),
                        selected: statusFilter == entry.value,
                        onSelected: (_) => ref
                            .read(costCategoryStatusFilterProvider.notifier)
                            .state = entry.value,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            asyncCategories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (allItems) {
                final items = allItems.where((item) {
                  final matchQuery = query.isEmpty ||
                      '${item['name'] ?? ''}'.toLowerCase().contains(query);
                  final isActive = item['isActive'] != false;
                  final matchStatus =
                      statusFilter == null || statusFilter == isActive;
                  return matchQuery && matchStatus;
                }).toList();
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('Belum ada kategori biaya.'),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final item in items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            '${item['name'] ?? '-'}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            item['isActive'] == false ? 'Nonaktif' : 'Aktif',
                            style: TextStyle(
                              color: item['isActive'] == false
                                  ? AppColors.danger
                                  : AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          trailing: canWrite
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit',
                                      icon: const Icon(Iconsax.edit_2,
                                          color: AppColors.gray500, size: 20),
                                      onPressed: () =>
                                          _showForm(context, ref, item: item),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus',
                                      icon: const Icon(Iconsax.trash,
                                          color: AppColors.danger, size: 20),
                                      onPressed: () =>
                                          _confirmDelete(context, ref, item),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori Biaya'),
        content:
            Text('Yakin ingin menghapus kategori "${item['name'] ?? '-'}"?'),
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
    final dio = ref.read(dioProvider);
    try {
      await dio.delete(ApiEndpoints.costCategoryById('${item['id']}'));
      ref.invalidate(costCategoriesProvider);
    } on DioException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(extractApiErrorMessage(
              e,
              fallback: 'Gagal menghapus kategori biaya.',
            )),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref,
      {Map<String, dynamic>? item}) async {
    final isEdit = item != null;
    final nameCtrl =
        TextEditingController(text: item?['name']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    var isActive = item?['isActive'] != false;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: 24,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(isEdit ? 'Edit Kategori Biaya' : 'Tambah Kategori Biaya',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Kategori'),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return 'Wajib diisi';
                    if (value.length < 2) return 'Minimal 2 karakter';
                    if (value.length > 120) return 'Maksimal 120 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kategori Aktif'),
                  value: isActive,
                  onChanged: (v) => setModalState(() => isActive = v),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            showValidationToast(ctx, kValidationToastMessage);
                            return;
                          }
                          setModalState(() => saving = true);
                          final dio = ref.read(dioProvider);
                          try {
                            final payload = {
                              'name': nameCtrl.text.trim(),
                              'isActive': isActive,
                            };
                            if (isEdit) {
                              await dio.patch(
                                ApiEndpoints.costCategoryById('${item['id']}'),
                                data: payload,
                              );
                            } else {
                              await dio.post(ApiEndpoints.costCategories,
                                  data: payload);
                            }
                            ref.invalidate(costCategoriesProvider);
                            if (ctx.mounted) Navigator.pop(ctx);
                          } on DioException catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => saving = false);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(extractApiErrorMessage(
                                    e,
                                    fallback: 'Gagal menyimpan kategori biaya.',
                                  )),
                                ),
                              );
                            }
                          } catch (_) {
                            if (ctx.mounted) {
                              setModalState(() => saving = false);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Gagal menyimpan kategori biaya.'),
                                ),
                              );
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
