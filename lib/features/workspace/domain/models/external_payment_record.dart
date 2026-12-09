/// Domain model representing an External Payment Record (M6-11 / OWN-SCR-024).
/// BuildZync records external bank transfers/receipts moved outside BuildZync.
/// Crucial security invariant:
/// Recording payment sent does NOT verify payment. Only PM bank credit verification
/// moves the record to [contractorAcknowledged] and issues an official receipt.
class ExternalPaymentRecord {
  final String id;
  final String projectId;
  final String claimId;
  final String claimTitle;
  final int amountSentCents; // Minor units (LKR cents)
  final int? amountAcknowledgedCents;
  final DateTime dateSent;
  final String paymentMethod; // e.g. "Bank Transfer / CEFT"
  final String? bankName; // e.g. "Commercial Bank"
  final String referenceNumber; // e.g. "CEFT-9847291"
  final String? receiptDocumentName;
  final String? receiptAssetPath;
  final String? slipFileAssetId;
  final String? receiptMimeType;
  final bool contractorAcknowledged;
  final DateTime? acknowledgedAt;
  final String? officialReceiptNumber;
  final bool isDiscrepancy;
  final String? pmNotes;

  const ExternalPaymentRecord({
    required this.id,
    required this.projectId,
    required this.claimId,
    required this.claimTitle,
    required this.amountSentCents,
    this.amountAcknowledgedCents,
    required this.dateSent,
    required this.paymentMethod,
    this.bankName,
    required this.referenceNumber,
    this.receiptDocumentName,
    this.receiptAssetPath,
    this.slipFileAssetId,
    this.receiptMimeType,
    this.contractorAcknowledged = false,
    this.acknowledgedAt,
    this.officialReceiptNumber,
    this.isDiscrepancy = false,
    this.pmNotes,
  });

  ExternalPaymentRecord copyWith({
    String? id,
    String? projectId,
    String? claimId,
    String? claimTitle,
    int? amountSentCents,
    int? amountAcknowledgedCents,
    DateTime? dateSent,
    String? paymentMethod,
    String? bankName,
    String? referenceNumber,
    String? receiptDocumentName,
    String? receiptAssetPath,
    String? slipFileAssetId,
    String? receiptMimeType,
    bool? contractorAcknowledged,
    DateTime? acknowledgedAt,
    String? officialReceiptNumber,
    bool? isDiscrepancy,
    String? pmNotes,
  }) {
    return ExternalPaymentRecord(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      claimId: claimId ?? this.claimId,
      claimTitle: claimTitle ?? this.claimTitle,
      amountSentCents: amountSentCents ?? this.amountSentCents,
      amountAcknowledgedCents:
          amountAcknowledgedCents ?? this.amountAcknowledgedCents,
      dateSent: dateSent ?? this.dateSent,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      bankName: bankName ?? this.bankName,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      receiptDocumentName: receiptDocumentName ?? this.receiptDocumentName,
      receiptAssetPath: receiptAssetPath ?? this.receiptAssetPath,
      slipFileAssetId: slipFileAssetId ?? this.slipFileAssetId,
      receiptMimeType: receiptMimeType ?? this.receiptMimeType,
      contractorAcknowledged:
          contractorAcknowledged ?? this.contractorAcknowledged,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      officialReceiptNumber:
          officialReceiptNumber ?? this.officialReceiptNumber,
      isDiscrepancy: isDiscrepancy ?? this.isDiscrepancy,
      pmNotes: pmNotes ?? this.pmNotes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'claimId': claimId,
      'claimTitle': claimTitle,
      'amountSentCents': amountSentCents,
      'amountAcknowledgedCents': amountAcknowledgedCents,
      'dateSent': dateSent.toIso8601String(),
      'paymentMethod': paymentMethod,
      'bankName': bankName,
      'referenceNumber': referenceNumber,
      'receiptDocumentName': receiptDocumentName,
      'receiptAssetPath': receiptAssetPath,
      'slipFileAssetId': slipFileAssetId,
      'receiptMimeType': receiptMimeType,
      'contractorAcknowledged': contractorAcknowledged,
      'acknowledgedAt': acknowledgedAt?.toIso8601String(),
      'officialReceiptNumber': officialReceiptNumber,
      'isDiscrepancy': isDiscrepancy,
      'pmNotes': pmNotes,
    };
  }

  factory ExternalPaymentRecord.fromJson(Map<String, dynamic> json) {
    return ExternalPaymentRecord(
      id: json['id'] as String,
      projectId: json['projectId'] as String,
      claimId: json['claimId'] as String,
      claimTitle: json['claimTitle'] as String? ?? 'Milestone Claim',
      amountSentCents: json['amountSentCents'] as int,
      amountAcknowledgedCents: json['amountAcknowledgedCents'] as int?,
      dateSent: DateTime.parse(json['dateSent'] as String),
      paymentMethod: json['paymentMethod'] as String,
      bankName: json['bankName'] as String?,
      referenceNumber: json['referenceNumber'] as String,
      receiptDocumentName: json['receiptDocumentName'] as String?,
      receiptAssetPath: json['receiptAssetPath'] as String?,
      slipFileAssetId: json['slipFileAssetId'] as String?,
      receiptMimeType: json['receiptMimeType'] as String?,
      contractorAcknowledged:
          json['contractorAcknowledged'] as bool? ?? false,
      acknowledgedAt: json['acknowledgedAt'] != null
          ? DateTime.parse(json['acknowledgedAt'] as String)
          : null,
      officialReceiptNumber: json['officialReceiptNumber'] as String?,
      isDiscrepancy: json['isDiscrepancy'] as bool? ?? false,
      pmNotes: json['pmNotes'] as String?,
    );
  }
}
