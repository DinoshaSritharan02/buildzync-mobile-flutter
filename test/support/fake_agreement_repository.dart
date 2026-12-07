import 'package:flutter/foundation.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_clause.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_document.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_draft.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_party_confirmation.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/ai_agreement_explanation.dart';
import 'package:buildzync_mobile_flutter/features/agreement/data/repositories/i_agreement_repository.dart';

/// Seeded in-memory fake repository for Contract Agreement Review in development and testing.
class FakeAgreementRepository implements IAgreementRepository {
  final Map<String, AgreementDraft> _agreementsById = {};
  final Map<String, String> _agreementIdByProjectId = {};

  FakeAgreementRepository({bool seedInitialData = true}) {
    if (kReleaseMode) {
      throw UnsupportedError(
        'FakeAgreementRepository is development/test only and cannot run in Release mode.',
      );
    }
    if (seedInitialData) {
      _seedSampleData();
    }
  }

  void _seedSampleData() {
    final now = DateTime.now();

    final defaultClauses = [
      const AgreementClause(
        id: 'cl_01',
        title: 'Clause 1: Scope of Works & Specifications',
        category: 'Project Scope',
        fullText:
            'The Contractor shall execute and complete the residential building works described in the approved BOQ and Architectural/Structural drawings with first-class engineering standards and CIDA specifications.',
        plainSummary:
            'The contractor must build exactly according to the approved BOQ and engineering drawings without unauthorized scope deviations.',
        ownerProtectionNote:
            'Contractor cannot claim extra costs for standard scope items explicitly detailed in the BOQ.',
        requiresAttention: false,
        orderIndex: 1,
      ),
      const AgreementClause(
        id: 'cl_02',
        title: 'Clause 2: Contract Sum & Milestone Escrow Payments',
        category: 'Contract Sum',
        fullText:
            'The agreed contract price is fixed and payable strictly upon statutory independent milestone inspection and certification through BuildZync Escrow release protocol.',
        plainSummary:
            'Payments are made in milestone installments only after work is inspected and accepted by you.',
        ownerProtectionNote:
            'No advance release without verified construction progress on site.',
        requiresAttention: true,
        orderIndex: 2,
      ),
      const AgreementClause(
        id: 'cl_03',
        title: 'Clause 3: Completion Timeline & Liquidated Damages',
        category: 'Timeline',
        fullText:
            'The project shall be substantially completed within 12 months from Commencement Date. Delay damages of LKR 15,000 per calendar day shall apply for unapproved contractor delays.',
        plainSummary:
            'The contractor has 12 months to finish. Unexcused delays incur daily damages payable to you.',
        ownerProtectionNote:
            'Protects Owner against project abandonment and unjustified construction delays.',
        requiresAttention: false,
        orderIndex: 3,
      ),
      const AgreementClause(
        id: 'cl_04',
        title: 'Clause 4: Variations & Scope Changes',
        category: 'Variations',
        fullText:
            'No variation or extra work shall proceed or be billed unless formally submitted through BuildZync and approved in writing by the Project Owner prior to execution.',
        plainSummary:
            'The contractor cannot charge for variations without your prior written approval.',
        ownerProtectionNote:
            'Prevents surprise variation claims and budget blowouts.',
        requiresAttention: true,
        orderIndex: 4,
      ),
      const AgreementClause(
        id: 'cl_05',
        title: 'Clause 5: Defect Liability Period & Retention',
        category: 'Defect Rectification',
        fullText:
            'A 12-month Defect Liability Period shall commence from Practical Completion. 5% retention sum shall be held and released only upon rectification of all defect notices.',
        plainSummary:
            '5% retention money is held for 12 months post-handover to ensure all defects are fixed free of charge.',
        ownerProtectionNote:
            'Guarantees contractor returns to rectify structural settling or plumbing/electrical flaws.',
        requiresAttention: false,
        orderIndex: 5,
      ),
    ];

    final defaultDocs = [
      const AgreementDocument(
        id: 'doc_car_01',
        title: 'Contractor All-Risk Insurance & CIDA M3',
        documentType: 'Insurance & License',
        fileName: 'Contractor-All-Risk-Insurance-CIDA-M3.pdf',
        fileSize: '2.1 MB',
        isVerified: true,
        verificationAuthority: 'CIDA Statutory Registry & Sri Lanka Insurance Corp',
      ),
      const AgreementDocument(
        id: 'doc_brn_01',
        title: 'Business Registration & Tax Clearance',
        documentType: 'Corporate Statutory',
        fileName: 'Business-Registration-Tax-Clearance.pdf',
        fileSize: '1.4 MB',
        isVerified: true,
        verificationAuthority: 'Registrar of Companies (PV-00349182) · IRD VAT',
      ),
      const AgreementDocument(
        id: 'doc_personnel_01',
        title: 'Key Personnel & Safety Officer Profile',
        documentType: 'Engineering Accreditation',
        fileName: 'Key-Personnel-Safety-Officer-Profile.pdf',
        fileSize: '1.8 MB',
        isVerified: true,
        verificationAuthority: 'Institution of Engineers Sri Lanka (IESL)',
      ),
    ];

    // Seed Agreement for draft_colombo_villa_01
    final colomboAgreement = AgreementDraft(
      id: 'agr_colombo_villa_01',
      projectId: 'draft_colombo_villa_01',
      projectTitle: 'Modern Luxury Villa Colombo 07',
      tenderId: 'tender_colombo_01',
      selectedQuotationId: 'quote_primebuild_v1',
      selectedQuotationVersion: 1,
      contractorId: 'contractor_primebuild_01',
      contractorName: 'PrimeBuild Construction Ltd',
      contractorGrade: 'CIDA C1',
      contractorLocation: 'Colombo 03, Western Province',
      agreedAmountMinorUnits: 1820000000, // LKR 18,200,000.00
      durationMonths: 12,
      hasUploadedDocument: true,
      agreementDocumentName: 'Modern-Luxury-Villa-Building-Agreement-v1.pdf',
      agreementDocumentUrl:
          'https://files.buildzync.test/Modern-Luxury-Villa-Building-Agreement-v1.pdf',
      agreementDocumentSizeBytes: 1887436,
      revision: 1,
      status: AgreementStatus.draft,
      clauses: defaultClauses,
      documents: defaultDocs,
      ownerConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Project Owner',
        partyName: 'You (Owner)',
      ),
      contractorConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Contractor',
        partyName: 'PrimeBuild Construction Ltd',
      ),
      createdAt: now.subtract(const Duration(hours: 4)),
      updatedAt: now.subtract(const Duration(hours: 4)),
    );

    _agreementsById[colomboAgreement.id] = colomboAgreement;
    _agreementIdByProjectId[colomboAgreement.projectId] = colomboAgreement.id;
  }

  /// Synchronous helper for testing and initial widget hydration.
  AgreementDraft? getAgreementByProjectSync(String projectId) {
    final id = _agreementIdByProjectId[projectId];
    if (id != null) return _agreementsById[id];
    return null;
  }

  /// Synchronous helper for testing and initial widget hydration.
  AgreementDraft? getAgreementByIdSync(String agreementId) => _agreementsById[agreementId];

  void seedCustomAgreement(AgreementDraft draft) {
    _agreementsById[draft.id] = draft;
    _agreementIdByProjectId[draft.projectId] = draft.id;
  }

  @override
  Future<AgreementDraft?> getAgreementById(String agreementId) async {
    return _agreementsById[agreementId];
  }

  @override
  Future<AgreementDraft?> getAgreementByProject(String projectId) async {
    final id = _agreementIdByProjectId[projectId];
    if (id != null) return _agreementsById[id];
    return null;
  }

  @override
  Future<AgreementDraft> createOrGetAgreementForQuotation({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
  }) async {
    final existingId = _agreementIdByProjectId[projectId];
    if (existingId != null && _agreementsById.containsKey(existingId)) {
      final existing = _agreementsById[existingId]!;
      // If already bound to this quote and version, return it
      if (existing.selectedQuotationId == quotationId &&
          existing.selectedQuotationVersion == quotationVersion) {
        return existing;
      }
    }

    // Determine contractor and project title
    final now = DateTime.now();
    final agrId = 'agr_${projectId}_${quotationId}_v$quotationVersion';

    final draft = AgreementDraft(
      id: agrId,
      projectId: projectId,
      projectTitle: 'Modern Luxury Villa Colombo 07',
      tenderId: 'tender_$projectId',
      selectedQuotationId: quotationId,
      selectedQuotationVersion: quotationVersion,
      contractorId: 'contractor_primebuild_01',
      contractorName: 'PrimeBuild Construction Ltd',
      contractorGrade: 'CIDA C1',
      contractorLocation: 'Colombo 03, Western Province',
      agreedAmountMinorUnits: 1820000000,
      durationMonths: 12,
      hasUploadedDocument: true,
      agreementDocumentName: 'Project-Building-Agreement-v$quotationVersion.pdf',
      agreementDocumentUrl:
          'https://files.buildzync.test/Project-Building-Agreement-v$quotationVersion.pdf',
      agreementDocumentSizeBytes: 1500000,
      revision: 1,
      status: AgreementStatus.draft,
      clauses: _agreementsById.values.firstOrNull?.clauses ?? [],
      documents: _agreementsById.values.firstOrNull?.documents ?? [],
      ownerConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Project Owner',
        partyName: 'You (Owner)',
      ),
      contractorConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Contractor',
        partyName: 'PrimeBuild Construction Ltd',
      ),
      createdAt: now,
      updatedAt: now,
    );

    _agreementsById[agrId] = draft;
    _agreementIdByProjectId[projectId] = agrId;
    return draft;
  }

  @override
  Future<AgreementDraft> selectQuotationForAward({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
    required String contractorId,
    String? tenderId,
  }) async {
    if (projectId.trim().isEmpty) {
      throw ArgumentError('Project ID cannot be empty');
    }
    if (quotationId.trim().isEmpty) {
      throw ArgumentError('Quotation ID cannot be empty');
    }
    if (quotationVersion <= 0) {
      throw ArgumentError('Invalid quotation version: $quotationVersion');
    }

    // Duplicate / conflicting award prevention
    final existingId = _agreementIdByProjectId[projectId];
    if (existingId != null && _agreementsById.containsKey(existingId)) {
      final existing = _agreementsById[existingId]!;
      if (existing.isAuthoritativelyActive || existing.isDualConfirmed) {
        if (existing.selectedQuotationId != quotationId) {
          throw StateError(
            'Conflict: Project $projectId has already been awarded and confirmed with ${existing.contractorName}. Conflicting quote selection denied.',
          );
        }
      }
    }

    return createOrGetAgreementForQuotation(
      projectId: projectId,
      quotationId: quotationId,
      quotationVersion: quotationVersion,
    );
  }

  @override
  Future<AgreementDraft> activateAgreementAuthoritatively({
    required String agreementId,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) throw StateError('Agreement not found: $agreementId');

    if (!existing.isDualConfirmed) {
      throw StateError(
        'Authoritative activation denied: Both Owner and Contractor must confirm the exact revision (v${existing.revision}) before project activation.',
      );
    }

    final updated = existing.copyWith(
      status: AgreementStatus.active,
      updatedAt: DateTime.now(),
    );

    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AgreementDraft> confirmAgreementAsOwner({
    required String agreementId,
    required int expectedRevision,
    String? expectedFingerprint,
    String? expectedRowVersion,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) {
      throw StateError('Agreement not found: $agreementId');
    }

    // Stale version guard
    if (existing.revision != expectedRevision) {
      throw StateError(
        'Stale revision conflict: Current agreement revision is v${existing.revision}, but confirmation was submitted for v$expectedRevision. Please re-review the updated agreement.',
      );
    }

    final now = DateTime.now();
    final updatedOwnerConfirmation = existing.ownerConfirmation.copyWith(
      isConfirmed: true,
      confirmedAt: now,
      confirmedRevision: expectedRevision,
      signatureHash: 'BZ-OWNER-SIG-${agreementId.hashCode.abs()}-REV$expectedRevision',
      notes: 'Formally authorized by Project Owner via BuildZync Mobile',
    );

    // If contractor is also confirmed on the identical revision, transition to dualConfirmed
    final isDual = existing.contractorConfirmation.isConfirmed &&
        existing.contractorConfirmation.confirmedRevision == expectedRevision;

    final updated = existing.copyWith(
      ownerConfirmation: updatedOwnerConfirmation,
      status: isDual ? AgreementStatus.dualConfirmed : AgreementStatus.ownerConfirmed,
      updatedAt: now,
    );

    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AiAgreementSummary> getAiAgreementExplanation({
    required String agreementId,
    String language = 'en',
  }) async {
    final agreement = _agreementsById[agreementId];
    final revision = agreement?.revision ?? 1;

    if (language == 'ta') {
      return AiAgreementSummary(
        overview:
            'இந்த CIDA ஒப்பந்தம் உங்கள் கட்டடப் பணிகளுக்கான பாதுகாப்பு உத்தரவாதங்களை வழங்குகிறது. கட்டம் கட்டமாக பணிகளைச் சரிபார்த்த பின்னரே கட்டணம் விடுவிக்கப்படும்.',
        clauses: [
          const AiContractClauseItem(
            clauseId: 'cl_01',
            title: 'பிரிவு 1: பணி விவரக்குறிப்புகள்',
            plainSummary:
                'ஒப்புக்கொள்ளப்பட்ட BOQ மற்றும் வரைபடங்களின்படி மட்டுமே கட்டடம் கட்டப்பட வேண்டும்.',
            ownerProtectionNote:
                'கூடுதல் தொகைகளை ஒப்பந்ததாரர் தன்னிச்சையாகக் கோர முடியாது.',
            requiresAttention: false,
          ),
          const AiContractClauseItem(
            clauseId: 'cl_02',
            title: 'பிரிவு 2: இடைக்காலக் கட்டணங்கள்',
            plainSummary:
                'தளத்தில் வேலைகள் நேரில் ஆய்வு செய்யப்பட்டு உரிமையாளரால் ஏற்றுக்கொள்ளப்பட்ட பின்னரே பணம் வழங்கப்படும்.',
            ownerProtectionNote:
                'முன்னறிவிப்பின்றி அதிகப்படியான கட்டணங்கள் கோரப்படுவதைத் தடுக்கிறது.',
            requiresAttention: true,
          ),
        ],
        preSignChecklist: [
          'ஒப்பந்தத் தொகை மற்றும் BOQ அட்டவணையைச் சரிபார்க்கவும்',
          '12 மாத குறைபாடுகள் பொறுப்புக் காலத்தை உறுதிப்படுத்தவும்',
          'பணிகள் தாமதமானால் தினசரி இழப்பீட்டுத் தொகையை உறுதிப்படுத்தவும்',
        ],
        language: 'ta',
        agreementRevision: revision,
      );
    }

    if (language == 'si') {
      return AiAgreementSummary(
        overview:
            'මෙම CIDA ගිවිසුම මගින් ඔබේ නිවාස ඉදිකිරීම් කටයුතු ආරක්ෂා කෙරේ. එක් එක් අදියර පරීක්ෂා කිරීමෙන් පසු පමණක් මුදල් නිදහස් කරනු ලැබේ.',
        clauses: [
          const AiContractClauseItem(
            clauseId: 'cl_01',
            title: 'වගන්තිය 1: වැඩ විස්තරය සහ සැලසුම්',
            plainSummary:
                'අනුමත BOQ සහ සැලසුම් වලට අනුව පමණක් ඉදිකිරීම් සිදු කළ යුතුය.',
            ownerProtectionNote: 'අනවශ්‍ය අමතර ගාස්තු ඉල්ලීම වැළැක්වේ.',
            requiresAttention: false,
          ),
          const AiContractClauseItem(
            clauseId: 'cl_02',
            title: 'වගන්තිය 2: ගෙවීම් කොන්දේසි',
            plainSummary:
                'අදියර පරීක්ෂා කර තහවුරු කළ පසු පමණක් මුදල් ගෙවීම් සිදු කෙරේ.',
            ownerProtectionNote: 'අත්තිකාරම් මුදල් අනවශ්‍ය ලෙස අවදානමට ලක් නොවේ.',
            requiresAttention: true,
          ),
        ],
        preSignChecklist: [
          'ගිවිසුම්ගත මුදල සහ කාල සීමාව පරීක්ෂා කරන්න',
          'මාස 12 ක දෝෂ නිවැරදි කිරීමේ කාලය තහවුරු කරන්න',
        ],
        language: 'si',
        agreementRevision: revision,
      );
    }

    // Default English
    return AiAgreementSummary(
      overview:
          'This Standard Building Agreement binds the contractor to the approved BOQ and fixed contract sum. Payments are staged through escrow and released strictly upon your milestone inspection sign-off.',
      clauses: [
        const AiContractClauseItem(
          clauseId: 'cl_01',
          title: 'Scope Integrity & Specification Standards',
          plainSummary:
              'The contractor must execute all works strictly per approved drawings and CIDA specifications without unilateral changes.',
          ownerProtectionNote:
              'Unilateral substitutions of inferior materials are contractually prohibited.',
          requiresAttention: false,
        ),
        const AiContractClauseItem(
          clauseId: 'cl_02',
          title: 'Progress Milestone Payments & Escrow Drawdowns',
          plainSummary:
              'Payments are released only after you verify and approve each physical construction stage on-site.',
          ownerProtectionNote:
              'Protects against premature cash outflows and contractor abandonment.',
          requiresAttention: true,
        ),
        const AiContractClauseItem(
          clauseId: 'cl_03',
          title: 'Completion Schedule & Liquidated Delay Damages',
          plainSummary:
              'Fixed 12-month completion window with LKR 15,000 daily delay penalty for unexcused contractor delays.',
          ownerProtectionNote:
              'Financial recourse if the contractor drags out the construction schedule.',
          requiresAttention: false,
        ),
        const AiContractClauseItem(
          clauseId: 'cl_04',
          title: 'Prior Approval Governance for Variations',
          plainSummary:
              'No variation or extra cost can be billed unless you provide prior written authorization in BuildZync.',
          ownerProtectionNote:
              'Eliminates unapproved cost overruns at project completion.',
          requiresAttention: true,
        ),
        const AiContractClauseItem(
          clauseId: 'cl_05',
          title: '12-Month Defect Liability & 5% Retention',
          plainSummary:
              '5% retention sum is held for 12 months post-handover to ensure all structural, roof, and plumbing defects are rectified.',
          ownerProtectionNote:
              'Guarantees the contractor rectifies hidden faults at zero additional expense.',
          requiresAttention: false,
        ),
      ],
      preSignChecklist: [
        'Confirm agreed contract value matches selected quotation (LKR 18,200,000.00)',
        'Ensure contractor all-risk policy and CIDA grading are verified valid',
        'Verify milestone drawdown schedule corresponds to your financing plan',
        'Check that 12-month defect liability retention is explicitly retained',
      ],
      language: 'en',
      agreementRevision: revision,
    );
  }

  @override
  Future<AgreementDraft> returnForAmendment({
    required String agreementId,
    required String reason,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) throw StateError('Agreement not found: $agreementId');

    final updated = existing.copyWith(
      status: AgreementStatus.returnedForAmendment,
      amendmentReason: reason,
      updatedAt: DateTime.now(),
    );
    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AgreementDraft> simulateContractorConfirmation({
    required String agreementId,
    required int revision,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) throw StateError('Agreement not found: $agreementId');

    final now = DateTime.now();
    final updatedContractor = existing.contractorConfirmation.copyWith(
      isConfirmed: true,
      confirmedAt: now,
      confirmedRevision: revision,
      signatureHash: 'BZ-CONTR-SIG-${existing.contractorId.hashCode.abs()}-REV$revision',
      notes: 'Counter-signed by Managing Director per CIDA authorization',
    );

    final isDual = existing.ownerConfirmation.isConfirmed &&
        existing.ownerConfirmation.confirmedRevision == revision;

    final updated = existing.copyWith(
      contractorConfirmation: updatedContractor,
      status: isDual ? AgreementStatus.dualConfirmed : existing.status,
      updatedAt: now,
    );

    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AgreementDraft> simulateAgreementRevision({
    required String agreementId,
    required String amendmentReason,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) throw StateError('Agreement not found: $agreementId');

    final newRevision = existing.revision + 1;
    final now = DateTime.now();

    // Increment revision. Notice: ownerConfirmation and contractorConfirmation
    // retain their historical confirmedRevision, which is now < newRevision!
    // This renders them stale until explicitly re-confirmed for newRevision!
    final currentName = existing.agreementDocumentName ??
        'Project-Building-Agreement-v${existing.revision}.pdf';
    final updated = existing.copyWith(
      revision: newRevision,
      agreementDocumentName:
          currentName.replaceAll('v${existing.revision}', 'v$newRevision'),
      amendmentReason: amendmentReason,
      status: AgreementStatus.draft,
      updatedAt: now,
    );

    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AgreementDraft> reviseAgreement({
    required String agreementId,
    required int agreedContractSumMinorUnits,
    String? amendmentReason,
  }) async {
    final revised = await simulateAgreementRevision(
      agreementId: agreementId,
      amendmentReason: amendmentReason ?? 'Revised contract agreement',
    );
    final updated = revised.copyWith(
      agreedAmountMinorUnits: agreedContractSumMinorUnits,
    );
    _agreementsById[agreementId] = updated;
    return updated;
  }

  @override
  Future<AgreementDraft> cancelAgreement({
    required String agreementId,
    required String reason,
  }) async {
    final existing = _agreementsById[agreementId];
    if (existing == null) throw StateError('Agreement not found: $agreementId');
    final now = DateTime.now();
    final updated = existing.copyWith(
      status: AgreementStatus.cancelled,
      amendmentReason: reason.trim(),
      ownerConfirmation: existing.ownerConfirmation.copyWith(isConfirmed: false),
      contractorConfirmation: existing.contractorConfirmation.copyWith(isConfirmed: false),
      updatedAt: now,
    );
    _agreementsById[agreementId] = updated;
    return updated;
  }
}

