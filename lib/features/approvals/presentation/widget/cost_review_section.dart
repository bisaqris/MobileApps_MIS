import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mis_app/core/theme/app_colors.dart';
import 'package:mis_app/core/widgets/status_badge.dart';
import 'package:mis_app/features/approvals/domain/entities/cost_review.dart';
import 'package:mis_app/features/approvals/presentation/providers/approval_providers.dart';

/// Analisis pendukung keputusan. Dimuat hanya saat diminta (menghemat biaya AI).
class CostReviewSection extends ConsumerStatefulWidget {
  const CostReviewSection({super.key, required this.costId});

  final String costId;

  @override
  ConsumerState<CostReviewSection> createState() => _CostReviewSectionState();
}

class _CostReviewSectionState extends ConsumerState<CostReviewSection> {
  bool _requested = false;

  @override
  Widget build(BuildContext context) {
    if (!_requested) {
      return OutlinedButton.icon(
        onPressed: () => setState(() => _requested = true),
        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
        label: const Text('Analisis pengajuan'),
      );
    }

    final provider = costReviewProvider(widget.costId);
    return ref.watch(provider).when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Column(
            children: [
              Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
          data: (review) => _ReviewCard(review: review),
        );
  }
}

String _unavailableText(String? reason) => switch (reason) {
      'NOT_CONFIGURED' => 'Saran AI belum dikonfigurasi.',
      'RATE_LIMITED' => 'Kuota AI habis untuk sementara. Coba lagi nanti.',
      'TIMEOUT' => 'AI terlalu lama merespons.',
      'VERIFICATION_FAILED' => 'Saran AI ditolak karena tidak lolos verifikasi.',
      _ => 'Saran AI tidak tersedia.',
    };

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final CostReview review;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (review.riskLevel) {
      RiskLevel.low => ('Risiko rendah', BadgeTone.success),
      RiskLevel.medium => ('Perlu dicek', BadgeTone.warning),
      RiskLevel.high => ('Risiko tinggi', BadgeTone.danger),
    };
    final share = review.projectedShare;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(label: label, tone: tone),
          if (share != null) ...[
            const SizedBox(height: 8),
            Text(
              'Total biaya bila disetujui: '
              '${(share * 100).toStringAsFixed(1)}% dari nilai kontrak',
              style: const TextStyle(fontSize: 13),
            ),
          ],
          const SizedBox(height: 8),
          if (review.findings.isEmpty)
            const Text(
              'Tidak ada temuan dari pemeriksaan otomatis.',
              style: TextStyle(fontSize: 13),
            )
          else
            for (final finding in review.findings)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${finding.message}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          const Divider(),
          if (review.observations.isEmpty)
            Text(
              _unavailableText(review.unavailableReason),
              style: const TextStyle(fontSize: 13),
            )
          else ...[
            Text(
              review.usedAgent ? 'Saran AI (dengan penelusuran data)' : 'Saran AI',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            for (final observation in review.observations)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(observation.text, style: const TextStyle(fontSize: 13)),
                    for (final fact in observation.facts)
                      Text(
                        '${fact.label}: ${fact.display}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.gray500),
                      ),
                  ],
                ),
              ),
            if (review.checks.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Hal untuk diperiksa',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              for (final check in review.checks)
                Text('• $check', style: const TextStyle(fontSize: 13)),
            ],
          ],
          const SizedBox(height: 6),
          const Text(
            'Hanya alat bantu. AI tidak memeriksa lampiran atau bukti transaksi; keputusan tetap pada Direktur.',
            style: TextStyle(fontSize: 11, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}
