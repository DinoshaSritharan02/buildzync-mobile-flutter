import '../../domain/models/agreement_draft.dart';
import '../../domain/models/ai_agreement_explanation.dart';

/// Repository interface for Contract Agreement Review and Dual Confirmation.
/// Aligned with Shared API Contract v2.4 (Section 05 Agreements & Activation).
abstract class IAgreementRepository {
  /// Fetch a specific agreement by ID.
  Future<AgreementDraft?> getAgreementById(String agreementId);

  /// Fetch the active or draft agreement for a specific project.
  Future<AgreementDraft?> getAgreementByProject(String projectId);

  /// Formal quote selection & initial agreement generation.
  /// Binds the exact quotation version to the new agreement draft.
  Future<AgreementDraft> createOrGetAgreementForQuotation({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
  });

  /// Explicit Owner selection of an eligible quotation version to award the contract (Workflow T05).
  /// Validates:
  /// - exact submitted quotation version
  /// - project ID, tender ID, contractor ID
  /// - prevents duplicate/conflicting selections on an already-awarded or active project
  /// Returns the resulting AgreementDraft prepared for the selected quotation.
  Future<AgreementDraft> selectQuotationForAward({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
    required String contractorId,
    String? tenderId,
  });

  /// Authoritatively transitions a dual-confirmed agreement into ACTIVE project status.
  /// Enforces that both Owner and Contractor have confirmed the exact same revision.
  Future<AgreementDraft> activateAgreementAuthoritatively({
    required String agreementId,
  });

  /// Submit Project Owner's explicit confirmation for an exact agreement revision.
  /// Throws if [expectedRevision] does not match current agreement revision (stale guard).
  Future<AgreementDraft> confirmAgreementAsOwner({
    required String agreementId,
    required int expectedRevision,
    String? expectedFingerprint,
    String? expectedRowVersion,
  });

  /// AI 06 Agreement Explainer: retrieve plain-language summary and clause analysis.
  Future<AiAgreementSummary> getAiAgreementExplanation({
    required String agreementId,
    String language = 'en',
  });

  /// Owner requests amendment with mandatory reason.
  Future<AgreementDraft> returnForAmendment({
    required String agreementId,
    required String reason,
  });

  /// Owner revises and reissues the agreement (incrementing version & clearing prior signatures).
  Future<AgreementDraft> reviseAgreement({
    required String agreementId,
    required int agreedContractSumMinorUnits,
    String? amendmentReason,
  });

  /// Test-harness simulation: simulates Contractor confirming the agreement.
  /// Used for independent verification of dual confirmed and active unlock UX.
  Future<AgreementDraft> simulateContractorConfirmation({
    required String agreementId,
    required int revision,
  });

  /// Test-harness simulation: simulates agreement revision/amendment (e.g. v1 -> v2).
  /// Tests that prior Owner confirmations become stale and re-confirmation is required.
  Future<AgreementDraft> simulateAgreementRevision({
    required String agreementId,
    required String amendmentReason,
  });

  /// Owner cancels a pending award / agreement before activation.
  Future<AgreementDraft> cancelAgreement({
    required String agreementId,
    required String reason,
  });
}
