/// Domain model representing a specific published revision of a controlled document (M6-07).
/// Used in revision history timeline and exact-revision acknowledgment.
class DocumentRevision {
  final String id;
  final String documentId;
  final int revisionNumber;
  final String versionLabel; // 'v1.0', 'v2.0'
  final DateTime publishedAt;
  final String publishedBy;
  final String revisionNotes;
  final String status; // 'CurrentPublished', 'Superseded', 'Withdrawn', 'Draft'
  final bool publishedToOwner;
  final bool isCurrent;
  final bool requiresAcknowledgment;
  final bool isAcknowledged;
  final DateTime? acknowledgedAt;
  final String? fileUrl;
  final String fileType;
  final String fileSize;
  final int pageCount;
  final String? previewAssetPath;
  final String previewType; // 'image', 'pdf', 'unsupported'
  final List<int>? fileContentBytes;

  const DocumentRevision({
    required this.id,
    required this.documentId,
    required this.revisionNumber,
    required this.versionLabel,
    required this.publishedAt,
    this.publishedBy = 'Contractor PM',
    this.revisionNotes = '',
    required this.status,
    this.publishedToOwner = true,
    this.isCurrent = false,
    this.requiresAcknowledgment = false,
    this.isAcknowledged = false,
    this.acknowledgedAt,
    this.fileUrl,
    this.fileType = 'PDF',
    this.fileSize = '2.4 MB',
    this.pageCount = 4,
    this.previewAssetPath,
    this.previewType = 'image',
    this.fileContentBytes,
  });

  DocumentRevision copyWith({
    String? id,
    String? documentId,
    int? revisionNumber,
    String? versionLabel,
    DateTime? publishedAt,
    String? publishedBy,
    String? revisionNotes,
    String? status,
    bool? publishedToOwner,
    bool? isCurrent,
    bool? requiresAcknowledgment,
    bool? isAcknowledged,
    DateTime? acknowledgedAt,
    String? fileUrl,
    String? fileType,
    String? fileSize,
    int? pageCount,
    String? previewAssetPath,
    String? previewType,
    List<int>? fileContentBytes,
  }) {
    return DocumentRevision(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      versionLabel: versionLabel ?? this.versionLabel,
      publishedAt: publishedAt ?? this.publishedAt,
      publishedBy: publishedBy ?? this.publishedBy,
      revisionNotes: revisionNotes ?? this.revisionNotes,
      status: status ?? this.status,
      publishedToOwner: publishedToOwner ?? this.publishedToOwner,
      isCurrent: isCurrent ?? this.isCurrent,
      requiresAcknowledgment: requiresAcknowledgment ?? this.requiresAcknowledgment,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      fileUrl: fileUrl ?? this.fileUrl,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      previewAssetPath: previewAssetPath ?? this.previewAssetPath,
      previewType: previewType ?? this.previewType,
      fileContentBytes: fileContentBytes ?? this.fileContentBytes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentRevision &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          documentId == other.documentId &&
          revisionNumber == other.revisionNumber &&
          versionLabel == other.versionLabel &&
          status == other.status &&
          publishedToOwner == other.publishedToOwner &&
          isCurrent == other.isCurrent &&
          requiresAcknowledgment == other.requiresAcknowledgment &&
          isAcknowledged == other.isAcknowledged &&
          previewAssetPath == other.previewAssetPath &&
          previewType == other.previewType;

  @override
  int get hashCode => Object.hash(
        id,
        documentId,
        revisionNumber,
        versionLabel,
        status,
        publishedToOwner,
        isCurrent,
        requiresAcknowledgment,
        isAcknowledged,
        previewAssetPath,
        previewType,
      );
}
