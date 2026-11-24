/// Domain model representing the Executive Financial Summary for a Project Owner
/// (M6-11 / OWN-SCR-023).
/// Invariants:
/// - Total Authorized Budget = Baseline Contract + Approved Scope Variations.
/// - Paid to Contractor = Sum of Verified/Reconciled payments acknowledged by PM.
/// - Payment Sent (In Transit) does NOT increase verified paid total.
/// - Remaining Balance = Total Authorized Budget - Verified Paid Total.
class OwnerFinanceSummary {
  final String projectId;
  final int baselineContractCents;
  final int approvedVariationsCents;
  final int approvedUnforeseenCents;
  final int verifiedPaidTotalCents;
  final int paymentSentPendingCents;
  final int materialAdvanceTotalCents;
  final int materialAdvanceAllocatedCents;

  const OwnerFinanceSummary({
    required this.projectId,
    required this.baselineContractCents,
    this.approvedVariationsCents = 0,
    this.approvedUnforeseenCents = 0,
    this.verifiedPaidTotalCents = 0,
    this.paymentSentPendingCents = 0,
    this.materialAdvanceTotalCents = 0,
    this.materialAdvanceAllocatedCents = 0,
  });

  /// Total Authorized Budget: Baseline + Approved Variations
  int get totalAuthorizedBudgetCents =>
      baselineContractCents + approvedVariationsCents;

  /// Remaining committed balance to be disbursed
  int get remainingBalanceCents =>
      (totalAuthorizedBudgetCents - verifiedPaidTotalCents)
          .clamp(0, totalAuthorizedBudgetCents);

  /// Disbursement percentage (0.0 to 100.0)
  double get disbursementPercent => totalAuthorizedBudgetCents > 0
      ? (verifiedPaidTotalCents / totalAuthorizedBudgetCents * 100)
          .clamp(0.0, 100.0)
      : 0.0;

  /// Total extra costs tracked (variations + unforeseen contingencies)
  int get totalExtraCostsCents =>
      approvedVariationsCents + approvedUnforeseenCents;

  OwnerFinanceSummary copyWith({
    String? projectId,
    int? baselineContractCents,
    int? approvedVariationsCents,
    int? approvedUnforeseenCents,
    int? verifiedPaidTotalCents,
    int? paymentSentPendingCents,
    int? materialAdvanceTotalCents,
    int? materialAdvanceAllocatedCents,
  }) {
    return OwnerFinanceSummary(
      projectId: projectId ?? this.projectId,
      baselineContractCents:
          baselineContractCents ?? this.baselineContractCents,
      approvedVariationsCents:
          approvedVariationsCents ?? this.approvedVariationsCents,
      approvedUnforeseenCents:
          approvedUnforeseenCents ?? this.approvedUnforeseenCents,
      verifiedPaidTotalCents:
          verifiedPaidTotalCents ?? this.verifiedPaidTotalCents,
      paymentSentPendingCents:
          paymentSentPendingCents ?? this.paymentSentPendingCents,
      materialAdvanceTotalCents:
          materialAdvanceTotalCents ?? this.materialAdvanceTotalCents,
      materialAdvanceAllocatedCents:
          materialAdvanceAllocatedCents ?? this.materialAdvanceAllocatedCents,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'projectId': projectId,
      'baselineContractCents': baselineContractCents,
      'approvedVariationsCents': approvedVariationsCents,
      'approvedUnforeseenCents': approvedUnforeseenCents,
      'verifiedPaidTotalCents': verifiedPaidTotalCents,
      'paymentSentPendingCents': paymentSentPendingCents,
      'materialAdvanceTotalCents': materialAdvanceTotalCents,
      'materialAdvanceAllocatedCents': materialAdvanceAllocatedCents,
    };
  }

  factory OwnerFinanceSummary.fromJson(Map<String, dynamic> json) {
    return OwnerFinanceSummary(
      projectId: json['projectId'] as String,
      baselineContractCents: json['baselineContractCents'] as int,
      approvedVariationsCents: json['approvedVariationsCents'] as int? ?? 0,
      approvedUnforeseenCents: json['approvedUnforeseenCents'] as int? ?? 0,
      verifiedPaidTotalCents: json['verifiedPaidTotalCents'] as int? ?? 0,
      paymentSentPendingCents: json['paymentSentPendingCents'] as int? ?? 0,
      materialAdvanceTotalCents:
          json['materialAdvanceTotalCents'] as int? ?? 0,
      materialAdvanceAllocatedCents:
          json['materialAdvanceAllocatedCents'] as int? ?? 0,
    );
  }
}
