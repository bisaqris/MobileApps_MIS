import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../providers/dashboard_providers.dart';

class KpiCardsSection extends ConsumerWidget {
  const KpiCardsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);

    return summaryAsync.when(
      loading: () => _buildGrid(
        context,
        children: List.generate(4, (_) => const _KpiShimmerCard()),
      ),
      error: (err, _) => _KpiErrorBanner(
        message: err.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.invalidate(dashboardSummaryProvider),
      ),
      data: (summary) => _buildGrid(
        context,
        children: [
          _KpiCard(
            title: 'Total Contract Value',
            value: Formatters.rupiah(summary.totalContract),
            icon: Iconsax.document_text,
            accentColor: AppColors.primary,
            bgColor: AppColors.primary50,
          ),
          _KpiCard(
            title: 'Total Paid',
            value: Formatters.rupiah(summary.totalPaid),
            icon: Iconsax.tick_circle,
            accentColor: AppColors.success,
            bgColor: const Color(0xFFECFDF3),
          ),
          _KpiCard(
            title: 'Rest of the Bill',
            value: Formatters.rupiah(summary.restOfBill),
            icon: Iconsax.wallet_money,
            accentColor: AppColors.orange,
            bgColor: AppColors.orangeBg,
          ),
          _KpiCard(
            title: 'Total Project Cost',
            value: Formatters.rupiah(summary.totalProjectCost),
            icon: Iconsax.receipt_item,
            accentColor: AppColors.navy,
            bgColor: AppColors.gray100,
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, {required List<Widget> children}) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 500 ? 2 : 1);
        const gap = 16.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: w, child: child),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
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
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: accentColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiShimmerCard extends StatelessWidget {
  const _KpiShimmerCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 110, height: 14),
                ShimmerBox(width: 36, height: 36, borderRadius: 8),
              ],
            ),
            SizedBox(height: 16),
            ShimmerBox(width: 150, height: 22),
          ],
        ),
      ),
    );
  }
}

class _KpiErrorBanner extends StatelessWidget {
  const _KpiErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Iconsax.warning_2, color: AppColors.danger, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Iconsax.refresh, size: 16),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
