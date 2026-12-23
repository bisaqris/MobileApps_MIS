import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/features/approvals/data/repositories/mock_approval_repository.dart';
import 'package:mis_app/features/approvals/domain/entities/cost_review.dart';
import 'package:mis_app/features/approvals/presentation/providers/approval_providers.dart';
import 'package:mis_app/features/approvals/presentation/widget/cost_review_section.dart';

void main() {
  test('CostReview.fromJson membaca respons backend', () {
    final review = CostReview.fromJson(const {
      'riskLevel': 'HIGH',
      'findings': [
        {'code': 'OVER_CONTRACT', 'severity': 'HIGH', 'message': 'Lewat'},
      ],
      'metrics': {'projectedShare': 1},
      'ai': {
        'mode': 'SINGLE',
        'observations': [
          {
            'text': 'Perlu dicek',
            'facts': [
              {'label': 'Nilai kontrak', 'display': 'Rp1.000'},
            ],
          },
        ],
        'checks': ['Cek vendor'],
      },
    });

    expect(review.riskLevel, RiskLevel.high);
    expect(review.findings.single.message, 'Lewat');
    expect(review.projectedShare, 1.0);
    expect(review.observations.single.facts.single.display, 'Rp1.000');
    expect(review.checks, ['Cek vendor']);
    expect(review.unavailableReason, isNull);
  });

  testWidgets('analisis baru dimuat setelah tombol ditekan', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          approvalRepositoryProvider
              .overrideWithValue(MockApprovalRepository()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: CostReviewSection(costId: 'cost-1')),
        ),
      ),
    );
    expect(find.text('Perlu dicek'), findsNothing);

    await tester.tap(find.text('Analisis pengajuan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Perlu dicek'), findsOneWidget);
  });
}
