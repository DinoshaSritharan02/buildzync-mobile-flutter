/// API Endpoint definitions for BuildZync Mobile based on API Contract v2.4.
abstract final class ApiEndpoints {
  // Base API Version
  static const String apiVersion = '/v1';
  static const String defaultBaseUrl = 'http://localhost:5090';

  // Auth & Identity (Dev1)
  static const String authGoogleConfig = '$apiVersion/auth/google/config';
  static const String authGoogleAttempts = '$apiVersion/auth/google/attempts';
  static const String authGoogleExchange = '$apiVersion/auth/google/exchange';
  static const String authGoogleOnboarding = '$apiVersion/auth/google/onboarding/complete';
  static const String authSignIn = '$apiVersion/auth/sign-in';
  static const String authOwnerRegister = '$apiVersion/auth/owner/register';
  static const String authOwnerResendOtp = '$apiVersion/auth/owner/resend-otp';
  static const String authMfaVerify = '$apiVersion/auth/mfa/verify';
  static const String authRecoveryStart = '$apiVersion/auth/recovery/start';
  static const String authRecoveryVerify = '$apiVersion/auth/recovery/verify';
  static const String authRecoveryComplete = '$apiVersion/auth/recovery/complete';
  static const String authSessionRefresh = '$apiVersion/auth/session/refresh';
  static const String authSignOut = '$apiVersion/auth/sign-out';
  static const String me = '$apiVersion/me';
  static const String meSessions = '$apiVersion/me/sessions';
  static const String meChangePassword = '$apiVersion/me/change-password';
  static const String meDeactivateAccount = '$apiVersion/me/deactivate-account';

  // Owner Projects & Drafts (Dev1)
  static const String ownerProjects = '$apiVersion/owner/projects';
  static String ownerProject(String projectId) => '$apiVersion/owner/projects/$projectId';
  static String ownerProjectAttachments(String projectId) =>
      '$apiVersion/owner/projects/$projectId/attachments';
  static const String presignFileUpload = '$apiVersion/files/presign-upload';
  static String ownerProjectTenders(String projectId) => '$apiVersion/owner/projects/$projectId/tenders';
  static String ownerProjectBids(String projectId, String tenderId) =>
      '$apiVersion/owner/projects/$projectId/tenders/$tenderId/bids-comparison';

  // Pre-Award AI Services (Dev1)
  static const String ownerAiScopeDraft = '$apiVersion/owner/ai/scope-draft';
  static const String ownerAiBudgetSanity = '$apiVersion/owner/ai/budget-sanity';
  static String ownerAiCompareQuotations(String projectId) =>
      '$apiVersion/owner/projects/$projectId/ai/compare-quotations';
  static String ownerAiBoqRisks(String quotationId) =>
      '$apiVersion/owner/quotations/$quotationId/ai/boq-risks';

  // Quotations, BOQ & Clarifications (Dev1 - M2-08)
  static String ownerProjectQuotes(String projectId, String tenderId) =>
      '$apiVersion/owner/projects/$projectId/tenders/$tenderId/quotes';
  static String ownerQuotationDetail(String quotationId) =>
      '$apiVersion/owner/quotations/$quotationId';
  static String quotationBoqLines(String quotationId) =>
      '$apiVersion/quotations/$quotationId/boq-lines';
  static String tenderClarifications(String quotationId) =>
      '$apiVersion/tender-clarifications/$quotationId';
  static const String tenderClarificationPost = '$apiVersion/tender-clarifications';

  // Agreements & Activation (Dev1)
  static String agreementDetail(String agreementId) => '$apiVersion/agreements/$agreementId';
  static String ownerAgreementByProject(String projectId) => '$apiVersion/owner/projects/$projectId/agreement';
  static String ownerAwardQuote(String projectId) => '$apiVersion/owner/projects/$projectId/award-quote';
  static String ownerAgreementSign(String agreementId) => '$apiVersion/owner/agreements/$agreementId/sign';
  static String ownerAgreementAiExplain(String agreementId) => '$apiVersion/owner/agreements/$agreementId/ai/explain';
  static String ownerAgreementAmendmentRequest(String agreementId) =>
      '$apiVersion/owner/agreements/$agreementId/amendment-request';

  // Contractor Discovery & Saved Shortlists (Dev1 - M2-02 / M2-07)
  static const String contractorDirectory = '$apiVersion/public/contractors';
  static String contractorProfile(String contractorId) => '$apiVersion/public/contractors/$contractorId';
  static const String ownerSavedContractors = '$apiVersion/owner/saved-contractors';
  static String ownerSavedContractor(String id) => '$apiVersion/owner/saved-contractors/$id';

  // AI 01 Contractor Matchmaker (Dev1 - M2-11 / M2-07)
  static const String ownerAiContractorMatch = '$apiVersion/owner/ai/contractor-match';

  // Tender Addenda & Lifecycle (Dev1 - M2-03 / M2-07)
  static String ownerTenderAddenda(String tenderId) => '$apiVersion/owner/tenders/$tenderId/addenda';
  static String ownerTenderCancel(String tenderId) => '$apiVersion/owner/tenders/$tenderId/cancel';
  static String ownerInvitationCancel(String tenderId, String invitationId) =>
      '$apiVersion/owner/tenders/$tenderId/invitations/$invitationId/cancel';

  // Active Workspace Endpoints (Owner)
  static String ownerWorkspace(String projectId) => '$apiVersion/owner/projects/$projectId/workspace';
  static String workspaceOverview(String projectId) => '$apiVersion/owner/projects/$projectId/workspace/overview';
  static String workspaceProgress(String projectId) => '$apiVersion/owner/projects/$projectId/workspace/progress';
  static String ownerHandover(String projectId) => '$apiVersion/owner/projects/$projectId/handover';
  static String ownerHandoverEvents(String projectId) => '$apiVersion/owner/projects/$projectId/handover/events';
  static String ownerHandoverAcknowledge(String projectId) => '$apiVersion/owner/projects/$projectId/handover/acknowledge';
  static String ownerHandoverReturn(String projectId) => '$apiVersion/owner/projects/$projectId/handover/return-rectification';
  static String ownerReviews(String projectId) => '$apiVersion/owner/projects/$projectId/reviews';
  static String ownerNotifications([String? projectId]) =>
      projectId == null ? '$apiVersion/owner/notifications' : '$apiVersion/owner/projects/$projectId/notifications';
  static String ownerNotificationReadAll([String? projectId]) =>
      projectId == null ? '$apiVersion/owner/notifications/read-all' : '$apiVersion/owner/projects/$projectId/notifications/read-all';
  static String ownerDeepLinkResolve([String? projectId]) =>
      projectId == null ? '$apiVersion/owner/notifications/resolve-deep-link' : '$apiVersion/owner/projects/$projectId/notifications/resolve-deep-link';

  // Owner Task Quality Inspection (Dev2 / Dev6)
  static String flagTaskDefect(String projectId, String milestoneId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/milestones/$milestoneId/tasks/$taskId/flag-defect';
  static String acceptTask(String projectId, String milestoneId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/milestones/$milestoneId/tasks/$taskId/accept';
  static String ownerTaskAccept(String projectId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/tasks/$taskId/accept';
  static String ownerTaskFlagIssue(String projectId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/tasks/$taskId/flag-issue';
  static String ownerMilestoneAcceptQuality(String projectId, String milestoneId) =>
      '$apiVersion/owner/projects/$projectId/milestones/$milestoneId/accept-quality';
  static String ownerMilestoneRejectQuality(String projectId, String milestoneId) =>
      '$apiVersion/owner/projects/$projectId/milestones/$milestoneId/reject-quality';
  static String ownerMilestoneVisualPrecheck(String projectId, String milestoneId) =>
      '$apiVersion/owner/projects/$projectId/milestones/$milestoneId/ai/visual-precheck';
  static String ownerTaskRectificationHistory(String projectId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/tasks/$taskId/rectification-history';
  static String ownerTaskEvidenceRevisions(String projectId, String taskId) =>
      '$apiVersion/owner/projects/$projectId/tasks/$taskId/evidence-revisions';
  // Owner Revision & Quality Endpoints (Dev2 / Dev6)
  static String ownerRevisionNotifications(String projectId) =>
      '$apiVersion/owner/projects/$projectId/notifications/revisions';
  static String ownerRevisionNotificationRead(String projectId, String notificationId) =>
      '$apiVersion/owner/projects/$projectId/notifications/revisions/$notificationId/read';

  // Owner Tender Attachments & Direct Object Storage (Cloudflare R2)
  // Project Controls: Documents (Dev2 / Dev6 - M6-07)
  static String ownerDocuments(String projectId) =>
      '$apiVersion/owner/projects/$projectId/documents';
  static String ownerDocumentRevisions(String projectId, String documentId) =>
      '$apiVersion/owner/projects/$projectId/documents/$documentId/revision-history';
  static String ownerDocumentComments(String projectId, String documentId) =>
      '$apiVersion/owner/projects/$projectId/documents/$documentId/comments';
  static String ownerDocumentRevisionAcknowledge(String projectId, String documentId, String revisionId) =>
      '$apiVersion/owner/projects/$projectId/documents/$documentId/revisions/$revisionId/acknowledge';
  static String ownerDocumentRevisionDownload(String projectId, String documentId, String revisionId) =>
      '$apiVersion/owner/projects/$projectId/documents/$documentId/revisions/$revisionId/download';

  // Project Controls: Finance, Claims & Payments (Dev2 / Dev6 - M6-11)
  static String ownerClaimApprove(String projectId, String claimId) =>
      '$apiVersion/owner/projects/$projectId/claims/$claimId/approve';
  static String ownerClaimReject(String projectId, String claimId) =>
      '$apiVersion/owner/projects/$projectId/claims/$claimId/reject';
  static String ownerPayments(String projectId) =>
      '$apiVersion/owner/projects/$projectId/payments';
  static String ownerFinanceSummary(String projectId) =>
      '$apiVersion/owner/projects/$projectId/finance/summary';

  // Project Controls: Scope Variations (Dev2 / Dev6 - M6-14)
  static String ownerVariationDecide(String projectId, String variationId) =>
      '$apiVersion/owner/projects/$projectId/variations/$variationId/decide';
  static String ownerScopeChange(String projectId) =>
      '$apiVersion/owner/projects/$projectId/variations/scope-change';
  static String ownerVariationClarify(String projectId, String variationId) =>
      '$apiVersion/owner/projects/$projectId/variations/$variationId/clarify';
  static String ownerVariationWithdraw(String projectId, String variationId) =>
      '$apiVersion/owner/projects/$projectId/variations/$variationId/withdraw';

  // Project Controls: Decisions & Chat (Dev2 / Dev6 - M6-18)
  static String ownerDecisionSelect(String projectId, String decisionId) =>
      '$apiVersion/owner/projects/$projectId/decisions/$decisionId/select';
  static String ownerDecisionReject(String projectId, String decisionId) =>
      '$apiVersion/owner/projects/$projectId/decisions/$decisionId/reject';
  static String ownerDecisionMaterial(String projectId, String decisionId) =>
      '$apiVersion/owner/projects/$projectId/decisions/$decisionId/material-decision';
  static String ownerDecisionAdvanceRemittance(String projectId, String decisionId) =>
      '$apiVersion/owner/projects/$projectId/decisions/$decisionId/advance-remittance';
  static String ownerChatMessages(String projectId) =>
      '$apiVersion/owner/projects/$projectId/chat/messages';

  // Owner Tender Attachments & Direct Object Storage (Cloudflare R2)
  static const String fileStorageStatus = '$apiVersion/files/storage-status';
  static const String presignUpload = '$apiVersion/files/presign-upload';
  static String completeFileUpload(String fileAssetId) =>
      '$apiVersion/files/uploads/$fileAssetId/complete';
  static String fileDownloadUrl(String fileAssetId) =>
      '$apiVersion/files/$fileAssetId/download-url';

  // Mobile Self-Hosted In-App Update Check
  static const String mobileReleaseAndroid = '$apiVersion/public/mobile-release/android';
}
