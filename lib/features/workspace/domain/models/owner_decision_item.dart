import 'package:flutter/foundation.dart';

/// Category of material/finish decision.
enum DecisionType {
  curatedFinishPackage,
  standardMaterialSpec,
}

/// Lifecycle status for an Owner material/finish decision item.
enum DecisionStatus {
  pending,
  approved,
  rejected,
  paymentSent,
  paidAcknowledged;

  bool get isPending => this == DecisionStatus.pending;
  bool get isApproved => this == DecisionStatus.approved;
  bool get isRejected => this == DecisionStatus.rejected;
  bool get isPaymentSent => this == DecisionStatus.paymentSent;
  bool get isPaidAcknowledged => this == DecisionStatus.paidAcknowledged;
  bool get isResolved => isApproved || isRejected || isPaidAcknowledged;

  String get label {
    switch (this) {
      case DecisionStatus.pending:
        return 'Pending Decision';
      case DecisionStatus.approved:
        return 'Approved';
      case DecisionStatus.rejected:
        return 'Rejected';
      case DecisionStatus.paymentSent:
        return 'Payment In Verification';
      case DecisionStatus.paidAcknowledged:
        return 'Reconciled · Verified';
    }
  }
}

/// A contractor-curated finish option within a finish package.
@immutable
class DecisionOption {
  final String id;
  final String name;
  final String brand;
  final String details;
  final int unitPriceCents;
  final int costVarianceCents; // Signed integer minor units vs allowance (+ or -)
  final bool isRecommended;
  final String? imageUrl;
  final String? specificationSheetName;

  const DecisionOption({
    required this.id,
    required this.name,
    required this.brand,
    required this.details,
    required this.unitPriceCents,
    required this.costVarianceCents,
    this.isRecommended = false,
    this.imageUrl,
    this.specificationSheetName,
  });

  DecisionOption copyWith({
    String? id,
    String? name,
    String? brand,
    String? details,
    int? unitPriceCents,
    int? costVarianceCents,
    bool? isRecommended,
    String? imageUrl,
    String? specificationSheetName,
  }) {
    return DecisionOption(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      details: details ?? this.details,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
      costVarianceCents: costVarianceCents ?? this.costVarianceCents,
      isRecommended: isRecommended ?? this.isRecommended,
      imageUrl: imageUrl ?? this.imageUrl,
      specificationSheetName:
          specificationSheetName ?? this.specificationSheetName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DecisionOption &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          brand == other.brand &&
          unitPriceCents == other.unitPriceCents &&
          costVarianceCents == other.costVarianceCents &&
          isRecommended == other.isRecommended;

  @override
  int get hashCode =>
      Object.hash(id, name, brand, unitPriceCents, costVarianceCents, isRecommended);
}

/// Domain model representing an Owner Material & Finish Decision item (OWN-SCR-026 & 027).
@immutable
class OwnerDecisionItem {
  final String id;
  final String projectId;
  final String title;
  final String workItem;
  final String category; // e.g. 'Tiles', 'Sanitaryware', 'Paint', 'Structural'
  final DecisionType decisionType;
  final DecisionStatus status;
  final int version;
  final DateTime dueDate;
  final DateTime createdAt;
  final DateTime? decidedAt;
  final String contractorContext;

  // Curated options fields (2–4 options when decisionType == curatedFinishPackage)
  final List<DecisionOption> options;
  final String? selectedOptionId;
  final String? ownerSelectionNotes;
  final String? rejectionReason;

  // Standard material spec fields (when decisionType == standardMaterialSpec)
  final String? standardSpecDescription;
  final String? productReference;
  final String? technicalComplianceNotes;

  // Material payment fields (linked full payment claim or legacy decision remittance)
  final String? linkedClaimId;
  final String? linkedClaimStatus;
  final int? linkedClaimAmountCents;
  final bool requiresAdvancePayment;
  final int advanceAmountCents;
  final String? advanceReferenceNumber;
  final DateTime? advanceDateSent;
  final String? advanceReceiptName;
  final bool contractorBankVerified;
  final String? contractorReceiptNumber;

  const OwnerDecisionItem({
    required this.id,
    required this.projectId,
    required this.title,
    required this.workItem,
    required this.category,
    required this.decisionType,
    required this.status,
    required this.version,
    required this.dueDate,
    required this.createdAt,
    this.decidedAt,
    required this.contractorContext,
    this.options = const [],
    this.selectedOptionId,
    this.ownerSelectionNotes,
    this.rejectionReason,
    this.standardSpecDescription,
    this.productReference,
    this.technicalComplianceNotes,
    this.linkedClaimId,
    this.linkedClaimStatus,
    this.linkedClaimAmountCents,
    this.requiresAdvancePayment = false,
    this.advanceAmountCents = 0,
    this.advanceReferenceNumber,
    this.advanceDateSent,
    this.advanceReceiptName,
    this.contractorBankVerified = false,
    this.contractorReceiptNumber,
  });

  /// Helper to get the selected option object if present
  DecisionOption? get selectedOption {
    if (selectedOptionId == null) return null;
    try {
      return options.firstWhere((opt) => opt.id == selectedOptionId);
    } catch (_) {
      return null;
    }
  }

  /// Whether the decision is currently overdue
  bool isOverdue(DateTime now) => status.isPending && now.isAfter(dueDate);

  OwnerDecisionItem copyWith({
    String? id,
    String? projectId,
    String? title,
    String? workItem,
    String? category,
    DecisionType? decisionType,
    DecisionStatus? status,
    int? version,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? decidedAt,
    String? contractorContext,
    List<DecisionOption>? options,
    String? selectedOptionId,
    bool clearSelectedOptionId = false,
    String? ownerSelectionNotes,
    String? rejectionReason,
    bool clearRejectionReason = false,
    String? standardSpecDescription,
    String? productReference,
    String? technicalComplianceNotes,
    String? linkedClaimId,
    String? linkedClaimStatus,
    int? linkedClaimAmountCents,
    bool? requiresAdvancePayment,
    int? advanceAmountCents,
    String? advanceReferenceNumber,
    DateTime? advanceDateSent,
    String? advanceReceiptName,
    bool? contractorBankVerified,
    String? contractorReceiptNumber,
  }) {
    return OwnerDecisionItem(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      workItem: workItem ?? this.workItem,
      category: category ?? this.category,
      decisionType: decisionType ?? this.decisionType,
      status: status ?? this.status,
      version: version ?? this.version,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      decidedAt: decidedAt ?? this.decidedAt,
      contractorContext: contractorContext ?? this.contractorContext,
      options: options ?? this.options,
      selectedOptionId:
          clearSelectedOptionId ? null : (selectedOptionId ?? this.selectedOptionId),
      ownerSelectionNotes: ownerSelectionNotes ?? this.ownerSelectionNotes,
      rejectionReason:
          clearRejectionReason ? null : (rejectionReason ?? this.rejectionReason),
      standardSpecDescription:
          standardSpecDescription ?? this.standardSpecDescription,
      productReference: productReference ?? this.productReference,
      technicalComplianceNotes:
          technicalComplianceNotes ?? this.technicalComplianceNotes,
      linkedClaimId: linkedClaimId ?? this.linkedClaimId,
      linkedClaimStatus: linkedClaimStatus ?? this.linkedClaimStatus,
      linkedClaimAmountCents:
          linkedClaimAmountCents ?? this.linkedClaimAmountCents,
      requiresAdvancePayment:
          requiresAdvancePayment ?? this.requiresAdvancePayment,
      advanceAmountCents: advanceAmountCents ?? this.advanceAmountCents,
      advanceReferenceNumber:
          advanceReferenceNumber ?? this.advanceReferenceNumber,
      advanceDateSent: advanceDateSent ?? this.advanceDateSent,
      advanceReceiptName: advanceReceiptName ?? this.advanceReceiptName,
      contractorBankVerified:
          contractorBankVerified ?? this.contractorBankVerified,
      contractorReceiptNumber:
          contractorReceiptNumber ?? this.contractorReceiptNumber,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OwnerDecisionItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          projectId == other.projectId &&
          version == other.version &&
          status == other.status &&
          selectedOptionId == other.selectedOptionId;

  @override
  int get hashCode => Object.hash(id, projectId, version, status, selectedOptionId);
}
