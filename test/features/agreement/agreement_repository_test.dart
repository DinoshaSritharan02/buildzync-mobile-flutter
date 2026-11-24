import 'package:buildzync_mobile_flutter/features/agreement/data/repositories/fake_agreement_repository.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeAgreementRepository Functional Tests', () {
    late FakeAgreementRepository repository;

    setUp(() {
      repository = FakeAgreementRepository(seedInitialData: true);
    });

    test('Loads pre-seeded Colombo Villa agreement', () async {
      final agreement = await repository.getAgreementById('agr_colombo_villa_01');
      expect(agreement, isNotNull);
      expect(agreement!.id, equals('agr_colombo_villa_01'));
      expect(agreement.projectId, equals('draft_colombo_villa_01'));
      expect(agreement.contractorName, equals('PrimeBuild Construction Ltd'));
      expect(agreement.revision, equals(1));
      expect(agreement.clauses.length, equals(5));
      expect(agreement.documents.length, equals(3));
      expect(agreement.isOwnerConfirmed, isFalse);
      expect(agreement.isContractorConfirmed, isFalse);
    });

    test('getAgreementByProject finds agreement by project ID', () async {
      final agreement =
          await repository.getAgreementByProject('draft_colombo_villa_01');
      expect(agreement, isNotNull);
      expect(agreement!.id, equals('agr_colombo_villa_01'));

      final notFound = await repository.getAgreementByProject('non_existent');
      expect(notFound, isNull);
    });

    test('createOrGetAgreementForQuotation binds exact quotation version', () async {
      final created = await repository.createOrGetAgreementForQuotation(
        projectId: 'proj_new_kandy',
        quotationId: 'q_kandy_02',
        quotationVersion: 2,
      );

      expect(created, isNotNull);
      expect(created.projectId, equals('proj_new_kandy'));
      expect(created.selectedQuotationId, equals('q_kandy_02'));
      expect(created.selectedQuotationVersion, equals(2));
      expect(created.revision, equals(1));
      expect(created.isOwnerConfirmed, isFalse);
    });

    test('confirmAgreementAsOwner successfully confirms when revision matches', () async {
      final confirmed = await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 1,
      );

      expect(confirmed.isOwnerConfirmed, isTrue);
      expect(confirmed.ownerConfirmation.confirmedRevision, equals(1));
      expect(confirmed.ownerConfirmation.partyName, equals('You (Owner)'));
      expect(confirmed.status, equals(AgreementStatus.ownerConfirmed));
    });

    test('confirmAgreementAsOwner throws StateError on stale revision mismatch', () async {
      expect(
        () => repository.confirmAgreementAsOwner(
          agreementId: 'agr_colombo_villa_01',
          expectedRevision: 99, // Mismatched revision
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('Dual confirmation activates agreement when both parties confirm current revision', () async {
      // Step 1: Owner confirms revision 1
      await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 1,
      );

      // Step 2: Contractor confirms revision 1
      final dualConfirmed = await repository.simulateContractorConfirmation(
        agreementId: 'agr_colombo_villa_01',
        revision: 1,
      );

      expect(dualConfirmed.isOwnerConfirmed, isTrue);
      expect(dualConfirmed.isContractorConfirmed, isTrue);
      expect(dualConfirmed.isDualConfirmed, isTrue);
      expect(dualConfirmed.status, equals(AgreementStatus.dualConfirmed));
    });

    test('Revision increment requires Owner re-confirmation (M3-05 Guard)', () async {
      // Step 1: Owner confirms v1
      final v1 = await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 1,
      );
      expect(v1.isOwnerConfirmed, isTrue);

      // Step 2: Agreement revised to v2
      final v2 = await repository.simulateAgreementRevision(
        agreementId: 'agr_colombo_villa_01',
        amendmentReason: 'Foundation depth increased by structural engineer',
      );

      expect(v2.revision, equals(2));
      expect(v2.status, equals(AgreementStatus.draft));
      expect(v2.amendmentReason, contains('Foundation depth'));

      // Crucial: Prior confirmation is now STALE!
      expect(v2.isOwnerConfirmed, isFalse);
      expect(v2.isStaleOwnerConfirmation, isTrue);
      expect(v2.isDualConfirmed, isFalse);

      // Step 3: Attempting to confirm with old revision (1) throws error
      expect(
        () => repository.confirmAgreementAsOwner(
          agreementId: 'agr_colombo_villa_01',
          expectedRevision: 1,
        ),
        throwsA(isA<StateError>()),
      );

      // Step 4: Re-confirming with new revision (2) succeeds
      final v2Confirmed = await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 2,
      );
      expect(v2Confirmed.isOwnerConfirmed, isTrue);
      expect(v2Confirmed.isStaleOwnerConfirmation, isFalse);
    });

    test('AI 06 Agreement Explainer generates localized summaries for EN, SI, TA', () async {
      final enSummary = await repository.getAiAgreementExplanation(
        agreementId: 'agr_colombo_villa_01',
        language: 'en',
      );
      expect(enSummary.language, equals('en'));
      expect(enSummary.overview, contains('Standard Building Agreement'));
      expect(enSummary.clauses.isNotEmpty, isTrue);
      expect(enSummary.preSignChecklist.isNotEmpty, isTrue);

      final siSummary = await repository.getAiAgreementExplanation(
        agreementId: 'agr_colombo_villa_01',
        language: 'si',
      );
      expect(siSummary.language, equals('si'));
      expect(siSummary.clauses.first.ownerProtectionNote, contains('වැළැක්වේ'));

      final taSummary = await repository.getAiAgreementExplanation(
        agreementId: 'agr_colombo_villa_01',
        language: 'ta',
      );
      expect(taSummary.language, equals('ta'));
      expect(taSummary.clauses.first.ownerProtectionNote, contains('ஒப்பந்ததாரர்'));
    });

    test('selectQuotationForAward validates inputs and binds exact quotation version', () async {
      // Empty projectId throws ArgumentError
      expect(
        () => repository.selectQuotationForAward(
          projectId: '',
          quotationId: 'q_valid_01',
          quotationVersion: 1,
          contractorId: 'c_01',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Empty quotationId throws ArgumentError
      expect(
        () => repository.selectQuotationForAward(
          projectId: 'p_valid_01',
          quotationId: '',
          quotationVersion: 1,
          contractorId: 'c_01',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Invalid version throws ArgumentError
      expect(
        () => repository.selectQuotationForAward(
          projectId: 'p_valid_01',
          quotationId: 'q_valid_01',
          quotationVersion: 0,
          contractorId: 'c_01',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Valid award creates agreement with exact version
      final draft = await repository.selectQuotationForAward(
        projectId: 'proj_award_test_01',
        quotationId: 'quote_exact_v3',
        quotationVersion: 3,
        contractorId: 'contractor_award_01',
        tenderId: 'tender_award_01',
      );

      expect(draft.selectedQuotationId, equals('quote_exact_v3'));
      expect(draft.selectedQuotationVersion, equals(3));
      expect(draft.projectId, equals('proj_award_test_01'));
      expect(draft.revision, equals(1));
      expect(draft.status, equals(AgreementStatus.draft));
    });

    test('selectQuotationForAward prevents conflicting award on active or dual-confirmed project', () async {
      // Setup project with dual confirmation
      await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 1,
      );
      await repository.simulateContractorConfirmation(
        agreementId: 'agr_colombo_villa_01',
        revision: 1,
      );

      // Selecting a conflicting quotation on this dual-confirmed project must throw StateError
      expect(
        () => repository.selectQuotationForAward(
          projectId: 'draft_colombo_villa_01',
          quotationId: 'conflicting_quote_99',
          quotationVersion: 1,
          contractorId: 'another_contractor',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('activateAgreementAuthoritatively enforces dual confirmation before activation', () async {
      // Step 1: Trying to authoritatively activate when unconfirmed throws StateError
      expect(
        () => repository.activateAgreementAuthoritatively(
          agreementId: 'agr_colombo_villa_01',
        ),
        throwsA(isA<StateError>()),
      );

      // Step 2: Owner confirms, but contractor has not -> Still throws StateError
      await repository.confirmAgreementAsOwner(
        agreementId: 'agr_colombo_villa_01',
        expectedRevision: 1,
      );
      expect(
        () => repository.activateAgreementAuthoritatively(
          agreementId: 'agr_colombo_villa_01',
        ),
        throwsA(isA<StateError>()),
      );

      // Step 3: Contractor also confirms identical revision
      await repository.simulateContractorConfirmation(
        agreementId: 'agr_colombo_villa_01',
        revision: 1,
      );

      // Step 4: Now authoritative activation succeeds
      final activated = await repository.activateAgreementAuthoritatively(
        agreementId: 'agr_colombo_villa_01',
      );

      expect(activated.status, equals(AgreementStatus.active));
      expect(activated.isDualConfirmed, isTrue);
      expect(activated.isAuthoritativelyActive, isTrue);
    });
  });
}
