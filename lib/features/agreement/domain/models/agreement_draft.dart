import 'agreement_clause.dart';
import 'agreement_document.dart';
import 'agreement_party_confirmation.dart';

enum AgreementStatus {
  draft,
  ownerConfirmed,
  contractorConfirmed,
  dualConfirmed,
  returnedForAmendment,
  active,
  cancelled,
}

/// Central domain model for an authorized Construction Contract Agreement.
/// Manages the exact-version dual confirmation workflow for Milestone M3 (M3-05).
class AgreementDraft {
  final String id;
  final String projectId;
  final String projectTitle;
  final String? tenderId;
  final String selectedQuotationId;
  final int selectedQuotationVersion;
  final String contractorId;
  final String contractorName;
  final String contractorGrade;
  final String contractorLocation;
  final int agreedAmountMinorUnits; // in LKR cents
  final int durationMonths;
  final bool hasUploadedDocument;
  final String? agreementDocumentName;
  final String? agreementDocumentUrl;
  final String? agreementDocumentFileAssetId;
  final int? agreementDocumentSizeBytes;
  final DateTime? agreementDocumentUploadedAt;
  final int revision; // Version counter (1, 2, ...)
  final AgreementStatus status;
  final List<AgreementClause> clauses;
  final List<AgreementDocument> documents;
  final AgreementPartyConfirmation ownerConfirmation;
  final AgreementPartyConfirmation contractorConfirmation;
  final String? amendmentReason;
  final String? fingerprint;
  final String? rowVersion;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AgreementDraft({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    this.tenderId,
    required this.selectedQuotationId,
    required this.selectedQuotationVersion,
    required this.contractorId,
    required this.contractorName,
    required this.contractorGrade,
    required this.contractorLocation,
    required this.agreedAmountMinorUnits,
    required this.durationMonths,
    this.hasUploadedDocument = false,
    this.agreementDocumentName,
    this.agreementDocumentUrl,
    this.agreementDocumentFileAssetId,
    this.agreementDocumentSizeBytes,
    this.agreementDocumentUploadedAt,
    this.revision = 1,
    this.status = AgreementStatus.draft,
    this.clauses = const [],
    this.documents = const [],
    required this.ownerConfirmation,
    required this.contractorConfirmation,
    this.amendmentReason,
    this.fingerprint,
    this.rowVersion,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Invariant: Owner confirmation is valid ONLY if confirmed on the IDENTICAL current revision.
  String get contractorCidaGrade => contractorGrade;
  int get contractAmountMinorUnits => agreedAmountMinorUnits;

  String get displayDocumentName =>
      agreementDocumentName?.trim().isNotEmpty == true
          ? agreementDocumentName!.trim()
          : 'Awaiting Contractor PDF Upload';

  String get formattedDocumentSize {
    final bytes = agreementDocumentSizeBytes;
    if (bytes == null || bytes <= 0) return 'PDF Document';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isOwnerConfirmed =>
      ownerConfirmation.isConfirmed &&
      ownerConfirmation.confirmedRevision == revision;

  /// Invariant: Contractor confirmation is valid ONLY if confirmed on the IDENTICAL current revision.
  bool get isContractorConfirmed =>
      contractorConfirmation.isConfirmed &&
      contractorConfirmation.confirmedRevision == revision;

  /// Both parties have confirmed the exact same agreement revision.
  bool get isDualConfirmed => isOwnerConfirmed && isContractorConfirmed;

  /// Authoritative project activation state: True only if status is 'active'
  /// and dual confirmation is genuinely satisfied on the current revision.
  bool get isAuthoritativelyActive =>
      status == AgreementStatus.active && isDualConfirmed;

  /// A revised agreement version exists that supersedes the Owner's prior confirmation.
  bool get isStaleOwnerConfirmation =>
      ownerConfirmation.isConfirmed &&
      ownerConfirmation.confirmedRevision != null &&
      ownerConfirmation.confirmedRevision! < revision;

  /// A revised agreement version exists that supersedes the Contractor's prior confirmation.
  bool get isStaleContractorConfirmation =>
      contractorConfirmation.isConfirmed &&
      contractorConfirmation.confirmedRevision != null &&
      contractorConfirmation.confirmedRevision! < revision;

  AgreementDraft copyWith({
    String? id,
    String? projectId,
    String? projectTitle,
    String? tenderId,
    String? selectedQuotationId,
    int? selectedQuotationVersion,
    String? contractorId,
    String? contractorName,
    String? contractorGrade,
    String? contractorLocation,
    int? agreedAmountMinorUnits,
    int durationMonths = 12,
    bool? hasUploadedDocument,
    String? agreementDocumentName,
    String? agreementDocumentUrl,
    String? agreementDocumentFileAssetId,
    int? agreementDocumentSizeBytes,
    DateTime? agreementDocumentUploadedAt,
    int? revision,
    AgreementStatus? status,
    List<AgreementClause>? clauses,
    List<AgreementDocument>? documents,
    AgreementPartyConfirmation? ownerConfirmation,
    AgreementPartyConfirmation? contractorConfirmation,
    String? amendmentReason,
    String? fingerprint,
    String? rowVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AgreementDraft(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      projectTitle: projectTitle ?? this.projectTitle,
      tenderId: tenderId ?? this.tenderId,
      selectedQuotationId: selectedQuotationId ?? this.selectedQuotationId,
      selectedQuotationVersion:
          selectedQuotationVersion ?? this.selectedQuotationVersion,
      contractorId: contractorId ?? this.contractorId,
      contractorName: contractorName ?? this.contractorName,
      contractorGrade: contractorGrade ?? this.contractorGrade,
      contractorLocation: contractorLocation ?? this.contractorLocation,
      agreedAmountMinorUnits:
          agreedAmountMinorUnits ?? this.agreedAmountMinorUnits,
      durationMonths: durationMonths,
      hasUploadedDocument: hasUploadedDocument ?? this.hasUploadedDocument,
      agreementDocumentName:
          agreementDocumentName ?? this.agreementDocumentName,
      agreementDocumentUrl:
          agreementDocumentUrl ?? this.agreementDocumentUrl,
      agreementDocumentFileAssetId:
          agreementDocumentFileAssetId ?? this.agreementDocumentFileAssetId,
      agreementDocumentSizeBytes:
          agreementDocumentSizeBytes ?? this.agreementDocumentSizeBytes,
      agreementDocumentUploadedAt:
          agreementDocumentUploadedAt ?? this.agreementDocumentUploadedAt,
      revision: revision ?? this.revision,
      status: status ?? this.status,
      clauses: clauses ?? this.clauses,
      documents: documents ?? this.documents,
      ownerConfirmation: ownerConfirmation ?? this.ownerConfirmation,
      contractorConfirmation:
          contractorConfirmation ?? this.contractorConfirmation,
      amendmentReason: amendmentReason ?? this.amendmentReason,
      fingerprint: fingerprint ?? this.fingerprint,
      rowVersion: rowVersion ?? this.rowVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'projectTitle': projectTitle,
        'tenderId': tenderId,
        'selectedQuotationId': selectedQuotationId,
        'selectedQuotationVersion': selectedQuotationVersion,
        'contractorId': contractorId,
        'contractorName': contractorName,
        'contractorGrade': contractorGrade,
        'contractorLocation': contractorLocation,
        'agreedAmountMinorUnits': agreedAmountMinorUnits,
        'durationMonths': durationMonths,
        'hasUploadedDocument': hasUploadedDocument,
        'agreementDocumentName': agreementDocumentName,
        if (agreementDocumentUrl != null)
          'agreementDocumentUrl': agreementDocumentUrl,
        if (agreementDocumentFileAssetId != null)
          'agreementDocumentFileAssetId': agreementDocumentFileAssetId,
        if (agreementDocumentSizeBytes != null)
          'agreementDocumentSizeBytes': agreementDocumentSizeBytes,
        if (agreementDocumentUploadedAt != null)
          'agreementDocumentUploadedAt':
              agreementDocumentUploadedAt!.toIso8601String(),
        'revision': revision,
        'status': status.name,
        'clauses': clauses.map((c) => c.toJson()).toList(),
        'documents': documents.map((d) => d.toJson()).toList(),
        'ownerConfirmation': ownerConfirmation.toJson(),
        'contractorConfirmation': contractorConfirmation.toJson(),
        'amendmentReason': amendmentReason,
        if (fingerprint != null) 'fingerprint': fingerprint,
        if (rowVersion != null) 'rowVersion': rowVersion,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AgreementDraft.fromJson(Map<String, dynamic> json) {
    final rev = (json['revision'] as num?)?.toInt() ??
        (json['version'] as num?)?.toInt() ??
        1;
    final rawStatus = (json['flutterStatus'] as String? ??
            json['status'] as String? ??
            'draft')
        .toLowerCase();
    final isActivated =
        json['isActivated'] == true || json['isProjectActivated'] == true;
    final contractorName =
        json['contractorName'] as String? ?? 'Verified Contractor';

    AgreementStatus parseStatus() {
      if (rawStatus == 'cancelled' || rawStatus == 'declined') {
        return AgreementStatus.cancelled;
      }
      if (isActivated ||
          rawStatus == 'active' ||
          rawStatus == 'activeconfirmed') {
        return AgreementStatus.active;
      }
      if (rawStatus == 'returnedforamendment' ||
          rawStatus == 'returned_for_amendment' ||
          rawStatus == 'amendmentrequested' ||
          rawStatus == 'returned') {
        return AgreementStatus.returnedForAmendment;
      }
      if (rawStatus == 'dualconfirmed' ||
          rawStatus == 'pendingactivation' ||
          rawStatus == 'readyforactivation') {
        return AgreementStatus.dualConfirmed;
      }
      if (rawStatus == 'ownerconfirmed' ||
          rawStatus == 'ownersigned' ||
          rawStatus == 'pendingcontractor') {
        return AgreementStatus.ownerConfirmed;
      }
      if (rawStatus == 'contractorconfirmed' ||
          rawStatus == 'contractorsigned' ||
          rawStatus == 'pendingowner') {
        return AgreementStatus.contractorConfirmed;
      }
      if (json['ownerConfirmed'] == true &&
          json['contractorConfirmed'] == true) {
        return AgreementStatus.dualConfirmed;
      }
      return AgreementStatus.values.firstWhere(
        (s) => s.name.toLowerCase() == rawStatus,
        orElse: () => AgreementStatus.draft,
      );
    }

    int parseAmount() {
      final direct = json['agreedAmountMinorUnits'];
      if (direct is num) return direct.round();
      final str = json['agreedContractSumMinorUnits'] ?? direct;
      return int.tryParse(str?.toString() ?? '') ?? 0;
    }

    AgreementPartyConfirmation parseParty({
      required String key,
      required String boolKey,
      required String dateKey,
      required String partyRole,
      required String partyName,
    }) {
      final rawMap = json[key];
      if (rawMap is Map<String, dynamic>) {
        return AgreementPartyConfirmation.fromJson(rawMap);
      }
      final confirmed = json[boolKey] == true;
      if (!confirmed) {
        return AgreementPartyConfirmation.unconfirmed(
          partyRole: partyRole,
          partyName: partyName,
        );
      }
      return AgreementPartyConfirmation.confirmed(
        partyRole: partyRole,
        partyName: partyName,
        revision: rev,
        confirmedAt: DateTime.tryParse(json[dateKey]?.toString() ?? '') ??
            DateTime.now(),
      );
    }

    final rawDocUrl = (json['agreementDocumentUrl'] as String?)?.trim();
    final rawDocName = (json['agreementDocumentName'] as String?)?.trim();
    final isPlaceholderUrl =
        rawDocUrl != null && rawDocUrl.startsWith('buildzync://');
    final hasUploadedDoc = json['hasUploadedDocument'] is bool
        ? json['hasUploadedDocument'] as bool
        : (rawDocUrl != null &&
            rawDocUrl.isNotEmpty &&
            !isPlaceholderUrl &&
            rawDocName != null &&
            rawDocName.isNotEmpty);

    String? assetId =
        (json['agreementDocumentFileAssetId'] as String?)?.trim();
    if ((assetId == null || assetId.isEmpty) && rawDocUrl != null) {
      final m = RegExp(r'/v1/files/([^/?#]+)/download-url')
          .firstMatch(rawDocUrl);
      if (m != null) assetId = Uri.decodeComponent(m.group(1)!);
    }

    final now = DateTime.now();
    return AgreementDraft(
      id: (json['id'] ?? json['agreementId'] ?? '') as String,
      projectId: (json['projectId'] ?? '') as String,
      projectTitle:
          json['projectTitle'] as String? ?? 'Construction Agreement',
      tenderId: json['tenderId'] as String?,
      selectedQuotationId: (json['selectedQuotationId'] ??
              json['quotationId'] ??
              '') as String,
      selectedQuotationVersion:
          (json['selectedQuotationVersion'] as num?)?.toInt() ??
              (json['quotationVersion'] as num?)?.toInt() ??
              1,
      contractorId: (json['contractorId'] ??
              json['organisationId'] ??
              '') as String,
      contractorName: contractorName,
      contractorGrade: json['contractorGrade'] as String? ?? 'Verified',
      contractorLocation:
          json['contractorLocation'] as String? ?? 'Sri Lanka',
      agreedAmountMinorUnits: parseAmount(),
      durationMonths: (json['durationMonths'] as num?)?.toInt() ?? 12,
      hasUploadedDocument: hasUploadedDoc,
      agreementDocumentName: hasUploadedDoc
          ? (rawDocName?.isNotEmpty == true ? rawDocName : 'Agreement.pdf')
          : null,
      agreementDocumentUrl: hasUploadedDoc ? rawDocUrl : null,
      agreementDocumentFileAssetId: hasUploadedDoc ? assetId : null,
      agreementDocumentSizeBytes: hasUploadedDoc
          ? (json['agreementDocumentSizeBytes'] as num?)?.toInt()
          : null,
      agreementDocumentUploadedAt: hasUploadedDoc
          ? DateTime.tryParse(
              json['agreementDocumentUploadedAt']?.toString() ?? '')
          : null,
      revision: rev,
      status: parseStatus(),
      clauses: (json['clauses'] as List<dynamic>?)
              ?.map((e) => AgreementClause.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      documents: (json['documents'] as List<dynamic>?)
              ?.map(
                  (e) => AgreementDocument.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      ownerConfirmation: parseParty(
        key: 'ownerConfirmation',
        boolKey: 'ownerConfirmed',
        dateKey: 'ownerSignedAt',
        partyRole: 'Project Owner',
        partyName: 'You (Owner)',
      ),
      contractorConfirmation: parseParty(
        key: 'contractorConfirmation',
        boolKey: 'contractorConfirmed',
        dateKey: 'contractorSignedAt',
        partyRole: 'Contractor',
        partyName: contractorName,
      ),
      amendmentReason: json['amendmentReason'] as String?,
      fingerprint: json['fingerprint']?.toString(),
      rowVersion: json['rowVersion']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? now,
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? now,
    );
  }
}
