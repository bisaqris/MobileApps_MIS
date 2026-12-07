import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../providers/dashboard_providers.dart';

class FinancialChartCard extends ConsumerWidget {
  const FinancialChartCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Financial Overview',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Contract value, paid, and project cost comparison',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(dashboardSummaryProvider),
                  icon: const Icon(Iconsax.refresh, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _LegendItem(color: AppColors.primary, label: 'Contract'),
                _LegendItem(color: AppColors.success, label: 'Paid'),
                _LegendItem(color: AppColors.orange, label: 'Project Cost'),
              ],
            ),
            const SizedBox(height: 20),
            summaryAsync.when(
              loading: () => const ShimmerBox(height: 240, borderRadius: 12),
              error: (err, _) => SizedBox(
                height: 240,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        err.toString().replaceFirst('Exception: ', ''),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(dashboardSummaryProvider),
                        child: const Text('Muat ulang'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (summary) {
                if (summary.financialSeries.isEmpty) {
                  return const SizedBox(
                    height: 240,
                    child: Center(
                      child: Text('Belum ada data proyek untuk ditampilkan.'),
                    ),
                  );
                }
                return _ResponsiveBarChart(points: summary.financialSeries);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveBarChart extends StatelessWidget {
  const _ResponsiveBarChart({required this.points});

  final List<DashboardChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxVal = points.fold<int>(0, (prev, p) {
      final m = math.max(p.contractValue, math.max(p.paidValue, p.costValue));
      return math.max(prev, m);
    });
    final maxY = maxVal <= 0 ? 100.0 : (maxVal * 1.2);

    return LayoutBuilder(
      builder: (context, constraints) {
        final rodWidth = constraints.maxWidth >= 600 ? 12.0 : 8.0;
        return SizedBox(
          height: 260,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceAround,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppColors.heading,
                  tooltipRoundedRadius: 8,
                  tooltipPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final item = points[group.x.toInt()];
                    final seriesName = switch (rodIndex) {
                      0 => 'Contract',
                      1 => 'Paid',
                      _ => 'Cost',
                    };
                    return BarTooltipItem(
                      '${item.label}\n$seriesName: ${Formatters.rupiah(rod.toY)}',
                      const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppColors.gray200,
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 52,
                    getTitlesWidget: (value, meta) {
                      if (value == 0) {
                        return const Text('0', style: TextStyle(fontSize: 11));
                      }
                      return Text(
                        _compactRupiah(value),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.gray500,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          points[idx].label,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textBody,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (int i = 0; i < points.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: points[i].contractValue.toDouble(),
                        color: AppColors.primary,
                        width: rodWidth,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: points[i].paidValue.toDouble(),
                        color: AppColors.success,
                        width: rodWidth,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: points[i].costValue.toDouble(),
                        color: AppColors.orange,
                        width: rodWidth,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _compactRupiah(double value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(0)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toInt().toString();
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
