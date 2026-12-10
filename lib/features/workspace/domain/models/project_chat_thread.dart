import 'package:flutter/foundation.dart';

/// Thread type enum distinguishing Owner–PM project channel from internal team chat.
enum ProjectThreadType {
  ownerPm,
  internalTeam, // Strictly forbidden to Owner
}

/// Domain model representing a project conversation thread (OWN-SCR-030).
@immutable
class ProjectChatThread {
  final String id;
  final String projectId;
  final ProjectThreadType threadType;
  final String title;
  final String contractorName;
  final String contractorRole; // e.g. 'Lead Project Manager'
  final bool isConfirmedAgreement; // When false, composer is locked
  final DateTime lastMessageAt;
  final int unreadCount;

  const ProjectChatThread({
    required this.id,
    required this.projectId,
    this.threadType = ProjectThreadType.ownerPm,
    required this.title,
    required this.contractorName,
    required this.contractorRole,
    required this.isConfirmedAgreement,
    required this.lastMessageAt,
    this.unreadCount = 0,
  });

  ProjectChatThread copyWith({
    String? id,
    String? projectId,
    ProjectThreadType? threadType,
    String? title,
    String? contractorName,
    String? contractorRole,
    bool? isConfirmedAgreement,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) {
    return ProjectChatThread(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      threadType: threadType ?? this.threadType,
      title: title ?? this.title,
      contractorName: contractorName ?? this.contractorName,
      contractorRole: contractorRole ?? this.contractorRole,
      isConfirmedAgreement: isConfirmedAgreement ?? this.isConfirmedAgreement,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectChatThread &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          projectId == other.projectId &&
          isConfirmedAgreement == other.isConfirmedAgreement &&
          unreadCount == other.unreadCount;

  @override
  int get hashCode => Object.hash(id, projectId, isConfirmedAgreement, unreadCount);
}
