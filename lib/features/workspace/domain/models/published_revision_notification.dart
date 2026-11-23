/// Represents a published revision notification delivered to the Project Owner
/// when Contractor PM publishes new evidence revisions.
class PublishedRevisionNotification {
  final String id;
  final String projectId;
  final String milestoneId;
  final String taskId;
  final int revisionNumber;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;
  final String? milestoneTitle;
  final String? taskTitle;

  const PublishedRevisionNotification({
    required this.id,
    required this.projectId,
    required this.milestoneId,
    required this.taskId,
    required this.revisionNumber,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.readAt,
    this.milestoneTitle,
    this.taskTitle,
  });

  PublishedRevisionNotification copyWith({
    String? id,
    String? projectId,
    String? milestoneId,
    String? taskId,
    int? revisionNumber,
    String? title,
    String? message,
    DateTime? createdAt,
    bool? isRead,
    DateTime? readAt,
    String? milestoneTitle,
    String? taskTitle,
  }) {
    return PublishedRevisionNotification(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      milestoneId: milestoneId ?? this.milestoneId,
      taskId: taskId ?? this.taskId,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      title: title ?? this.title,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      milestoneTitle: milestoneTitle ?? this.milestoneTitle,
      taskTitle: taskTitle ?? this.taskTitle,
    );
  }
}
