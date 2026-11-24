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
  final String agreementDocumentName;
  final int revision; // Version counter (1, 2, ...)
  final AgreementStatus status;
  final List<AgreementClause> clauses;
  final List<AgreementDocument> documents;
  final AgreementPartyConfirmation ownerConfirmation;
  final AgreementPartyConfirmation contractorConfirmation;
  final String? amendmentReason;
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
    required this.agreementDocumentName,
    this.revision = 1,
    this.status = AgreementStatus.draft,
    this.clauses = const [],
    this.documents = const [],
    required this.ownerConfirmation,
    required this.contractorConfirmation,
    this.amendmentReason,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Invariant: Owner confirmation is valid ONLY if confirmed on the IDENTICAL current revision.
  String get contractorCidaGrade => contractorGrade;
  int get contractAmountMinorUnits => agreedAmountMinorUnits;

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
    String? agreementDocumentName,
    int? revision,
    AgreementStatus? status,
    List<AgreementClause>? clauses,
    List<AgreementDocument>? documents,
    AgreementPartyConfirmation? ownerConfirmation,
    AgreementPartyConfirmation? contractorConfirmation,
    String? amendmentReason,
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
      agreementDocumentName:
          agreementDocumentName ?? this.agreementDocumentName,
      revision: revision ?? this.revision,
      status: status ?? this.status,
      clauses: clauses ?? this.clauses,
      documents: documents ?? this.documents,
      ownerConfirmation: ownerConfirmation ?? this.ownerConfirmation,
      contractorConfirmation:
          contractorConfirmation ?? this.contractorConfirmation,
      amendmentReason: amendmentReason ?? this.amendmentReason,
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
        'agreementDocumentName': agreementDocumentName,
        'revision': revision,
        'status': status.name,
        'clauses': clauses.map((c) => c.toJson()).toList(),
        'documents': documents.map((d) => d.toJson()).toList(),
        'ownerConfirmation': ownerConfirmation.toJson(),
        'contractorConfirmation': contractorConfirmation.toJson(),
        'amendmentReason': amendmentReason,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AgreementDraft.fromJson(Map<String, dynamic> json) => AgreementDraft(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        projectTitle: json['projectTitle'] as String,
        tenderId: json['tenderId'] as String?,
        selectedQuotationId: json['selectedQuotationId'] as String,
        selectedQuotationVersion:
            json['selectedQuotationVersion'] as int? ?? 1,
        contractorId: json['contractorId'] as String,
        contractorName: json['contractorName'] as String,
        contractorGrade: json['contractorGrade'] as String,
        contractorLocation: json['contractorLocation'] as String,
        agreedAmountMinorUnits: json['agreedAmountMinorUnits'] as int,
        durationMonths: json['durationMonths'] as int? ?? 12,
        agreementDocumentName: json['agreementDocumentName'] as String,
        revision: json['revision'] as int? ?? 1,
        status: AgreementStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => AgreementStatus.draft,
        ),
        clauses: (json['clauses'] as List<dynamic>?)
                ?.map((e) =>
                    AgreementClause.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        documents: (json['documents'] as List<dynamic>?)
                ?.map((e) =>
                    AgreementDocument.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        ownerConfirmation: AgreementPartyConfirmation.fromJson(
            json['ownerConfirmation'] as Map<String, dynamic>),
        contractorConfirmation: AgreementPartyConfirmation.fromJson(
            json['contractorConfirmation'] as Map<String, dynamic>),
        amendmentReason: json['amendmentReason'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
