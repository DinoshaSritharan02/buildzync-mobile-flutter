import 'package:flutter/foundation.dart';

/// Notification category matching the prototype.
enum NotificationCategory {
  finance,
  approvals,
  tender,
  general,
  chat;

  String get displayName {
    switch (this) {
      case NotificationCategory.finance:
        return 'Finance';
      case NotificationCategory.approvals:
        return 'Approvals';
      case NotificationCategory.tender:
        return 'Tender';
      case NotificationCategory.general:
        return 'General';
      case NotificationCategory.chat:
        return 'Messages';
    }
  }
}

/// Target type for secure notification deep links.
enum NotificationTargetType {
  decision,
  message,
  variation,
  claim,
  document,
  taskEvidence,
  externalInvalid,
}

/// Domain model representing an inbox notification item (OWN-SCR-032).
@immutable
class AppNotificationItem {
  final String id;
  final String recipientId;
  final String projectId;
  final String title;
  final String message;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;

  /// Deep link target details
  final String targetRoute;
  final NotificationTargetType targetType;
  final String? targetId;

  const AppNotificationItem({
    required this.id,
    required this.recipientId,
    required this.projectId,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
    this.isRead = false,
    this.readAt,
    required this.targetRoute,
    required this.targetType,
    this.targetId,
  });

  AppNotificationItem copyWith({
    String? id,
    String? recipientId,
    String? projectId,
    String? title,
    String? message,
    NotificationCategory? category,
    DateTime? createdAt,
    bool? isRead,
    DateTime? readAt,
    String? targetRoute,
    NotificationTargetType? targetType,
    String? targetId,
  }) {
    return AppNotificationItem(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      targetRoute: targetRoute ?? this.targetRoute,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotificationItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          recipientId == other.recipientId &&
          isRead == other.isRead;

  @override
  int get hashCode => Object.hash(id, recipientId, isRead);
}

/// Result of evaluating a notification deep link authorization check.
enum DeepLinkAccessStatus {
  authorized,
  deniedWrongProject,
  deniedUnauthorized,
  invalidDestination,
}

@immutable
class DeepLinkResolutionResult {
  final DeepLinkAccessStatus status;
  final String targetRoute;
  final String? denialReason;

  const DeepLinkResolutionResult({
    required this.status,
    required this.targetRoute,
    this.denialReason,
  });

  bool get isAuthorized => status == DeepLinkAccessStatus.authorized;
  bool get isDeniedWrongProject => status == DeepLinkAccessStatus.deniedWrongProject;
}
