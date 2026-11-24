import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_clause.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_document.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_draft.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_party_confirmation.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/ai_agreement_explanation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AgreementDraft Domain & Dual-Confirmation Logic Tests', () {
    final now = DateTime.now();

    final baseDraft = AgreementDraft(
      id: 'agr_test_01',
      projectId: 'proj_colombo_01',
      projectTitle: 'Colombo 07 Luxury Villa',
      tenderId: 'tnd_01',
      selectedQuotationId: 'quote_cm_01',
      selectedQuotationVersion: 1,
      contractorId: 'c_01',
      contractorName: 'Colombo Master Builders Ltd',
      contractorGrade: 'CIDA C1',
      contractorLocation: 'Colombo 03',
      agreedAmountMinorUnits: 4650000000, // 46.5M LKR in cents
      durationMonths: 12,
      agreementDocumentName: 'Colombo-Villa-Building-Agreement-v1.pdf',
      revision: 1,
      status: AgreementStatus.draft,
      ownerConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Project Owner',
        partyName: 'You (Owner)',
      ),
      contractorConfirmation: AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Contractor',
        partyName: 'Colombo Master Builders Ltd',
      ),
      createdAt: now,
      updatedAt: now,
    );

    test('Initial unconfirmed state validates correctly', () {
      expect(baseDraft.isOwnerConfirmed, isFalse);
      expect(baseDraft.isContractorConfirmed, isFalse);
      expect(baseDraft.isDualConfirmed, isFalse);
      expect(baseDraft.isStaleOwnerConfirmation, isFalse);
      expect(baseDraft.isStaleContractorConfirmation, isFalse);
      expect(baseDraft.contractorCidaGrade, equals('CIDA C1'));
      expect(baseDraft.contractAmountMinorUnits, equals(4650000000));
    });

    test('Owner confirmation on current revision sets isOwnerConfirmed to true', () {
      final ownerConfirmedDraft = baseDraft.copyWith(
        ownerConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Project Owner',
          partyName: 'Nimal Perera (Owner)',
          revision: 1,
        ),
      );

      expect(ownerConfirmedDraft.isOwnerConfirmed, isTrue);
      expect(ownerConfirmedDraft.isContractorConfirmed, isFalse);
      expect(ownerConfirmedDraft.isDualConfirmed, isFalse);
      expect(ownerConfirmedDraft.isStaleOwnerConfirmation, isFalse);
    });

    test('Contractor confirmation on current revision sets isContractorConfirmed to true', () {
      final contractorConfirmedDraft = baseDraft.copyWith(
        contractorConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Contractor',
          partyName: 'Colombo Master Builders Ltd',
          revision: 1,
        ),
      );

      expect(contractorConfirmedDraft.isOwnerConfirmed, isFalse);
      expect(contractorConfirmedDraft.isContractorConfirmed, isTrue);
      expect(contractorConfirmedDraft.isDualConfirmed, isFalse);
      expect(contractorConfirmedDraft.isStaleContractorConfirmation, isFalse);
    });

    test('Both parties confirmed on identical revision achieves isDualConfirmed', () {
      final dualConfirmedDraft = baseDraft.copyWith(
        ownerConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Project Owner',
          partyName: 'Nimal Perera (Owner)',
          revision: 1,
        ),
        contractorConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Contractor',
          partyName: 'Colombo Master Builders Ltd',
          revision: 1,
        ),
        status: AgreementStatus.dualConfirmed,
      );

      expect(dualConfirmedDraft.isOwnerConfirmed, isTrue);
      expect(dualConfirmedDraft.isContractorConfirmed, isTrue);
      expect(dualConfirmedDraft.isDualConfirmed, isTrue);
      expect(dualConfirmedDraft.isStaleOwnerConfirmation, isFalse);
      expect(dualConfirmedDraft.isStaleContractorConfirmation, isFalse);
    });

    test('RE-CONFIRM REQUIRED: Incrementing revision invalidates prior Owner confirmation', () {
      // Step 1: Owner confirms revision 1
      final v1Confirmed = baseDraft.copyWith(
        ownerConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Project Owner',
          partyName: 'Nimal Perera (Owner)',
          revision: 1,
        ),
      );
      expect(v1Confirmed.isOwnerConfirmed, isTrue);
      expect(v1Confirmed.isStaleOwnerConfirmation, isFalse);

      // Step 2: Agreement revised to revision 2
      final v2Amended = v1Confirmed.copyWith(
        revision: 2,
        amendmentReason: 'Scope alteration: added swimming pool foundation',
      );

      // Invariant: isOwnerConfirmed MUST become false because confirmedRevision (1) != revision (2)
      expect(v2Amended.isOwnerConfirmed, isFalse);
      // Invariant: isStaleOwnerConfirmation MUST become true
      expect(v2Amended.isStaleOwnerConfirmation, isTrue);
      // Dual confirmation cannot be achieved while stale
      expect(v2Amended.isDualConfirmed, isFalse);

      // Step 3: Owner re-confirms the revised revision (2)
      final v2ReConfirmed = v2Amended.copyWith(
        ownerConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Project Owner',
          partyName: 'Nimal Perera (Owner)',
          revision: 2,
        ),
      );
      expect(v2ReConfirmed.isOwnerConfirmed, isTrue);
      expect(v2ReConfirmed.isStaleOwnerConfirmation, isFalse);
    });

    test('RE-CONFIRM REQUIRED: Incrementing revision invalidates prior Contractor confirmation', () {
      final contractorV1Confirmed = baseDraft.copyWith(
        contractorConfirmation: AgreementPartyConfirmation.confirmed(
          partyRole: 'Contractor',
          partyName: 'Colombo Master Builders Ltd',
          revision: 1,
        ),
      );
      expect(contractorV1Confirmed.isContractorConfirmed, isTrue);

      final v2Draft = contractorV1Confirmed.copyWith(revision: 2);
      expect(v2Draft.isContractorConfirmed, isFalse);
      expect(v2Draft.isStaleContractorConfirmation, isTrue);
    });

    test('AgreementDraft JSON serialization & deserialization roundtrip', () {
      final draft = baseDraft.copyWith(
        clauses: [
          const AgreementClause(
            id: 'cl_01',
            title: 'Scope of Works',
            category: 'Scope',
            fullText: 'Full contractual clause text here.',
            plainSummary: 'Plain language summary.',
            ownerProtectionNote: 'Shields owner from extra claims.',
            requiresAttention: true,
            orderIndex: 1,
          ),
        ],
        documents: [
          const AgreementDocument(
            id: 'doc_01',
            title: 'Insurance Policy',
            documentType: 'Insurance',
            fileName: 'Insurance.pdf',
            fileSize: '1.5 MB',
            isVerified: true,
            verificationAuthority: 'CIDA',
          ),
        ],
      );

      final json = draft.toJson();
      expect(json['id'], equals('agr_test_01'));
      expect(json['revision'], equals(1));
      expect(json['agreedAmountMinorUnits'], equals(4650000000));

      final restored = AgreementDraft.fromJson(json);
      expect(restored.id, equals(draft.id));
      expect(restored.clauses.length, equals(1));
      expect(restored.clauses.first.id, equals('cl_01'));
      expect(restored.clauses.first.requiresAttention, isTrue);
      expect(restored.documents.length, equals(1));
      expect(restored.documents.first.isVerified, isTrue);
    });
  });

  group('AgreementPartyConfirmation Domain Tests', () {
    test('Unconfirmed factory sets default unconfirmed state', () {
      final conf = AgreementPartyConfirmation.unconfirmed(
        partyRole: 'Project Owner',
        partyName: 'Charan',
      );
      expect(conf.isConfirmed, isFalse);
      expect(conf.confirmedRevision, isNull);
      expect(conf.partyName, equals('Charan'));
      expect(conf.confirmedAt, isNull);
    });

    test('Confirmed factory sets all audit fields', () {
      final conf = AgreementPartyConfirmation.confirmed(
        partyRole: 'Project Owner',
        partyName: 'John Doe',
        revision: 2,
      );
      expect(conf.isConfirmed, isTrue);
      expect(conf.confirmedRevision, equals(2));
      expect(conf.partyName, equals('John Doe'));
      expect(conf.confirmedAt, isNotNull);
    });

    test('JSON serialization roundtrip', () {
      final conf = AgreementPartyConfirmation.confirmed(
        partyRole: 'Contractor',
        partyName: 'Jane Smith',
        revision: 3,
      );
      final json = conf.toJson();
      final restored = AgreementPartyConfirmation.fromJson(json);
      expect(restored.isConfirmed, isTrue);
      expect(restored.confirmedRevision, equals(3));
      expect(restored.partyName, equals('Jane Smith'));
    });
  });

  group('AiAgreementSummary Domain Tests', () {
    test('AiAgreementSummary model holds localized explanations and clauses', () {
      const summary = AiAgreementSummary(
        agreementRevision: 1,
        language: 'ta',
        overview: 'ஒப்பந்த சுருக்கம்',
        clauses: [
          AiContractClauseItem(
            clauseId: 'c_01',
            title: 'முக்கிய விதிமுறை',
            plainSummary: 'எளிய சுருக்கம்',
            ownerProtectionNote: 'உரிமையாளர் பாதுகாப்பு',
            requiresAttention: false,
          ),
        ],
        preSignChecklist: [
          'வங்கி காப்பீடு சரிபார்க்கப்பட்டது',
          'வேலை அட்டவணை அங்கீகரிக்கப்பட்டது',
        ],
      );

      expect(summary.language, equals('ta'));
      expect(summary.clauses.length, equals(1));
      expect(summary.preSignChecklist.length, equals(2));

      final json = summary.toJson();
      final restored = AiAgreementSummary.fromJson(json);
      expect(restored.agreementRevision, equals(1));
      expect(restored.language, equals('ta'));
      expect(restored.overview, equals('ஒப்பந்த சுருக்கம்'));
      expect(restored.preSignChecklist.length, equals(2));
    });
  });
}
