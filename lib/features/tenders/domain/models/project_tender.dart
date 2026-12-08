import 'package:flutter/foundation.dart';

import 'tender_invitation.dart';

/// Represents a formal scope/commercial addendum issued by the owner.
@immutable
class TenderAddendum {
  final String id;
  final String tenderId;
  final int version; // e.g. 2, 3
  final String notes;
  final DateTime issuedAt;

  const TenderAddendum({
    required this.id,
    required this.tenderId,
    required this.version,
    required this.notes,
    required this.issuedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenderId': tenderId,
    'version': version,
    'notes': notes,
    'issuedAt': issuedAt.toIso8601String(),
  };

  factory TenderAddendum.fromJson(Map<String, dynamic> json) {
    return TenderAddendum(
      id: json['id'] as String,
      tenderId: json['tenderId'] as String,
      version: json['version'] as int,
      notes: json['notes'] as String,
      issuedAt: DateTime.parse(json['issuedAt'] as String),
    );
  }
}

/// Represents an Owner's Private Tender Round or Direct Quotation Request.
@immutable
class ProjectTender {
  final String id;
  final String projectId;
  final String projectTitle;
  final String projectDistrict;
  final bool isDirect;
  final String roundReference; // e.g. 'Round 1 — Private Tender'
  final String status; // 'INVITATIONS_SENT', 'CLOSED', 'CANCELLED'
  final List<TenderInvitation> invitations;
  final List<String> sharedAttachmentIds;
  final List<String> sharedAttachmentNames;
  final int addendumVersion; // Starts at 1
  final List<TenderAddendum> addenda;
  final bool targetBudgetDisclosed;
  final int submissionDeadlineDays;
  final int awardWindowDays;
  final DateTime? submissionDeadlineAt;
  final DateTime? awardClosesAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool hasAgreement;

  const ProjectTender({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.projectDistrict,
    this.isDirect = false,
    required this.roundReference,
    this.status = 'INVITATIONS_SENT',
    this.invitations = const [],
    this.sharedAttachmentIds = const [],
    this.sharedAttachmentNames = const [],
    this.addendumVersion = 1,
    this.addenda = const [],
    this.targetBudgetDisclosed = false,
    this.submissionDeadlineDays = 7,
    this.awardWindowDays = 10,
    this.submissionDeadlineAt,
    this.awardClosesAt,
    required this.createdAt,
    required this.updatedAt,
    this.hasAgreement = false,
  });

  DateTime get effectiveResponseDeadline =>
      submissionDeadlineAt ??
      createdAt.add(Duration(days: submissionDeadlineDays));

  DateTime get effectiveAwardClosesAt =>
      awardClosesAt ?? createdAt.add(Duration(days: awardWindowDays));

  bool get isAwarded => status.toLowerCase() == 'awarded';

  bool get isCancelled =>
      status.toLowerCase() == 'cancelled' || status.toLowerCase() == 'canceled';

  bool get isOpen =>
      status.toLowerCase() == 'open' ||
      status.toLowerCase() == 'invitations_sent';

  bool get isClosed => !isOpen;

  bool isExpiredAt(DateTime nowUtc) {
    final normalizedStatus = status.toLowerCase();
    final hasAwardedInvitation = invitations.any(
      (i) => i.status == TenderInvitationStatus.awarded,
    );
    if (isAwarded || hasAgreement || isCancelled || hasAwardedInvitation) {
      return false;
    }
    if (normalizedStatus == 'expired') {
      return true;
    }
    if (!hasSubmittedQuotes &&
        nowUtc.isAfter(effectiveResponseDeadline.toUtc())) {
      return true;
    }
    if (hasSubmittedQuotes && nowUtc.isAfter(effectiveAwardClosesAt.toUtc())) {
      return true;
    }
    return false;
  }

  bool get isExpired => isExpiredAt(DateTime.now().toUtc());

  bool get hasSubmittedQuotes => invitations.any(_hasSubmittedQuote);

  int get quoteSubmittedCount => invitations.where(_hasSubmittedQuote).length;

  bool _hasSubmittedQuote(TenderInvitation invitation) =>
      invitation.status == TenderInvitationStatus.quoteSubmitted ||
      ((invitation.status == TenderInvitationStatus.awarded ||
              invitation.status == TenderInvitationStatus.notSelected) &&
          (invitation.quotedAmountMinorUnits != null ||
              invitation.quotationId != null));

  int get acceptedCount => invitations
      .where((i) => i.status == TenderInvitationStatus.accepted)
      .length;

  int get pendingCount => invitations
      .where((i) => i.status == TenderInvitationStatus.invited)
      .length;

  ProjectTender copyWith({
    String? id,
    String? projectId,
    String? projectTitle,
    String? projectDistrict,
    bool? isDirect,
    String? roundReference,
    String? status,
    List<TenderInvitation>? invitations,
    List<String>? sharedAttachmentIds,
    List<String>? sharedAttachmentNames,
    int? addendumVersion,
    List<TenderAddendum>? addenda,
    bool? targetBudgetDisclosed,
    int? submissionDeadlineDays,
    int? awardWindowDays,
    DateTime? submissionDeadlineAt,
    DateTime? awardClosesAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? hasAgreement,
  }) {
    return ProjectTender(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      projectTitle: projectTitle ?? this.projectTitle,
      projectDistrict: projectDistrict ?? this.projectDistrict,
      isDirect: isDirect ?? this.isDirect,
      roundReference: roundReference ?? this.roundReference,
      status: status ?? this.status,
      invitations: invitations ?? this.invitations,
      sharedAttachmentIds: sharedAttachmentIds ?? this.sharedAttachmentIds,
      sharedAttachmentNames:
          sharedAttachmentNames ?? this.sharedAttachmentNames,
      addendumVersion: addendumVersion ?? this.addendumVersion,
      addenda: addenda ?? this.addenda,
      targetBudgetDisclosed:
          targetBudgetDisclosed ?? this.targetBudgetDisclosed,
      submissionDeadlineDays:
          submissionDeadlineDays ?? this.submissionDeadlineDays,
      awardWindowDays: awardWindowDays ?? this.awardWindowDays,
      submissionDeadlineAt: submissionDeadlineAt ?? this.submissionDeadlineAt,
      awardClosesAt: awardClosesAt ?? this.awardClosesAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hasAgreement: hasAgreement ?? this.hasAgreement,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectId': projectId,
    'projectTitle': projectTitle,
    'projectDistrict': projectDistrict,
    'isDirect': isDirect,
    'roundReference': roundReference,
    'status': status,
    'invitations': invitations.map((i) => i.toJson()).toList(),
    'sharedAttachmentIds': sharedAttachmentIds,
    'sharedAttachmentNames': sharedAttachmentNames,
    'addendumVersion': addendumVersion,
    'addenda': addenda.map((a) => a.toJson()).toList(),
    'targetBudgetDisclosed': targetBudgetDisclosed,
    'submissionDeadlineDays': submissionDeadlineDays,
    'awardWindowDays': awardWindowDays,
    if (submissionDeadlineAt != null)
      'submissionDeadlineAt': submissionDeadlineAt!.toIso8601String(),
    if (awardClosesAt != null) 'awardClosesAt': awardClosesAt!.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'hasAgreement': hasAgreement,
  };

  factory ProjectTender.fromJson(Map<String, dynamic> json) {
    return ProjectTender(
      id: json['id'] as String,
      projectId: json['projectId'] as String,
      projectTitle: json['projectTitle'] as String? ?? 'Residence Project',
      projectDistrict: json['projectDistrict'] as String? ?? 'Colombo',
      isDirect: json['isDirect'] as bool? ?? false,
      roundReference:
          json['roundReference'] as String? ?? 'Round 1 — Private Tender',
      status: json['status'] as String? ?? 'INVITATIONS_SENT',
      invitations:
          (json['invitations'] as List<dynamic>?)
              ?.map((e) => TenderInvitation.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      sharedAttachmentIds:
          (json['sharedAttachmentIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      sharedAttachmentNames:
          (json['sharedAttachmentNames'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      addendumVersion: json['addendumVersion'] as int? ?? 1,
      addenda:
          (json['addenda'] as List<dynamic>?)
              ?.map((e) => TenderAddendum.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      targetBudgetDisclosed: json['targetBudgetDisclosed'] as bool? ?? false,
      submissionDeadlineDays: json['submissionDeadlineDays'] as int? ?? 7,
      awardWindowDays: json['awardWindowDays'] as int? ?? 10,
      submissionDeadlineAt: json['submissionDeadlineAt'] != null
          ? DateTime.tryParse(json['submissionDeadlineAt'].toString())
          : null,
      awardClosesAt: json['awardClosesAt'] != null
          ? DateTime.tryParse(json['awardClosesAt'].toString())
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      hasAgreement: json['hasAgreement'] as bool? ?? false,
    );
  }
}
