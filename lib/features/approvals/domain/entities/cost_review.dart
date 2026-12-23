import 'package:equatable/equatable.dart';

enum RiskLevel { low, medium, high }

RiskLevel _riskFrom(Object? raw) => switch (raw?.toString()) {
      'HIGH' => RiskLevel.high,
      'MEDIUM' => RiskLevel.medium,
      _ => RiskLevel.low,
    };

List<Map<dynamic, dynamic>> _maps(Object? raw) =>
    raw is List ? raw.whereType<Map<dynamic, dynamic>>().toList() : const [];

class CostFinding extends Equatable {
  const CostFinding({required this.severity, required this.message});

  final RiskLevel severity;
  final String message;

  @override
  List<Object?> get props => [severity, message];
}

/// Angka sumber yang dicetak backend, bukan oleh model AI.
class CitedFact extends Equatable {
  const CitedFact({required this.label, required this.display});

  final String label;
  final String display;

  @override
  List<Object?> get props => [label, display];
}

class AiObservation extends Equatable {
  const AiObservation({required this.text, this.facts = const []});

  final String text;
  final List<CitedFact> facts;

  @override
  List<Object?> get props => [text, facts];
}

/// Hasil `GET /production-costs/:id/review`.
class CostReview extends Equatable {
  const CostReview({
    required this.riskLevel,
    required this.findings,
    this.observations = const [],
    this.checks = const [],
    this.unavailableReason,
    this.usedAgent = false,
    this.projectedShare,
  });

  factory CostReview.fromJson(Map<String, dynamic> json) {
    final metrics = json['metrics'];
    final rawAi = json['ai'];
    final ai = rawAi is Map ? rawAi : const <String, dynamic>{};
    final share = metrics is Map ? metrics['projectedShare'] : null;
    final checks = ai['checks'];

    return CostReview(
      riskLevel: _riskFrom(json['riskLevel']),
      findings: [
        for (final f in _maps(json['findings']))
          CostFinding(
            severity: _riskFrom(f['severity']),
            message: f['message']?.toString() ?? '',
          ),
      ],
      observations: [
        for (final o in _maps(ai['observations']))
          AiObservation(
            text: o['text']?.toString() ?? '',
            facts: [
              for (final f in _maps(o['facts']))
                CitedFact(
                  label: f['label']?.toString() ?? '',
                  display: f['display']?.toString() ?? '',
                ),
            ],
          ),
      ],
      checks: checks is List ? checks.map((c) => c.toString()).toList() : const [],
      unavailableReason: ai['reason']?.toString(),
      usedAgent: ai['mode'] == 'AGENT',
      projectedShare: share is num ? share.toDouble() : null,
    );
  }

  final RiskLevel riskLevel;

  /// Temuan aturan deterministik; selalu ditampilkan.
  final List<CostFinding> findings;
  final List<AiObservation> observations;
  final List<String> checks;

  /// `null` bila narasi AI tersedia.
  final String? unavailableReason;
  final bool usedAgent;

  /// Total biaya disetujui + pengajuan ini, dibagi nilai kontrak.
  final double? projectedShare;

  @override
  List<Object?> get props => [
        riskLevel,
        findings,
        observations,
        checks,
        unavailableReason,
        usedAgent,
        projectedShare,
      ];
}
