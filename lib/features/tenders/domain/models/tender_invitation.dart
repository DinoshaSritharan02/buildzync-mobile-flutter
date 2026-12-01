import 'package:flutter/foundation.dart';

/// Distinct status concept for each recipient contractor's invitation.
/// CRITICAL: 'accepted' is NOT 'quoteSubmitted'.
enum TenderInvitationStatus {
  invited, // Pending Contractor Response
  accepted, // Accepted · Preparing Quotation
  quoteSubmitted, // Quotation Submitted
  declined, // Declined by Contractor
  cancelled, // Cancelled by Owner
}

extension TenderInvitationStatusX on TenderInvitationStatus {
  String get displayLabel {
    switch (this) {
      case TenderInvitationStatus.invited:
        return 'Invited · Pending Response';
      case TenderInvitationStatus.accepted:
        return 'Accepted · Preparing Quotation';
      case TenderInvitationStatus.quoteSubmitted:
        return 'Quotation Submitted';
      case TenderInvitationStatus.declined:
        return 'Declined';
      case TenderInvitationStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get shortLabel {
    switch (this) {
      case TenderInvitationStatus.invited:
        return 'PENDING';
      case TenderInvitationStatus.accepted:
        return 'ACCEPTED';
      case TenderInvitationStatus.quoteSubmitted:
        return 'SUBMITTED';
      case TenderInvitationStatus.declined:
        return 'DECLINED';
      case TenderInvitationStatus.cancelled:
        return 'CANCELLED';
    }
  }
}

/// Represents an individual contractor's private invitation record.
@immutable
class TenderInvitation {
  final String id;
  final String tenderId;
  final String projectId;
  final String contractorId;
  final String contractorName;
  final String contractorLogo;
  final String contractorGrade;
  final TenderInvitationStatus status;
  final DateTime invitedAt;
  final DateTime? respondedAt;
  final DateTime? quoteSubmittedAt;
  final int? quotedAmountMinorUnits; // In LKR cents
  final int attachedQuoteDocsCount;
  final String? declineReason;
  final String? cancelReason;
  final int addendumVersionAcknowledged;
  final String? quotationId; // Reference to quote when submitted (M2-08)

  const TenderInvitation({
    required this.id,
    required this.tenderId,
    required this.projectId,
    required this.contractorId,
    required this.contractorName,
    required this.contractorLogo,
    required this.contractorGrade,
    required this.status,
    required this.invitedAt,
    this.respondedAt,
    this.quoteSubmittedAt,
    this.quotedAmountMinorUnits,
    this.attachedQuoteDocsCount = 0,
    this.declineReason,
    this.cancelReason,
    this.addendumVersionAcknowledged = 1,
    this.quotationId,
  });

  TenderInvitation copyWith({
    String? id,
    String? tenderId,
    String? projectId,
    String? contractorId,
    String? contractorName,
    String? contractorLogo,
    String? contractorGrade,
    TenderInvitationStatus? status,
    DateTime? invitedAt,
    DateTime? respondedAt,
    DateTime? quoteSubmittedAt,
    int? quotedAmountMinorUnits,
    int? attachedQuoteDocsCount,
    String? declineReason,
    String? cancelReason,
    int? addendumVersionAcknowledged,
    String? quotationId,
  }) {
    return TenderInvitation(
      id: id ?? this.id,
      tenderId: tenderId ?? this.tenderId,
      projectId: projectId ?? this.projectId,
      contractorId: contractorId ?? this.contractorId,
      contractorName: contractorName ?? this.contractorName,
      contractorLogo: contractorLogo ?? this.contractorLogo,
      contractorGrade: contractorGrade ?? this.contractorGrade,
      status: status ?? this.status,
      invitedAt: invitedAt ?? this.invitedAt,
      respondedAt: respondedAt ?? this.respondedAt,
      quoteSubmittedAt: quoteSubmittedAt ?? this.quoteSubmittedAt,
      quotedAmountMinorUnits:
          quotedAmountMinorUnits ?? this.quotedAmountMinorUnits,
      attachedQuoteDocsCount:
          attachedQuoteDocsCount ?? this.attachedQuoteDocsCount,
      declineReason: declineReason ?? this.declineReason,
      cancelReason: cancelReason ?? this.cancelReason,
      addendumVersionAcknowledged:
          addendumVersionAcknowledged ?? this.addendumVersionAcknowledged,
      quotationId: quotationId ?? this.quotationId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenderId': tenderId,
        'projectId': projectId,
        'contractorId': contractorId,
        'contractorName': contractorName,
        'contractorLogo': contractorLogo,
        'contractorGrade': contractorGrade,
        'status': status.name,
        'invitedAt': invitedAt.toIso8601String(),
        'respondedAt': respondedAt?.toIso8601String(),
        'quoteSubmittedAt': quoteSubmittedAt?.toIso8601String(),
        'quotedAmountMinorUnits': quotedAmountMinorUnits,
        'attachedQuoteDocsCount': attachedQuoteDocsCount,
        'declineReason': declineReason,
        'cancelReason': cancelReason,
        'addendumVersionAcknowledged': addendumVersionAcknowledged,
        'quotationId': quotationId,
      };

  factory TenderInvitation.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] as String? ?? 'invited').toLowerCase();
    final parsedStatus = TenderInvitationStatus.values.firstWhere(
      (s) =>
          s.name.toLowerCase() == rawStatus ||
          (rawStatus == 'pendingresponse' && s == TenderInvitationStatus.invited),
      orElse: () => TenderInvitationStatus.invited,
    );

    return TenderInvitation(
      id: (json['id'] ?? json['invitationId'] ?? '').toString(),
      tenderId: (json['tenderId'] ?? json['tenderRoundId'] ?? '').toString(),
      projectId: (json['projectId'] ?? '').toString(),
      contractorId:
          (json['contractorId'] ?? json['organisationId'] ?? json['orgId'] ?? '')
              .toString(),
      contractorName:
          (json['contractorName'] ?? json['tradingName'] ?? 'Contractor')
              .toString(),
      contractorLogo:
          (json['contractorLogo'] ?? 'assets/images/phase1/contractor_logo.png')
              .toString(),
      contractorGrade:
          (json['contractorGrade'] ?? json['cidaGrade'] ?? 'CIDA').toString(),
      status: parsedStatus,
      invitedAt: json['invitedAt'] != null
          ? DateTime.tryParse(json['invitedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      respondedAt: json['respondedAt'] != null
          ? DateTime.tryParse(json['respondedAt'].toString())
          : null,
      quoteSubmittedAt: json['quoteSubmittedAt'] != null
          ? DateTime.tryParse(json['quoteSubmittedAt'].toString())
          : null,
      quotedAmountMinorUnits: (json['quotedAmountMinorUnits'] as num?)?.toInt(),
      attachedQuoteDocsCount:
          (json['attachedQuoteDocsCount'] as num?)?.toInt() ?? 0,
      declineReason:
          (json['declineReason'] ?? json['declinedReason'])?.toString(),
      cancelReason: json['cancelReason']?.toString(),
      addendumVersionAcknowledged:
          (json['addendumVersionAcknowledged'] as num?)?.toInt() ?? 1,
      quotationId:
          (json['quotationId'] ?? json['submittedQuotationId'])?.toString(),
    );
  }
}
