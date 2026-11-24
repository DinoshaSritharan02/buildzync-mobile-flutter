/// Risk severity levels for AI Quotation Analysis
enum AiRiskLevel {
  low,
  medium,
  high;

  String get displayName {
    switch (this) {
      case AiRiskLevel.low:
        return 'Low Risk';
      case AiRiskLevel.medium:
        return 'Moderate Risk';
      case AiRiskLevel.high:
        return 'High Risk';
    }
  }
}

/// Advisory output from AI 05 (BOQ Risk Detector) for a single quotation.
/// Aligned with POST /v1/owner/quotations/{quotationId}/ai/boq-risks.
class AiQuotationAnalysis {
  final String quotationId;
  final AiRiskLevel riskLevel;
  final int completenessScore; // 0 to 100
  final String summaryText;
  final List<String> riskAlerts;
  final List<String> positivePoints;
  final List<String> suggestedQuestions;
  final String? attachmentNotes;

  const AiQuotationAnalysis({
    required this.quotationId,
    required this.riskLevel,
    required this.completenessScore,
    required this.summaryText,
    this.riskAlerts = const [],
    this.positivePoints = const [],
    this.suggestedQuestions = const [],
    this.attachmentNotes,
  });

  factory AiQuotationAnalysis.fromJson(Map<String, dynamic> json) {
    final rawRisk = json['riskLevel'] as String? ?? 'low';
    final risk = rawRisk.toLowerCase() == 'high'
        ? AiRiskLevel.high
        : (rawRisk.toLowerCase() == 'medium' || rawRisk.toLowerCase() == 'moderate'
            ? AiRiskLevel.medium
            : AiRiskLevel.low);

    return AiQuotationAnalysis(
      quotationId: json['quotationId'] as String? ?? '',
      riskLevel: risk,
      completenessScore: (json['completenessScore'] as num?)?.toInt() ?? 80,
      summaryText: json['summaryText'] as String? ?? '',
      riskAlerts: (json['riskAlerts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      positivePoints: (json['positivePoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      suggestedQuestions: (json['suggestedQuestions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      attachmentNotes: json['attachmentNotes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quotationId': quotationId,
      'riskLevel': riskLevel.name,
      'completenessScore': completenessScore,
      'summaryText': summaryText,
      'riskAlerts': riskAlerts,
      'positivePoints': positivePoints,
      'suggestedQuestions': suggestedQuestions,
      'attachmentNotes': attachmentNotes,
    };
  }
}

/// Advisory comparison summary from AI 04 (Quotation Comparator).
/// Aligned with POST /v1/owner/projects/{projectId}/ai/compare-quotations.
class AiQuotationComparisonSummary {
  final String recommendedInspectFirstId;
  final String recommendedInspectFirstName;
  final String summaryText;
  final List<String> comparisonHighlights;
  final String? lowestBidQuoteId;
  final String? highestBidQuoteId;
  final int? medianAmountMinorUnits;

  const AiQuotationComparisonSummary({
    required this.recommendedInspectFirstId,
    required this.recommendedInspectFirstName,
    required this.summaryText,
    required this.comparisonHighlights,
    this.lowestBidQuoteId,
    this.highestBidQuoteId,
    this.medianAmountMinorUnits,
  });

  factory AiQuotationComparisonSummary.empty() {
    return const AiQuotationComparisonSummary(
      recommendedInspectFirstId: '',
      recommendedInspectFirstName: '',
      summaryText: 'No bids received yet for comparison.',
      comparisonHighlights: [],
    );
  }

  factory AiQuotationComparisonSummary.fromJson(Map<String, dynamic> json) {
    return AiQuotationComparisonSummary(
      recommendedInspectFirstId:
          json['recommendedInspectFirstId'] as String? ?? '',
      recommendedInspectFirstName:
          json['recommendedInspectFirstName'] as String? ?? '',
      summaryText: json['summaryText'] as String? ?? '',
      comparisonHighlights: (json['comparisonHighlights'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      lowestBidQuoteId: json['lowestBidQuoteId'] as String?,
      highestBidQuoteId: json['highestBidQuoteId'] as String?,
      medianAmountMinorUnits:
          (json['medianAmountMinorUnits'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recommendedInspectFirstId': recommendedInspectFirstId,
      'recommendedInspectFirstName': recommendedInspectFirstName,
      'summaryText': summaryText,
      'comparisonHighlights': comparisonHighlights,
      'lowestBidQuoteId': lowestBidQuoteId,
      'highestBidQuoteId': highestBidQuoteId,
      'medianAmountMinorUnits': medianAmountMinorUnits,
    };
  }
}
