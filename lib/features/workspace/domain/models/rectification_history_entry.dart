/// Represents the conceptual types of events in a task's rectification lifecycle.
enum RectificationEventType {
  originalPublished,
  issueFlagged,
  correctionSubmitted,
  returnedForCorrection,
  republished,
  reinspected,
  accepted,
  furtherIssueFlagged,
}

/// Represents an immutable, authorized rectification history entry visible to the Owner.
/// Private supervisor drafts, internal contractor labor, and unapproved pricing are strictly excluded.
class RectificationHistoryEntry {
  final String id;
  final String taskId;
  final RectificationEventType eventType;
  final DateTime timestamp;
  final int version;
  final String actorRole; // e.g., 'Project Owner', 'Contractor PM', 'Site Supervisor'
  final String? note; // Owner defect note, authorized PM publication note
  final List<String> photoUrls;
  final String? status; // 'Open', 'Rectified', 'Accepted', 'ReturnedForRework'
  final bool isOwnerAction;
  final String? safeSummary;

  const RectificationHistoryEntry({
    required this.id,
    required this.taskId,
    required this.eventType,
    required this.timestamp,
    required this.version,
    required this.actorRole,
    this.note,
    this.photoUrls = const [],
    this.status,
    this.isOwnerAction = false,
    this.safeSummary,
  });

  String get displayTitle {
    switch (eventType) {
      case RectificationEventType.originalPublished:
        return 'Initial Evidence Published (v$version)';
      case RectificationEventType.issueFlagged:
        return 'Issue Flagged by Owner (v$version)';
      case RectificationEventType.correctionSubmitted:
        return 'Correction Work Submitted';
      case RectificationEventType.returnedForCorrection:
        return 'Correction Returned for Rework';
      case RectificationEventType.republished:
        return 'Updated Evidence Published (v$version)';
      case RectificationEventType.reinspected:
        return 'Owner Reinspection Conducted';
      case RectificationEventType.accepted:
        return 'Work Accepted by Owner (v$version)';
      case RectificationEventType.furtherIssueFlagged:
        return 'Further Issue Flagged (v$version)';
    }
  }

  RectificationHistoryEntry copyWith({
    String? id,
    String? taskId,
    RectificationEventType? eventType,
    DateTime? timestamp,
    int? version,
    String? actorRole,
    String? note,
    List<String>? photoUrls,
    String? status,
    bool? isOwnerAction,
    String? safeSummary,
  }) {
    return RectificationHistoryEntry(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      eventType: eventType ?? this.eventType,
      timestamp: timestamp ?? this.timestamp,
      version: version ?? this.version,
      actorRole: actorRole ?? this.actorRole,
      note: note ?? this.note,
      photoUrls: photoUrls ?? this.photoUrls,
      status: status ?? this.status,
      isOwnerAction: isOwnerAction ?? this.isOwnerAction,
      safeSummary: safeSummary ?? this.safeSummary,
    );
  }
}
