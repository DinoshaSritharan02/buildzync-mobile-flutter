import 'package:flutter/foundation.dart';

enum BudgetSanityStatus {
  withinMarket,
  belowMarket,
  aboveMarket,
  insufficientEvidence,
}

/// AI Budget Sanity Advisory Model (AI 03: Budget Sanity Check).
/// Advisory cost benchmark comparing owner target budget with district/sq ft norms.
/// Note: Purely advisory aid; does not block owner submission or contract formation.
@immutable
class AiBudgetSanity {
  final BudgetSanityStatus status;
  final double benchmarkMinPerSqFtLkr;
  final double benchmarkMaxPerSqFtLkr;
  final int calculatedMinBudgetMinorUnits;
  final int calculatedMaxBudgetMinorUnits;
  final double variancePercentage;
  final String advisoryMessage;
  final String confidence; // 'High', 'Moderate', 'Estimated'
  final String provenance;
  final DateTime analyzedAt;

  const AiBudgetSanity({
    required this.status,
    required this.benchmarkMinPerSqFtLkr,
    required this.benchmarkMaxPerSqFtLkr,
    required this.calculatedMinBudgetMinorUnits,
    required this.calculatedMaxBudgetMinorUnits,
    required this.variancePercentage,
    required this.advisoryMessage,
    required this.confidence,
    required this.provenance,
    required this.analyzedAt,
  });

  String get statusDisplayTitle {
    switch (status) {
      case BudgetSanityStatus.withinMarket:
        return 'Within Regional Market Norms';
      case BudgetSanityStatus.belowMarket:
        return 'Below Regional Baseline';
      case BudgetSanityStatus.aboveMarket:
        return 'Above Premium Range';
      case BudgetSanityStatus.insufficientEvidence:
        return 'Insufficient Benchmark Data';
    }
  }

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'benchmarkMinPerSqFtLkr': benchmarkMinPerSqFtLkr,
        'benchmarkMaxPerSqFtLkr': benchmarkMaxPerSqFtLkr,
        'calculatedMinBudgetMinorUnits': calculatedMinBudgetMinorUnits,
        'calculatedMaxBudgetMinorUnits': calculatedMaxBudgetMinorUnits,
        'variancePercentage': variancePercentage,
        'advisoryMessage': advisoryMessage,
        'confidence': confidence,
        'provenance': provenance,
        'analyzedAt': analyzedAt.toIso8601String(),
      };

  factory AiBudgetSanity.fromJson(Map<String, dynamic> json) => AiBudgetSanity(
        status: BudgetSanityStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => BudgetSanityStatus.insufficientEvidence,
        ),
        benchmarkMinPerSqFtLkr:
            (json['benchmarkMinPerSqFtLkr'] as num?)?.toDouble() ?? 0.0,
        benchmarkMaxPerSqFtLkr:
            (json['benchmarkMaxPerSqFtLkr'] as num?)?.toDouble() ?? 0.0,
        calculatedMinBudgetMinorUnits:
            (json['calculatedMinBudgetMinorUnits'] as num?)?.toInt() ?? 0,
        calculatedMaxBudgetMinorUnits:
            (json['calculatedMaxBudgetMinorUnits'] as num?)?.toInt() ?? 0,
        variancePercentage:
            (json['variancePercentage'] as num?)?.toDouble() ?? 0.0,
        advisoryMessage: json['advisoryMessage'] as String? ?? '',
        confidence: json['confidence'] as String? ?? 'Insufficient Reference Data',
        provenance: json['provenance'] as String? ??
            'No Verified Regional Benchmark Available',
        analyzedAt: DateTime.tryParse(json['analyzedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
