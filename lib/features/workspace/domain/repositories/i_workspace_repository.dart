
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../models/document_comment.dart';
import '../models/document_revision.dart';
import '../models/external_payment_record.dart';
import '../models/owner_finance_summary.dart';
import '../models/project_claim.dart';
import '../models/project_document.dart';
import '../models/published_evidence_revision.dart';
import '../models/published_revision_notification.dart';
import '../models/rectification_history_entry.dart';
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
    String? receiptDocumentName,
    String? receiptAssetPath,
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
}
