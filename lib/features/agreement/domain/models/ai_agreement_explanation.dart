/// Domain models for AI 06 Agreement Explainer (Plain-Language CIDA Contract Summary).
/// Grounded strictly in the authorized agreement draft and revision.
class AiContractClauseItem {
  final String clauseId;
  final String title;
  final String plainSummary;
  final String ownerProtectionNote;
  final bool requiresAttention;

  const AiContractClauseItem({
    required this.clauseId,
    required this.title,
    required this.plainSummary,
    required this.ownerProtectionNote,
    this.requiresAttention = false,
  });

  Map<String, dynamic> toJson() => {
        'clauseId': clauseId,
        'title': title,
        'plainSummary': plainSummary,
        'ownerProtectionNote': ownerProtectionNote,
        'requiresAttention': requiresAttention,
      };

  factory AiContractClauseItem.fromJson(Map<String, dynamic> json) =>
      AiContractClauseItem(
        clauseId: json['clauseId'] as String,
        title: json['title'] as String,
        plainSummary: json['plainSummary'] as String,
        ownerProtectionNote: json['ownerProtectionNote'] as String,
        requiresAttention: json['requiresAttention'] as bool? ?? false,
      );
}

class AiAgreementSummary {
  final String overview;
  final List<AiContractClauseItem> clauses;
  final List<String> preSignChecklist;
  final String language; // 'en', 'ta', 'si'
  final int agreementRevision;

  const AiAgreementSummary({
    required this.overview,
    required this.clauses,
    required this.preSignChecklist,
    this.language = 'en',
    required this.agreementRevision,
  });

  Map<String, dynamic> toJson() => {
        'overview': overview,
        'clauses': clauses.map((c) => c.toJson()).toList(),
        'preSignChecklist': preSignChecklist,
        'language': language,
        'agreementRevision': agreementRevision,
      };

  factory AiAgreementSummary.fromJson(Map<String, dynamic> json) =>
      AiAgreementSummary(
        overview: json['overview'] as String,
        clauses: (json['clauses'] as List<dynamic>?)
                ?.map((e) =>
                    AiContractClauseItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        preSignChecklist: (json['preSignChecklist'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        language: json['language'] as String? ?? 'en',
        agreementRevision: json['agreementRevision'] as int? ?? 1,
      );
}
