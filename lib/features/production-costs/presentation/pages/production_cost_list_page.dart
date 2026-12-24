import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../projects/domain/entities/project.dart';
import '../../../projects/presentation/providers/project_providers.dart';

/// Halaman biaya produksi (per proyek). Memilih proyek lalu membuka detail.
class ProductionCostListPage extends ConsumerWidget {
  const ProductionCostListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);
    final pad = context.pagePadding;

    return Scaffold(
      appBar: AppBar(title: const Text('Biaya Produksi')),
      body: projectsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              e.toString().replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ),
        data: (projects) => projects.isEmpty
            ? const Center(child: Text('Belum ada proyek.'))
            : ListView.builder(
                padding: EdgeInsets.all(pad),
                itemCount: projects.length,
                itemBuilder: (_, i) {
                  final p = projects[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Iconsax.document_text,
                          color: AppColors.primary),
                      title: Text(p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(p.category.label),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () => context.push('/projects/${p.id}'),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
