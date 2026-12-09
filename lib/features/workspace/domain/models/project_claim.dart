/// Claim status enumeration representing the full lifecycle across
/// Contractor submission, Owner review/decision, payment sent, and PM bank verification.
enum ClaimStatus {
  submitted,
  clarificationRequested,
  approved,
  rejected,
  paidSent,
  paidAcknowledged,
  disputed;

  String get displayName {
    switch (this) {
      case ClaimStatus.submitted:
        return 'Submitted';
      case ClaimStatus.clarificationRequested:
        return 'Clarification Requested';
      case ClaimStatus.approved:
        return 'Approved';
      case ClaimStatus.rejected:
        return 'Rejected';
      case ClaimStatus.paidSent:
        return 'Payment Sent';
      case ClaimStatus.paidAcknowledged:
        return 'Reconciled';
      case ClaimStatus.disputed:
        return 'Disputed';
    }
  }

  bool get isPending =>
      this == ClaimStatus.submitted || this == ClaimStatus.clarificationRequested;

  bool get isInTransit => this == ClaimStatus.paidSent;

  bool get isCleared => this == ClaimStatus.paidAcknowledged;

  bool get isApproved => this == ClaimStatus.approved;

  bool get isRejected => this == ClaimStatus.rejected;
}

/// Domain model representing a Milestone Claim in BuildZync (M6-11 / OWN-SCR-023 / OWN-SCR-024).
/// Conforms to the 3-Category Cost Classification Architecture:
/// 1. Planned Base Scope Cost
/// 2. Approved Scope Variations
/// 3. Unforeseen / Site Contingency Extra Costs
class ProjectClaim {
  final String id;
  final String projectId;
  final String claimNumber; // e.g. "CLM-001"
  final String milestoneId;
  final String milestoneTitle;
  final int claimAmountCents; // Integer minor units (LKR cents)
  final ClaimStatus status;
  final int version; // For optimistic locking / 409 conflict detection
  final DateTime submittedAt;
  final DateTime? decidedAt;
  final String supportingEvidenceTitle;
  final String? supportingEvidenceDocId;
  final String? rejectionReason;
  final String? clarificationText;
  final int? plannedBaseCostCents;
  final int? variationExtraCostCents;
  final int? unforeseenExtraCostCents;
  final String? extraCostReason;
  final bool isOwnerEligibleToDecide;
  final String contractorName;
  final String claimType;

  const ProjectClaim({
    required this.id,
    required this.projectId,
    required this.claimNumber,
    required this.milestoneId,
    required this.milestoneTitle,
    required this.claimAmountCents,
    required this.status,
    this.version = 1,
    required this.submittedAt,
    this.decidedAt,
    required this.supportingEvidenceTitle,
    this.supportingEvidenceDocId,
    this.rejectionReason,
    this.clarificationText,
    this.plannedBaseCostCents,
    this.variationExtraCostCents,
    this.unforeseenExtraCostCents,
    this.extraCostReason,
    this.isOwnerEligibleToDecide = true,
    this.contractorName = 'Contractor',
    this.claimType = 'MilestoneProgress',
  });

  int get plannedAmountCents => plannedBaseCostCents ?? claimAmountCents;
  int get variationAmountCents => variationExtraCostCents ?? 0;
  int get unforeseenAmountCents => unforeseenExtraCostCents ?? 0;
  int get extraAmountCents => variationAmountCents + unforeseenAmountCents;

  ProjectClaim copyWith({
    String? id,
    String? projectId,
    String? claimNumber,
    String? milestoneId,
    String? milestoneTitle,
    int? claimAmountCents,
    ClaimStatus? status,
    int? version,
    DateTime? submittedAt,
    DateTime? decidedAt,
    String? supportingEvidenceTitle,
    String? supportingEvidenceDocId,
    String? rejectionReason,
    String? clarificationText,
    int? plannedBaseCostCents,
    int? variationExtraCostCents,
    int? unforeseenExtraCostCents,
    String? extraCostReason,
    bool? isOwnerEligibleToDecide,
    String? contractorName,
  }) {
    return ProjectClaim(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      claimNumber: claimNumber ?? this.claimNumber,
      milestoneId: milestoneId ?? this.milestoneId,
      milestoneTitle: milestoneTitle ?? this.milestoneTitle,
      claimAmountCents: claimAmountCents ?? this.claimAmountCents,
      status: status ?? this.status,
      version: version ?? this.version,
      submittedAt: submittedAt ?? this.submittedAt,
      decidedAt: decidedAt ?? this.decidedAt,
      supportingEvidenceTitle:
          supportingEvidenceTitle ?? this.supportingEvidenceTitle,
      supportingEvidenceDocId:
          supportingEvidenceDocId ?? this.supportingEvidenceDocId,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      clarificationText: clarificationText ?? this.clarificationText,
      plannedBaseCostCents: plannedBaseCostCents ?? this.plannedBaseCostCents,
      variationExtraCostCents:
          variationExtraCostCents ?? this.variationExtraCostCents,
      unforeseenExtraCostCents:
          unforeseenExtraCostCents ?? this.unforeseenExtraCostCents,
      extraCostReason: extraCostReason ?? this.extraCostReason,
      isOwnerEligibleToDecide:
          isOwnerEligibleToDecide ?? this.isOwnerEligibleToDecide,
      contractorName: contractorName ?? this.contractorName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'claimNumber': claimNumber,
      'milestoneId': milestoneId,
      'milestoneTitle': milestoneTitle,
      'claimAmountCents': claimAmountCents,
      'status': status.name,
      'version': version,
      'submittedAt': submittedAt.toIso8601String(),
      'decidedAt': decidedAt?.toIso8601String(),
      'supportingEvidenceTitle': supportingEvidenceTitle,
      'supportingEvidenceDocId': supportingEvidenceDocId,
      'rejectionReason': rejectionReason,
      'clarificationText': clarificationText,
      'plannedBaseCostCents': plannedBaseCostCents,
      'variationExtraCostCents': variationExtraCostCents,
      'unforeseenExtraCostCents': unforeseenExtraCostCents,
      'extraCostReason': extraCostReason,
      'isOwnerEligibleToDecide': isOwnerEligibleToDecide,
      'contractorName': contractorName,
      'claimType': claimType,
    };
  }

  factory ProjectClaim.fromJson(Map<String, dynamic> json) {
    ClaimStatus parseStatus(String? name) {
      return ClaimStatus.values.firstWhere(
        (e) => e.name.toLowerCase() == name?.toLowerCase(),
        orElse: () => ClaimStatus.submitted,
      );
    }

    return ProjectClaim(
      id: json['id'] as String,
      projectId: json['projectId'] as String,
      claimNumber: json['claimNumber'] as String? ?? 'CLM-000',
      milestoneId: json['milestoneId'] as String,
      milestoneTitle: json['milestoneTitle'] as String,
      claimAmountCents: json['claimAmountCents'] as int,
      status: parseStatus(json['status'] as String?),
      version: json['version'] as int? ?? 1,
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      decidedAt: json['decidedAt'] != null
          ? DateTime.parse(json['decidedAt'] as String)
          : null,
      supportingEvidenceTitle:
          json['supportingEvidenceTitle'] as String? ?? 'Claim Supporting Evidence',
      supportingEvidenceDocId: json['supportingEvidenceDocId'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      clarificationText: json['clarificationText'] as String?,
      plannedBaseCostCents: json['plannedBaseCostCents'] as int?,
      variationExtraCostCents: json['variationExtraCostCents'] as int?,
      unforeseenExtraCostCents: json['unforeseenExtraCostCents'] as int?,
      extraCostReason: json['extraCostReason'] as String?,
      isOwnerEligibleToDecide:
          json['isOwnerEligibleToDecide'] as bool? ?? true,
      contractorName:
          json['contractorName'] as String? ?? 'Contractor',
      claimType: json['claimType'] as String? ?? 'MilestoneProgress',
    );
  }
}
