/// Represents a published evidence revision snapshot for a task.
/// Used for Owner photo comparison between earlier (e.g. flagged) and latest (rectified) revisions.
class PublishedEvidenceRevision {
  final String id;
  final String taskId;
  final int revisionNumber;
  final DateTime publishedAt;
  final String publishedBy;
  final String? description;
  final List<String> photoUrls;
  final String status; // 'Superseded', 'CurrentPublished', 'UnderReinspection', 'Accepted'
  final bool isCurrent;
  final String? defectNoteAtRevision;

  const PublishedEvidenceRevision({
    required this.id,
    required this.taskId,
    required this.revisionNumber,
    required this.publishedAt,
    this.publishedBy = 'Contractor PM',
    this.description,
    this.photoUrls = const [],
    required this.status,
    this.isCurrent = false,
    this.defectNoteAtRevision,
  });

  PublishedEvidenceRevision copyWith({
    String? id,
    String? taskId,
    int? revisionNumber,
    DateTime? publishedAt,
    String? publishedBy,
    String? description,
    List<String>? photoUrls,
    String? status,
    bool? isCurrent,
    String? defectNoteAtRevision,
  }) {
    return PublishedEvidenceRevision(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      publishedAt: publishedAt ?? this.publishedAt,
      publishedBy: publishedBy ?? this.publishedBy,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
      status: status ?? this.status,
      isCurrent: isCurrent ?? this.isCurrent,
      defectNoteAtRevision: defectNoteAtRevision ?? this.defectNoteAtRevision,
    );
  }
}
