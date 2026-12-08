import '../utils/financial_utils.dart';

/// Variation Status lifecycle enum conforming to BuildZync Workflow A08 and API v2.4.
enum VariationStatus {
  /// Open scope change request proposed by Owner or Contractor; awaiting assessment.
  proposed,

  /// In technical review / contractor estimation.
  underReview,

  /// Formal contractor cost & schedule assessment completed; awaiting Owner decision.
  assessed,

  /// Owner returned the variation with notes requesting revision or clarification.
  clarificationRequested,

  /// Formally approved by Owner and verified; applied to contract baseline.
  approved,

  /// Formally rejected by Owner with mandatory documented justification.
  rejected,

  /// Withdrawn / cancelled by initiator prior to formal decision.
  withdrawn,

  /// Physical site implementation underway.
  implementing,

  /// Physical variation works fully completed and inspected.
  completed;

  /// User-facing display title.
  String get displayTitle {
    switch (this) {
      case VariationStatus.proposed:
        return 'Proposed (Pending Assessment)';
      case VariationStatus.underReview:
        return 'Under Technical Review';
      case VariationStatus.assessed:
        return 'Assessed (Pending Decision)';
      case VariationStatus.clarificationRequested:
        return 'Clarification Requested';
      case VariationStatus.approved:
        return 'Approved Baseline';
      case VariationStatus.rejected:
        return 'Rejected';
      case VariationStatus.withdrawn:
        return 'Withdrawn';
      case VariationStatus.implementing:
        return 'Implementing';
      case VariationStatus.completed:
        return 'Completed';
    }
  }

  /// Filter category grouping for UI tabs.
  bool get isPendingDecision => this == VariationStatus.assessed;
  bool get isInReview =>
      this == VariationStatus.proposed ||
      this == VariationStatus.underReview ||
      this == VariationStatus.clarificationRequested;
  bool get isApproved =>
      this == VariationStatus.approved ||
      this == VariationStatus.implementing ||
      this == VariationStatus.completed;
  bool get isRejectedOrWithdrawn =>
      this == VariationStatus.rejected || this == VariationStatus.withdrawn;
}

/// Initiator of the scope variation proposal.
enum VariationInitiator {
  owner,
  contractor;

  String get displayTitle {
    switch (this) {
      case VariationInitiator.owner:
        return 'Owner Request';
      case VariationInitiator.contractor:
        return 'Contractor Proposal';
    }
  }
}

/// Project Variation Entity (M6-14 / OWN-SCR-028 & OWN-SCR-029).
/// Represents a formal scope change request, assessment, and contract adjustment.
class ProjectVariation {
  final String id;
  final String projectId;
  final String variationNumber; // e.g. "VAR-001"
  final String title;
  final String workItem; // e.g. "Tiling & Flooring"
  final String description;
  final String reason;
  final VariationInitiator initiator;
  final VariationStatus status;

  /// Optimistic concurrency version guard.
  final int version;
  final DateTime createdAt;

  /// Signed integer minor units (LKR cents). Positive for addition, negative for saving.
  final int? assessedCostImpactCents;

  /// Signed calendar days. Positive for time extension, negative for acceleration.
  final int? assessedScheduleDays;

  final String? contractorNotes;
  final String? ownerClarificationNotes;
  final String? rejectionReason;

  /// Invariant flag: True when formal approval has posted adjustments to contract baseline.
  final bool appliedToContract;

  final DateTime? assessedAt;
  final DateTime? decidedAt;

  /// Detailed scope comparison
  final String? originalScope;
  final String? proposedScope;

  /// Supporting documentation/photos
  final String? supportingAttachmentName;
  final String? supportingAttachmentPath;
  final String? relatedMilestoneId;
  final String? relatedMilestoneTitle;

  const ProjectVariation({
    required this.id,
    required this.projectId,
    required this.variationNumber,
    required this.title,
    required this.workItem,
    required this.description,
    required this.reason,
    required this.initiator,
    required this.status,
    required this.version,
    required this.createdAt,
    this.assessedCostImpactCents,
    this.assessedScheduleDays,
    this.contractorNotes,
    this.ownerClarificationNotes,
    this.rejectionReason,
    this.appliedToContract = false,
    this.assessedAt,
    this.decidedAt,
    this.originalScope,
    this.proposedScope,
    this.supportingAttachmentName,
    this.supportingAttachmentPath,
    this.relatedMilestoneId,
    this.relatedMilestoneTitle,
  });

  /// True if eligible for Owner decision (must be in assessed status).
  bool get isEligibleForOwnerDecision => status == VariationStatus.assessed;

  /// True if Owner can withdraw this request (must be owner-initiated and not finalized).
  bool get isOwnerWithdrawable =>
      initiator == VariationInitiator.owner &&
      (status == VariationStatus.proposed ||
          status == VariationStatus.clarificationRequested ||
          status == VariationStatus.underReview);

  /// True if Owner can submit a clarification note.
  bool get isClarifiable =>
      status == VariationStatus.proposed ||
      status == VariationStatus.clarificationRequested ||
      status == VariationStatus.assessed;

  /// Formatted signed cost impact string (e.g. "+ LKR 450,000.00" or "- LKR 200,000.00").
  String get formattedCostImpact {
    if (assessedCostImpactCents == null) return 'Pending Assessment';
    return FinancialUtils.formatSignedLkr(assessedCostImpactCents!);
  }

  /// Formatted schedule impact string (e.g. "+5 calendar days" or "-2 calendar days").
  String get formattedScheduleImpact {
    if (assessedScheduleDays == null) return 'Pending Assessment';
    final days = assessedScheduleDays!;
    if (days == 0) return '0 days (No change)';
    return days > 0 ? '+$days calendar days' : '$days calendar days';
  }

  ProjectVariation copyWith({
    String? id,
    String? projectId,
    String? variationNumber,
    String? title,
    String? workItem,
    String? description,
    String? reason,
    VariationInitiator? initiator,
    VariationStatus? status,
    int? version,
    DateTime? createdAt,
    int? assessedCostImpactCents,
    int? assessedScheduleDays,
    String? contractorNotes,
    String? ownerClarificationNotes,
    String? rejectionReason,
    bool? appliedToContract,
    DateTime? assessedAt,
    DateTime? decidedAt,
    String? originalScope,
    String? proposedScope,
    String? supportingAttachmentName,
    String? supportingAttachmentPath,
    String? relatedMilestoneId,
    String? relatedMilestoneTitle,
  }) {
    return ProjectVariation(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      variationNumber: variationNumber ?? this.variationNumber,
      title: title ?? this.title,
      workItem: workItem ?? this.workItem,
      description: description ?? this.description,
      reason: reason ?? this.reason,
      initiator: initiator ?? this.initiator,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      assessedCostImpactCents:
          assessedCostImpactCents ?? this.assessedCostImpactCents,
      assessedScheduleDays: assessedScheduleDays ?? this.assessedScheduleDays,
      contractorNotes: contractorNotes ?? this.contractorNotes,
      ownerClarificationNotes:
          ownerClarificationNotes ?? this.ownerClarificationNotes,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      appliedToContract: appliedToContract ?? this.appliedToContract,
      assessedAt: assessedAt ?? this.assessedAt,
      decidedAt: decidedAt ?? this.decidedAt,
      originalScope: originalScope ?? this.originalScope,
      proposedScope: proposedScope ?? this.proposedScope,
      supportingAttachmentName:
          supportingAttachmentName ?? this.supportingAttachmentName,
      supportingAttachmentPath:
          supportingAttachmentPath ?? this.supportingAttachmentPath,
      relatedMilestoneId: relatedMilestoneId ?? this.relatedMilestoneId,
      relatedMilestoneTitle:
          relatedMilestoneTitle ?? this.relatedMilestoneTitle,
    );
  }
}

/// Resulting Contract Impact Summary (M6-14 / OWN-SCR-029).
/// Computes immutable agreed contract baseline, already approved variations,
/// current active approved total, proposed variation impact, and projected total.
/// All monetary values strictly stored in 64-bit integer minor units (LKR cents).
class ContractImpactProjection {
  /// Immutable original agreed contract sum (e.g. LKR 34,500,000.00 = 3,450,000,000 cents).
  final int originalContractCents;

  /// Cumulative net sum of previously approved variation adjustments in cents.
  final int alreadyApprovedAdjustmentsCents;

  /// Current formally approved contract sum (original + approved adjustments).
  final int currentApprovedTotalCents;

  /// Proposed cost impact of the subject variation (can be positive, zero, or negative).
  final int proposedCostImpactCents;

  /// Projected contract sum if the variation is approved (currentApprovedTotal + proposedCostImpact).
  final int projectedTotalCents;

  /// Current approved project timeline in days.
  final int currentDurationDays;

  /// Proposed schedule extension or reduction in days.
  final int proposedScheduleDays;

  /// Projected project timeline if approved.
  final int projectedDurationDays;

  const ContractImpactProjection({
    required this.originalContractCents,
    required this.alreadyApprovedAdjustmentsCents,
    required this.currentApprovedTotalCents,
    required this.proposedCostImpactCents,
    required this.projectedTotalCents,
    required this.currentDurationDays,
    required this.proposedScheduleDays,
    required this.projectedDurationDays,
  });

  /// Formatted display values
  String get formattedOriginalContract =>
      FinancialUtils.formatLkr(originalContractCents);
  String get formattedApprovedAdjustments =>
      FinancialUtils.formatSignedLkr(alreadyApprovedAdjustmentsCents);
  String get formattedCurrentApprovedTotal =>
      FinancialUtils.formatLkr(currentApprovedTotalCents);
  String get formattedProposedCostImpact =>
      FinancialUtils.formatSignedLkr(proposedCostImpactCents);
  String get formattedProjectedTotal =>
      FinancialUtils.formatLkr(projectedTotalCents);

  /// Net variance between projected total and original contract baseline.
  int get netVarianceFromBaselineCents =>
      projectedTotalCents - originalContractCents;

  String get formattedNetVarianceFromBaseline =>
      FinancialUtils.formatSignedLkr(netVarianceFromBaselineCents);
}
