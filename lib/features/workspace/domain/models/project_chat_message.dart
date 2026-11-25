import 'package:flutter/foundation.dart';

/// Sender role within the project conversation.
enum ChatSenderRole {
  owner,
  contractorPm,
  system,
}

/// Message delivery state for offline/network retry UX.
enum MessageDeliveryState {
  sending,
  sent,
  failed,
  received,
  read;

  bool get isSending => this == MessageDeliveryState.sending;
  bool get isSent => this == MessageDeliveryState.sent;
  bool get isFailed => this == MessageDeliveryState.failed;
}

/// Attachment model attached to a chat message.
@immutable
class MessageAttachment {
  final String id;
  final String name;
  final String fileType; // 'image/jpeg', 'application/pdf', etc.
  final int fileSizeBytes;
  final String url;
  final bool isAuthorized;

  const MessageAttachment({
    required this.id,
    required this.name,
    required this.fileType,
    required this.fileSizeBytes,
    required this.url,
    this.isAuthorized = true,
  });

  bool get isImage =>
      fileType.startsWith('image/') ||
      name.toLowerCase().endsWith('.jpg') ||
      name.toLowerCase().endsWith('.jpeg') ||
      name.toLowerCase().endsWith('.png');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageAttachment &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Domain model representing a chat message in the Owner–Contractor thread (OWN-SCR-030).
@immutable
class ProjectChatMessage {
  final String id;
  final String threadId;
  final String projectId;
  final String senderId;
  final String senderName;
  final ChatSenderRole senderRole;
  final String text;
  final DateTime createdAt;
  final MessageDeliveryState deliveryState;
  final String? idempotencyKey;

  /// Phase-2 Trilingual AI translations:
  /// e.g. {'en': 'Formalized English text', 'ta': 'தமிழ் உரை', 'si': 'සිංහල පාඨය'}
  final Map<String, String> translations;

  /// Attached images or technical documents
  final List<MessageAttachment> attachments;

  const ProjectChatMessage({
    required this.id,
    required this.threadId,
    required this.projectId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.createdAt,
    this.deliveryState = MessageDeliveryState.sent,
    this.idempotencyKey,
    this.translations = const {},
    this.attachments = const [],
  });

  bool get isFromOwner => senderRole == ChatSenderRole.owner;
  bool get isFromContractor => senderRole == ChatSenderRole.contractorPm;

  ProjectChatMessage copyWith({
    String? id,
    String? threadId,
    String? projectId,
    String? senderId,
    String? senderName,
    ChatSenderRole? senderRole,
    String? text,
    DateTime? createdAt,
    MessageDeliveryState? deliveryState,
    String? idempotencyKey,
    Map<String, String>? translations,
    List<MessageAttachment>? attachments,
  }) {
    return ProjectChatMessage(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      projectId: projectId ?? this.projectId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      deliveryState: deliveryState ?? this.deliveryState,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      translations: translations ?? this.translations,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectChatMessage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          threadId == other.threadId &&
          deliveryState == other.deliveryState;

  @override
  int get hashCode => Object.hash(id, threadId, deliveryState);
}
