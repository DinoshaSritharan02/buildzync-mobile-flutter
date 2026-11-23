/// Domain model for quotation clarification messages between Owner and Contractor.
/// Aligned with Shared API Contract v2.4 (/v1/tender-clarifications/{quotationId}).
class QuotationClarificationMessage {
  final String id;
  final String quotationId;
  final String authorName;
  final String authorRole; // 'OWNER' or 'CONTRACTOR'
  final bool isOwner;
  final String messageText;
  final DateTime sentAt;

  const QuotationClarificationMessage({
    required this.id,
    required this.quotationId,
    required this.authorName,
    this.authorRole = 'OWNER',
    this.isOwner = true,
    required this.messageText,
    required this.sentAt,
  });

  factory QuotationClarificationMessage.fromJson(Map<String, dynamic> json) {
    final role = (json['authorRole'] as String? ?? 'OWNER').toUpperCase();
    return QuotationClarificationMessage(
      id: json['id'] as String? ?? '',
      quotationId: json['quotationId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? 'Project Owner',
      authorRole: role,
      isOwner: json['isOwner'] as bool? ?? (role == 'OWNER'),
      messageText: json['messageText'] as String? ?? json['text'] as String? ?? '',
      sentAt: json['sentAt'] != null
          ? DateTime.tryParse(json['sentAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'quotationId': quotationId,
      'authorName': authorName,
      'authorRole': authorRole,
      'isOwner': isOwner,
      'messageText': messageText,
      'sentAt': sentAt.toIso8601String(),
    };
  }
}
