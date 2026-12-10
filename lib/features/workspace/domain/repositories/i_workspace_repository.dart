import '../models/active_project_models.dart';
import '../models/document_comment.dart';
import '../models/document_revision.dart';
import '../models/external_payment_record.dart';
import '../models/owner_finance_summary.dart';
import '../models/project_claim.dart';
import '../models/project_document.dart';
import '../models/published_evidence_revision.dart';
import '../models/published_revision_notification.dart';
import '../models/rectification_history_entry.dart';
import '../models/project_variation.dart';
import '../models/app_notification_item.dart';
import '../models/owner_decision_item.dart';
import '../models/project_chat_message.dart';
import '../models/project_chat_thread.dart';
import '../models/digital_handover_package.dart';

/// Contract for Owner Active Project workspace data and inspection operations.
abstract class IWorkspaceRepository {
  Future<ActiveProjectModel> getActiveProject(String projectId);

  Future<List<ActiveMilestoneModel>> getMilestones(String projectId);

  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId);

  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId);

  /// Owner can inspect published milestone tasks only.
  Future<ActiveMilestoneModel> getMilestoneDetail(
    String projectId,
    String milestoneId,
  );

  /// Version guarded Owner acceptance of a published task.
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  });

  /// Version guarded task-linked issue flagging.
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  });

  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  });

  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  });

  /// Advisory AI Visual Pre-Check on published milestone evidence (POST /v1/owner/projects/{projectId}/milestones/{milestoneId}/ai/visual-precheck).
  Future<AiPhotoCheckModel> runMilestoneVisualPrecheck({
    required String projectId,
    required String milestoneId,
    String? stageHint,
    List<String>? photoAssetIds,
  });

  /// M5-10: Retrieve task-linked rectification history timeline entries.
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  });

  /// M5-10: Retrieve published evidence revision snapshots for photo comparison.
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  });

  /// M5-10: Retrieve published revision notifications for a project.
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(
    String projectId,
  );

  /// M5-10: Mark a published revision notification as read.
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  });

  /// M5-10: Reinspect a newly published task evidence revision.
  /// If accept == true, marks task accepted and closes defect.
  /// If accept == false, flags a further issue with mandatory note.
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  });

  /// M5-10 Test / Simulation Helper:
  /// Simulate PM publishing a new evidence revision.
  Future<void> simulatePmRepublishRevision({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required List<String> newPhotoUrls,
    required String rectificationSummary,
  });

  /// M5-10 Test / Simulation Helper:
  /// Simulate PM returning correction to supervisor for rework.
  Future<void> simulatePmReturnedCorrection({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required String returnReason,
  });

  /// M6-07: Retrieve published documents for a project, with optional category filtering.
  /// Unpublished PM draft documents must be excluded from Owner results.
  Future<List<ProjectDocument>> getProjectDocuments(
    String projectId, {
    String? category,
  });

  /// M6-07: Retrieve detailed metadata for a published document.
  Future<ProjectDocument> getDocumentDetail(
    String projectId,
    String documentId,
  );

  /// M6-07: Retrieve published revision history for a document.
  /// Prior revisions are labeled ('Superseded' or 'Withdrawn'). Unpublished draft revisions are hidden.
  Future<List<DocumentRevision>> getDocumentRevisions(
    String projectId,
    String documentId,
  );

  /// M6-07: Retrieve technical sheet comments for a document.
  Future<List<DocumentComment>> getDocumentComments(
    String projectId,
    String documentId,
  );

  /// M6-07: Submit a technical clarification sheet comment on a document.
  Future<DocumentComment> submitDocumentComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  });

  /// M6-07: Formally acknowledge a specific published document revision.
  /// Enforces exact-revision matching; throws [ConflictException] on stale/mismatched revision.
  Future<ProjectDocument> acknowledgeDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  });

  /// M6-07: Download a specific document revision to permitted storage.
  /// Validates download entitlement ([isDownloadPermitted]) and non-withdrawn status.
  /// Returns the canonical local file system path of the written file.
  Future<String> downloadDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  });

  /// M6-07 Test / Simulation Helper: Simulate PM publishing a new document revision.
  Future<void> simulatePmPublishNewRevision({
    required String projectId,
    required String documentId,
    required int newRevisionNumber,
    required String newVersionLabel,
    required String revisionNotes,
    bool requiresAcknowledgment = true,
  });

  /// M6-07 Test / Simulation Helper: Simulate PM withdrawing a published revision.
  Future<void> simulatePmWithdrawRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    required String reason,
  });

  /// M6-11: Retrieve Owner-visible Executive Financial Summary for a project.
  /// Computes baseline contract, approved variations, unforeseen contingencies,
  /// verified paid amounts, and in-transit payment records.
  Future<OwnerFinanceSummary> getFinanceSummary(String projectId);

  /// M6-11: Retrieve eligible submitted and processed milestone claims.
  /// Contractor-private draft claims are strictly excluded from Owner view.
  Future<List<ProjectClaim>> getProjectClaims(
    String projectId, {
    ClaimStatus? statusFilter,
  });

  /// M6-11: Retrieve granular milestone claim detail including 3-category cost breakdown.
  Future<ProjectClaim> getClaimDetail(
    String projectId,
    String claimId,
  );

  /// M6-11: Owner approves a submitted milestone claim.
  /// Guarded by optimistic concurrency [version].
  Future<ProjectClaim> approveClaim({
    required String projectId,
    required String claimId,
    required int version,
  });

  /// M6-11: Owner rejects a claim or requests clarification with mandatory reason.
  /// Guarded by optimistic concurrency [version]. Rejection reason cannot be empty.
  Future<ProjectClaim> rejectClaim({
    required String projectId,
    required String claimId,
    required int version,
    required String reason,
  });

  /// M6-11: Owner records external bank transfer proof for an approved claim.
  /// Security invariant: Recording payment sent does NOT increment verified paid totals.
  Future<ExternalPaymentRecord> recordExternalPaymentSent({
    required String projectId,
    required String claimId,
    required int amountSentCents,
    required String paymentMethod,
    required String referenceNumber,
    String? bankName,
    DateTime? paymentDate,
    String? receiptDocumentName,
    String? receiptAssetPath,
    String? slipFileAssetId,
    String? receiptMimeType,
  });

  /// M6-11: Retrieve payment history ledger for a project or specific claim.
  Future<List<ExternalPaymentRecord>> getPaymentHistory(
    String projectId, {
    String? claimId,
  });

  /// M6-11 Simulation Helper: Simulate Contractor PM verifying bank receipt.
  /// This operation updates verified paid totals in the financial ledger.
  Future<void> simulatePmVerifyBankPayment({
    required String projectId,
    required String paymentRecordId,
    required int verifiedAmountCents,
    String? receiptNumber,
  });

  /// M6-14: Retrieve published variations for a project with optional status filter.
  /// Contractor internal draft variations are strictly hidden from Owner queries.
  Future<List<ProjectVariation>> getProjectVariations(
    String projectId, {
    VariationStatus? statusFilter,
  });

  /// M6-14: Retrieve detailed metadata, assessment, and scope comparison for a variation.
  Future<ProjectVariation> getVariationDetail(
    String projectId,
    String variationId,
  );

  /// M6-14: Owner submits a formal scope change request (Form F14).
  /// Submitting a proposal never alters the active contract baseline or schedule.
  Future<ProjectVariation> submitScopeChangeRequest({
    required String projectId,
    required String title,
    required String workItem,
    required String description,
    required String reason,
    int? estimatedCostCents,
    int? estimatedDays,
    String? originalScope,
    String? proposedScope,
    String? supportingAttachmentName,
    String? supportingAttachmentPath,
  });

  /// M6-14: Owner formally approves a Contractor PM-assessed variation.
  /// Enforces exact-version matching; throws [ConflictException] on stale/mismatched version.
  /// Applies approved cost/schedule adjustments to active project contract baseline exactly once.
  Future<ProjectVariation> approveVariation({
    required String projectId,
    required String variationId,
    required int version,
  });

  /// M6-14: Owner formally rejects an assessed variation proposal with mandatory justification.
  /// Throws [ArgumentError] if reason is empty.
  /// Guarded by exact-version matching. Active contract baseline remains untouched.
  Future<ProjectVariation> rejectVariation({
    required String projectId,
    required String variationId,
    required int version,
    required String reason,
  });

  /// M6-14: Owner returns variation with clarification or revised expectation notes.
  /// Throws [ArgumentError] if clarification note is empty.
  /// Guarded by exact-version matching. Active contract baseline remains untouched.
  Future<ProjectVariation> requestVariationClarification({
    required String projectId,
    required String variationId,
    required int version,
    required String clarificationNote,
  });

  /// M6-14: Owner withdraws / cancels their own open variation request.
  /// Only owner-initiated variations in proposed/clarificationRequested status can be withdrawn.
  Future<ProjectVariation> withdrawVariationRequest({
    required String projectId,
    required String variationId,
    required int version,
  });

  /// M6-14: Computes the resulting contract impact projection for a project and subject variation.
  /// Accurately combines immutable baseline, previously approved variations, and proposed impact.
  Future<ContractImpactProjection> getContractImpactProjection(
    String projectId, {
    String? variationId,
  });

  /// M6-14 Simulation Helper: Simulate Contractor PM completing assessment for a variation.
  Future<void> simulatePmAssessVariation({
    required String projectId,
    required String variationId,
    required int costImpactCents,
    required int scheduleDays,
    required String contractorNotes,
    int? newVersion,
  });

  // ==========================================
  // M6-18: MATERIAL & FINISH DECISIONS (OWN-SCR-026 & 027)
  // ==========================================

  /// Retrieve all published material & finish decisions for a project.
  Future<List<OwnerDecisionItem>> getProjectDecisions(
    String projectId, {
    DecisionStatus? statusFilter,
  });

  /// Retrieve detail for a specific material or finish decision item.
  Future<OwnerDecisionItem> getDecisionDetail(
    String projectId,
    String decisionId,
  );

  /// Owner selects a curated finish option (exact version required).
  Future<OwnerDecisionItem> selectDecisionOption({
    required String projectId,
    required String decisionId,
    required int version,
    required String optionId,
    String? notes,
  });

  /// Owner rejects contractor-curated finish options with mandatory reason.
  Future<OwnerDecisionItem> rejectDecisionOptions({
    required String projectId,
    required String decisionId,
    required int version,
    required String reason,
  });

  /// Owner decides on a standard material specification (Approve or Reject).
  Future<OwnerDecisionItem> decideStandardMaterial({
    required String projectId,
    required String decisionId,
    required int version,
    required bool approve,
    String? notes,
    String? rejectionReason,
  });

  /// Owner records external bank payment sent for material advance.
  Future<OwnerDecisionItem> recordMaterialAdvancePaymentSent({
    required String projectId,
    required String decisionId,
    required int version,
    required int amountCents,
    required String referenceNumber,
    required DateTime dateSent,
    String? receiptName,
    String? note,
  });

  /// Simulation helper: PM verifies material advance payment.
  Future<void> simulatePmVerifyMaterialAdvancePayment({
    required String projectId,
    required String decisionId,
    required int verifiedAmountCents,
    String? receiptNumber,
  });

  /// Simulation helper: PM publishes revised options set (increments version).
  Future<void> simulatePmPublishRevisedDecision({
    required String projectId,
    required String decisionId,
    required List<DecisionOption> newOptions,
    required int newVersion,
  });

  // ==========================================
  // M6-18: PROJECT CHAT & MESSAGING (OWN-SCR-030)
  // ==========================================

  /// Retrieve the Owner–PM conversation thread for an active project.
  Future<ProjectChatThread> getProjectChatThread(String projectId);

  /// Retrieve paginated messages for a project chat thread.
  Future<List<ProjectChatMessage>> getChatMessages(
    String projectId,
    String threadId, {
    int limit = 50,
    String? beforeMessageId,
  });

  /// Send a message within the project thread. Enforces agreement confirmation.
  Future<ProjectChatMessage> sendChatMessage({
    required String projectId,
    required String threadId,
    required String text,
    String? idempotencyKey,
    List<MessageAttachment>? attachments,
  });

  /// Phase-2 Trilingual AI: Request translation for an existing message.
  Future<String> translateChatMessage({
    required String projectId,
    required String threadId,
    required String messageId,
    required String targetLanguage,
  });

  /// Phase-2 Trilingual AI: Polish/translate draft text into polite English for Contractor.
  Future<String> polishDraftForContractor({
    required String projectId,
    required String draftText,
    required String sourceLanguage,
  });

  // ==========================================
  // M6-18: NOTIFICATION CENTRE & SECURE DEEP LINKS (OWN-SCR-032)
  // ==========================================

  /// Retrieve notifications with optional project and unread filter.
  Future<List<AppNotificationItem>> getNotifications({
    String? projectId,
    bool unreadOnly = false,
  });

  /// Mark a single notification as read.
  Future<void> markNotificationRead(String notificationId);

  /// Mark all notifications as read.
  Future<void> markAllNotificationsRead({String? projectId});

  /// Validate deep link against project membership and target authorization.
  Future<DeepLinkResolutionResult> validateAndResolveDeepLink({
    required String currentProjectId,
    required AppNotificationItem notification,
  });

  // ==========================================
  // M8-03: DIGITAL HANDOVER & CONTRACTOR REVIEW (OWN-SCR-031)
  // Canonical API v2.4 Endpoints:
  // - GET  /v1/projects/{projectId}/handover
  // - POST /v1/owner/projects/{projectId}/handover/{handoverId}/respond
  // - POST /v1/owner/projects/{projectId}/review
  // - GET  /v1/projects/{projectId}/review
  // - GET  /v1/projects/{projectId}/status-history
  // ==========================================

  /// Retrieve the published digital handover package for a project (GET /v1/projects/{projectId}/handover).
  /// Throws ForbiddenException if user is not authorized for this project or package is unpublished draft.
  /// Throws NotFoundException if no handover package exists.
  Future<DigitalHandoverPackage> getDigitalHandoverPackage(String projectId);

  /// Retrieve immutable handover and closeout event history for a project (GET /v1/projects/{projectId}/status-history).
  Future<List<HandoverHistoryEvent>> getHandoverHistory(String projectId);

  /// Owner acknowledges the published handover package (POST /v1/owner/projects/{projectId}/handover/{handoverId}/respond).
  /// Request body: HandoverResponseRequest { decision: 'Acknowledge' }.
  /// Requires exact version matching (optimistic concurrency guard).
  /// Enforces that all required checklist items are complete and all required documents are present.
  /// Returns the updated package.
  Future<DigitalHandoverPackage> acknowledgeHandoverPackage({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    String? idempotencyKey,
  });

  /// Owner returns the published handover package for rectification (POST /v1/owner/projects/{projectId}/handover/{handoverId}/respond).
  /// Request body: HandoverResponseRequest { decision: 'Return', returnReason: reason }.
  /// Requires exact version and a mandatory non-empty reason.
  /// Returns the updated package in returnedForCompletion state.
  Future<DigitalHandoverPackage> returnHandoverForRectification({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    required String reason,
    String? idempotencyKey,
  });

  /// Submit Contractor Review (OWN-UC-041 / Form F15) (POST /v1/owner/projects/{projectId}/review).
  /// Request body: ReviewCreateRequest { overall, punctuality, quality, budget, text }.
  /// Returns updated package with recorded review (pending platform verification).
  Future<DigitalHandoverPackage> submitContractorReview({
    required String projectId,
    required String packageId,
    required int overallRating,
    int? punctualityRating,
    int? qualityRating,
    int? budgetRating,
    required String reviewComment,
  });

  /// Simulation helper for Dev4 PM republication:
  /// Simulates Contractor PM addressing returns and publishing a new revised version (e.g. v1 -> v2).
  Future<void> simulatePmPublishRevisedHandover({
    required String projectId,
    required String packageId,
    required int newVersion,
    required List<HandoverChecklistItem> revisedChecklist,
    String? publicationNote,
  });

  /// Simulation helper for Dev2 authoritative completion:
  /// Simulates backend completion gates passing after Owner acknowledgment.
  Future<void> simulateBackendCompleteProject({
    required String projectId,
    required String packageId,
  });

  /// Lists pending contractor-originated project invitations addressed to this Owner.
  Future<List<OwnerProjectInviteModel>> getOwnerProjectInvites();

  /// Accepts a contractor-originated project invitation and connects it to the Owner workspace.
  Future<String> acceptOwnerProjectInvite(String inviteId);

  /// Claims a contractor-originated project using its Join Code (e.g. BZ-XXXXXX).
  Future<String> claimOwnerProjectByCode(String inviteCode);

  /// Declines a pending contractor-originated project invitation.
  Future<void> declineOwnerProjectInvite(String inviteId, {String? reason});
}
