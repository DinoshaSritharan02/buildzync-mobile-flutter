/// Domain model for an authorized contractual agreement clause.
/// Part of M3-05 (OWN-SCR-017 / Step 3 Agreement Clauses).
class AgreementClause {
  final String id;
  final String title;
  final String category;
  final String fullText;
  final String plainSummary;
  final String ownerProtectionNote;
  final bool requiresAttention;
  final int orderIndex;

  const AgreementClause({
    required this.id,
    required this.title,
    required this.category,
    required this.fullText,
    required this.plainSummary,
    required this.ownerProtectionNote,
    this.requiresAttention = false,
    required this.orderIndex,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'fullText': fullText,
        'plainSummary': plainSummary,
        'ownerProtectionNote': ownerProtectionNote,
        'requiresAttention': requiresAttention,
        'orderIndex': orderIndex,
      };

  factory AgreementClause.fromJson(Map<String, dynamic> json) => AgreementClause(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String,
        fullText: json['fullText'] as String,
        plainSummary: json['plainSummary'] as String,
        ownerProtectionNote: json['ownerProtectionNote'] as String,
        requiresAttention: json['requiresAttention'] as bool? ?? false,
        orderIndex: json['orderIndex'] as int? ?? 0,
      );
}
