import 'boq_line_item.dart';
import 'quotation_attachment.dart';
import 'quotation_clarification.dart';

enum QuotationStatus {
  draft,
  submitted,
  underReview,
  awarded,
  rejected;

  String get displayName {
    switch (this) {
      case QuotationStatus.draft:
        return 'Draft';
      case QuotationStatus.submitted:
        return 'Submitted';
      case QuotationStatus.underReview:
        return 'Under Review';
      case QuotationStatus.awarded:
        return 'Awarded';
      case QuotationStatus.rejected:
        return 'Rejected';
    }
  }
}

/// Domain model representing an Owner-visible Contractor Quotation.
/// Aligned with Shared API Contract v2.4 (GET /v1/owner/quotations/{quotationId}).
class OwnerQuotation {
  final String id;
  final String projectId;
  final String tenderId;
  final String contractorId;
  final String contractorName;
  final String? contractorLogo;
  final String contractorGrade;
  final int version;
  final int totalAmountMinorUnits;
  final int durationMonths;
  final DateTime proposedStartDate;
  final DateTime proposedEndDate;
  final DateTime validityDate;
  final QuotationStatus status;
  final List<BoqLineItem> lineItems;
  final List<QuotationAttachment> attachments;
  final List<String> inclusions;
  final List<String> exclusions;
  final List<QuotationClarificationMessage> clarificationMessages;
  final DateTime submittedAt;
  final bool hasAgreement;

  const OwnerQuotation({
    required this.id,
    required this.projectId,
    required this.tenderId,
    required this.contractorId,
    required this.contractorName,
    this.contractorLogo,
    this.contractorGrade = 'CIDA C1',
    this.version = 1,
    required this.totalAmountMinorUnits,
    required this.durationMonths,
    required this.proposedStartDate,
    required this.proposedEndDate,
    required this.validityDate,
    this.status = QuotationStatus.submitted,
    this.lineItems = const [],
    this.attachments = const [],
    this.inclusions = const [],
    this.exclusions = const [],
    this.clarificationMessages = const [],
    required this.submittedAt,
    this.hasAgreement = false,
  });

  /// Total amount in standard LKR (converted from minor units)
  double get totalAmountLkr => totalAmountMinorUnits / 100.0;

  /// True if any line item has amountMinorUnits == null (unpriced)
  bool get hasUnpricedItems => lineItems.any((li) => li.isUnpriced);

  /// Count of unpriced line items in this quotation
  int get unpricedLineItemsCount =>
      lineItems.where((li) => li.isUnpriced).length;

  /// Titles of all unpriced items (useful for warning summaries)
  List<String> get unpricedItemTitles =>
      lineItems.where((li) => li.isUnpriced).map((li) => li.title).toList();

  bool get isAwarded => status == QuotationStatus.awarded;
  bool get isRejected => status == QuotationStatus.rejected;

  OwnerQuotation copyWith({
    String? id,
    String? projectId,
    String? tenderId,
    String? contractorId,
    String? contractorName,
    String? contractorLogo,
    String? contractorGrade,
    int? version,
    int? totalAmountMinorUnits,
    int? durationMonths,
    DateTime? proposedStartDate,
    DateTime? proposedEndDate,
    DateTime? validityDate,
    QuotationStatus? status,
    List<BoqLineItem>? lineItems,
    List<QuotationAttachment>? attachments,
    List<String>? inclusions,
    List<String>? exclusions,
    List<QuotationClarificationMessage>? clarificationMessages,
    DateTime? submittedAt,
    bool? hasAgreement,
  }) {
    return OwnerQuotation(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      tenderId: tenderId ?? this.tenderId,
      contractorId: contractorId ?? this.contractorId,
      contractorName: contractorName ?? this.contractorName,
      contractorLogo: contractorLogo ?? this.contractorLogo,
      contractorGrade: contractorGrade ?? this.contractorGrade,
      version: version ?? this.version,
      totalAmountMinorUnits:
          totalAmountMinorUnits ?? this.totalAmountMinorUnits,
      durationMonths: durationMonths ?? this.durationMonths,
      proposedStartDate: proposedStartDate ?? this.proposedStartDate,
      proposedEndDate: proposedEndDate ?? this.proposedEndDate,
      validityDate: validityDate ?? this.validityDate,
      status: status ?? this.status,
      lineItems: lineItems ?? this.lineItems,
      attachments: attachments ?? this.attachments,
      inclusions: inclusions ?? this.inclusions,
      exclusions: exclusions ?? this.exclusions,
      clarificationMessages:
          clarificationMessages ?? this.clarificationMessages,
      submittedAt: submittedAt ?? this.submittedAt,
      hasAgreement: hasAgreement ?? this.hasAgreement,
    );
  }

  factory OwnerQuotation.fromJson(Map<String, dynamic> json) {
    QuotationStatus parsedStatus;
    final rawStatus = (json['status'] as String? ?? 'SUBMITTED').toUpperCase();
    if (rawStatus.contains('AWARD')) {
      parsedStatus = QuotationStatus.awarded;
    } else if (rawStatus.contains('REJECT')) {
      parsedStatus = QuotationStatus.rejected;
    } else if (rawStatus.contains('REVIEW')) {
      parsedStatus = QuotationStatus.underReview;
    } else if (rawStatus.contains('DRAFT')) {
      parsedStatus = QuotationStatus.draft;
    } else {
      parsedStatus = QuotationStatus.submitted;
    }

    final rawLines = json['lineItems'] as List<dynamic>? ??
        json['boqLines'] as List<dynamic>? ??
        json['lines'] as List<dynamic>? ??
        [];
    final rawAttachments = json['attachments'] as List<dynamic>? ?? [];
    final rawClarifications =
        json['clarificationMessages'] as List<dynamic>? ?? [];

    int parseMinor(dynamic value) {
      if (value is num) return value.round();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    final submittedAt = json['submittedAt'] != null
        ? DateTime.tryParse(json['submittedAt'] as String) ?? DateTime.now()
        : DateTime.now();
    final validityDays = (json['validityDays'] as num?)?.toInt() ?? 30;

    return OwnerQuotation(
      id: json['id'] as String? ?? json['quotationId'] as String? ?? '',
      projectId: json['projectId'] as String? ?? '',
      tenderId: json['tenderId'] as String? ?? json['tenderRoundId'] as String? ?? '',
      contractorId: json['contractorId'] as String? ??
          json['orgId'] as String? ??
          json['organisationId'] as String? ??
          '',
      contractorName: json['contractorName'] as String? ??
          json['tradingName'] as String? ??
          'Contractor',
      contractorLogo: json['contractorLogo'] as String?,
      contractorGrade: json['contractorGrade'] as String? ??
          json['cidaGrade'] as String? ??
          'CIDA C1',
      version: (json['version'] as num?)?.toInt() ??
          (json['versionNo'] as num?)?.toInt() ??
          1,
      totalAmountMinorUnits: parseMinor(
        json['totalAmountMinorUnits'] ?? json['totalBidMinorUnits'],
      ),
      durationMonths: (json['durationMonths'] as num?)?.toInt() ??
          (json['proposedDurationMonths'] as num?)?.toInt() ??
          12,
      proposedStartDate: json['proposedStartDate'] != null
          ? DateTime.tryParse(json['proposedStartDate'] as String) ??
              DateTime.now()
          : DateTime.now(),
      proposedEndDate: (json['proposedEndDate'] ?? json['estimatedCompletionDate']) != null
          ? DateTime.tryParse(
                  (json['proposedEndDate'] ?? json['estimatedCompletionDate']) as String) ??
              DateTime.now().add(const Duration(days: 365))
          : DateTime.now().add(const Duration(days: 365)),
      validityDate: json['validityDate'] != null
          ? DateTime.tryParse(json['validityDate'] as String) ??
              submittedAt.add(Duration(days: validityDays))
          : submittedAt.add(Duration(days: validityDays)),
      status: parsedStatus,
      lineItems: rawLines
          .map((e) => BoqLineItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      attachments: rawAttachments
          .map((e) =>
              QuotationAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      inclusions: (json['inclusions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      exclusions: (json['exclusions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      clarificationMessages: rawClarifications
          .map((e) => QuotationClarificationMessage.fromJson(
              e as Map<String, dynamic>))
          .toList(),
      submittedAt: submittedAt,
      hasAgreement: json['hasAgreement'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'tenderId': tenderId,
      'contractorId': contractorId,
      'contractorName': contractorName,
      'contractorLogo': contractorLogo,
      'contractorGrade': contractorGrade,
      'version': version,
      'totalAmountMinorUnits': totalAmountMinorUnits,
      'durationMonths': durationMonths,
      'proposedStartDate': proposedStartDate.toIso8601String(),
      'proposedEndDate': proposedEndDate.toIso8601String(),
      'validityDate': validityDate.toIso8601String(),
      'status': status.name,
      'lineItems': lineItems.map((e) => e.toJson()).toList(),
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'inclusions': inclusions,
      'exclusions': exclusions,
      'clarificationMessages':
          clarificationMessages.map((e) => e.toJson()).toList(),
      'submittedAt': submittedAt.toIso8601String(),
      'hasAgreement': hasAgreement,
    };
  }
}
