/// Domain model representing a controlled project document in BuildZync (M6-07).
/// Supports PM-published architectural, structural, MEP drawings, lab reports, contracts, etc.
class ProjectDocument {
  final String id;
  final String projectId;
  final String title;
  final String category; // 'Architectural', 'Structural', 'MEP', 'Contracts', 'Lab Reports', etc.
  final String documentCode; // e.g. 'DWG-STR-101'
  final int currentRevisionNumber;
  final String currentVersionLabel; // e.g. 'v1.0', 'v2.0'
  final String status; // 'CurrentPublished', 'Superseded', 'Withdrawn', 'Draft'
  final bool publishedToOwner;
  final bool requiresAcknowledgment;
  final bool isAcknowledged;
  final DateTime? acknowledgedAt;
  final String? acknowledgedBy;
  final int? acknowledgedRevisionNumber;
  final DateTime publishedAt;
  final String uploaderRole;
  final String fileType;
  final String fileSize;
  final bool isDownloadPermitted;
  final String? description;
  final int commentCount;
  final String? previewAssetPath;
  final String previewType; // 'image', 'pdf', 'unsupported'
  final List<int>? fileContentBytes;

  const ProjectDocument({
    required this.id,
    required this.projectId,
    required this.title,
    required this.category,
    required this.documentCode,
    required this.currentRevisionNumber,
    required this.currentVersionLabel,
    this.status = 'CurrentPublished',
    this.publishedToOwner = true,
    this.requiresAcknowledgment = false,
    this.isAcknowledged = false,
    this.acknowledgedAt,
    this.acknowledgedBy,
    this.acknowledgedRevisionNumber,
    required this.publishedAt,
    this.uploaderRole = 'Contractor PM',
    this.fileType = 'PDF',
    this.fileSize = '2.4 MB',
    this.isDownloadPermitted = true,
    this.description,
    this.commentCount = 0,
    this.previewAssetPath,
    this.previewType = 'image',
    this.fileContentBytes,
  });

  ProjectDocument copyWith({
    String? id,
    String? projectId,
    String? title,
    String? category,
    String? documentCode,
    int? currentRevisionNumber,
    String? currentVersionLabel,
    String? status,
    bool? publishedToOwner,
    bool? requiresAcknowledgment,
    bool? isAcknowledged,
    DateTime? acknowledgedAt,
    String? acknowledgedBy,
    int? acknowledgedRevisionNumber,
    DateTime? publishedAt,
    String? uploaderRole,
    String? fileType,
    String? fileSize,
    bool? isDownloadPermitted,
    String? description,
    int? commentCount,
    String? previewAssetPath,
    String? previewType,
    List<int>? fileContentBytes,
  }) {
    return ProjectDocument(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      category: category ?? this.category,
      documentCode: documentCode ?? this.documentCode,
      currentRevisionNumber: currentRevisionNumber ?? this.currentRevisionNumber,
      currentVersionLabel: currentVersionLabel ?? this.currentVersionLabel,
      status: status ?? this.status,
      publishedToOwner: publishedToOwner ?? this.publishedToOwner,
      requiresAcknowledgment: requiresAcknowledgment ?? this.requiresAcknowledgment,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      acknowledgedBy: acknowledgedBy ?? this.acknowledgedBy,
      acknowledgedRevisionNumber: acknowledgedRevisionNumber ?? this.acknowledgedRevisionNumber,
      publishedAt: publishedAt ?? this.publishedAt,
      uploaderRole: uploaderRole ?? this.uploaderRole,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      isDownloadPermitted: isDownloadPermitted ?? this.isDownloadPermitted,
      description: description ?? this.description,
      commentCount: commentCount ?? this.commentCount,
      previewAssetPath: previewAssetPath ?? this.previewAssetPath,
      previewType: previewType ?? this.previewType,
      fileContentBytes: fileContentBytes ?? this.fileContentBytes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectDocument &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          projectId == other.projectId &&
          title == other.title &&
          category == other.category &&
          documentCode == other.documentCode &&
          currentRevisionNumber == other.currentRevisionNumber &&
          currentVersionLabel == other.currentVersionLabel &&
          status == other.status &&
          publishedToOwner == other.publishedToOwner &&
          requiresAcknowledgment == other.requiresAcknowledgment &&
          isAcknowledged == other.isAcknowledged &&
          acknowledgedRevisionNumber == other.acknowledgedRevisionNumber &&
          isDownloadPermitted == other.isDownloadPermitted &&
          previewAssetPath == other.previewAssetPath &&
          previewType == other.previewType;

  @override
  int get hashCode => Object.hash(
        id,
        projectId,
        title,
        category,
        documentCode,
        currentRevisionNumber,
        currentVersionLabel,
        status,
        publishedToOwner,
        requiresAcknowledgment,
        isAcknowledged,
        acknowledgedRevisionNumber,
        isDownloadPermitted,
        previewAssetPath,
        previewType,
      );
}
