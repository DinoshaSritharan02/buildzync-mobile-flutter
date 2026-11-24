/// Domain model representing a technical clarification / sheet comment on a document (M6-07).
class DocumentComment {
  final String id;
  final String documentId;
  final int? revisionNumber;
  final String authorName;
  final String authorRole;
  final String comment;
  final DateTime createdAt;
  final bool isOwner;

  const DocumentComment({
    required this.id,
    required this.documentId,
    this.revisionNumber,
    required this.authorName,
    this.authorRole = 'Project Owner',
    required this.comment,
    required this.createdAt,
    this.isOwner = true,
  });

  DocumentComment copyWith({
    String? id,
    String? documentId,
    int? revisionNumber,
    String? authorName,
    String? authorRole,
    String? comment,
    DateTime? createdAt,
    bool? isOwner,
  }) {
    return DocumentComment(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      isOwner: isOwner ?? this.isOwner,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentComment &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          documentId == other.documentId &&
          revisionNumber == other.revisionNumber &&
          authorName == other.authorName &&
          authorRole == other.authorRole &&
          comment == other.comment &&
          createdAt == other.createdAt &&
          isOwner == other.isOwner;

  @override
  int get hashCode => Object.hash(
        id,
        documentId,
        revisionNumber,
        authorName,
        authorRole,
        comment,
        createdAt,
        isOwner,
      );
}
