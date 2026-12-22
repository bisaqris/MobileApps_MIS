import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../providers/dashboard_providers.dart';

class ProjectCountsCard extends ConsumerWidget {
  const ProjectCountsCard({super.key});

  static const _statusOrder = [
    'DRAFT',
    'ACTIVE',
    'ON_HOLD',
    'COMPLETED',
    'CANCELLED',
  ];

  String _label(String raw) {
    final norm = raw.trim().toUpperCase();
    if (norm.startsWith('DRAFT') || norm.startsWith('NEW')) return 'Baru';
    if (norm.startsWith('ACTIVE') || norm.startsWith('ON_PROGRESS')) {
      return 'Berlangsung';
    }
    if (norm.startsWith('ON_HOLD')) return 'Ditunda';
    if (norm.startsWith('COMPLETED') || norm.startsWith('DONE')) {
      return 'Selesai';
    }
    if (norm.startsWith('CANCELLED')) return 'Dibatalkan';
    return raw;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCounts = ref.watch(projectCountsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ringkasan Proyek',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(projectCountsProvider),
                  icon: const Icon(Iconsax.refresh, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            asyncCounts.when(
              loading: () => const ShimmerBox(height: 64, borderRadius: 12),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (counts) => _CountsBody(
                counts: counts,
                labelBuilder: _label,
                statusOrder: _statusOrder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountsBody extends StatelessWidget {
  const _CountsBody({
    required this.counts,
    required this.labelBuilder,
    required this.statusOrder,
  });

  final ProjectCounts counts;
  final String Function(String) labelBuilder;
  final List<String> statusOrder;

  @override
  Widget build(BuildContext context) {
    final entries = <MapEntry<String, int>>[];
    for (final status in statusOrder) {
      if (counts.byStatus.containsKey(status)) {
        entries.add(MapEntry(status, counts.byStatus[status] ?? 0));
      }
    }
    for (final entry in counts.byStatus.entries) {
      if (!statusOrder.contains(entry.key)) entries.add(entry);
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _CountPill(
          label: 'Total Proyek',
          value: counts.total,
          highlight: true,
        ),
        for (final entry in entries)
          _CountPill(
            label: labelBuilder(entry.key),
            value: entry.value,
          ),
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final int value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primary50 : AppColors.gray50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppColors.primary200 : AppColors.stroke,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: highlight ? AppColors.primary : AppColors.gray500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: highlight ? AppColors.primary : AppColors.heading,
            ),
          ),
        ],
      ),
    );
  }
}
