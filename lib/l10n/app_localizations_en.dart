// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BuildZync';

  @override
  String get languageSelectionBadge => 'Language';

  @override
  String get preferredLanguageEyebrow => 'PREFERRED LANGUAGE';

  @override
  String get selectYourLanguageTitle => 'Select Your Language';

  @override
  String get selectYourLanguageSubtitle =>
      'Choose how BuildZync communicates across tenders, milestones, and site approvals.';

  @override
  String get continueButton => 'Continue';

  @override
  String get backTooltip => 'Back';

  @override
  String get changeLanguageTooltip => 'Change language';

  @override
  String get ownerPortalBadge => 'Owner Portal';

  @override
  String get welcomeHeroImageLabel => 'Construction team collaborating on site';

  @override
  String get welcomeWorkspaceSubtitle => 'Project Owner Mobile Workspace';

  @override
  String get welcomeHeroHeadingPrimary => 'Plan. Build.';

  @override
  String get welcomeHeroHeadingAccent => 'Stay in control.';

  @override
  String get welcomeDescription =>
      'Find contractors and manage your construction journey in one place.';

  @override
  String get welcomeExploreContractorsButton => 'Explore Contractors';

  @override
  String get welcomeGetStartedButton => 'Get Started (Sign In / Register)';

  @override
  String get welcomeContinueAsGuestButton => 'Continue as Guest';

  @override
  String get welcomeNewToBuildZync => 'New to BuildZync?';

  @override
  String get welcomeCreateAccountLink => 'Create an account';

  @override
  String get myProjectsGuestTitle => 'Sign In to View Your Projects';

  @override
  String get myProjectsGuestDescription =>
      'Project workspaces, milestones, financial claims, and approved variations are private to registered project owners.';

  @override
  String get myProjectsGuestSignInButton => 'Sign In to Your Account';

  @override
  String get myProjectsGuestCreateAccountButton => 'Create a Free Account';

  @override
  String get myProjectsGuestBrowseDirectoryButton =>
      'Browse Public Contractor Directory';

  @override
  String get myProjectsEyebrow => 'PORTFOLIO DASHBOARD';

  @override
  String get myProjectsTitle => 'My Projects';

  @override
  String get myProjectsNewProjectButton => 'New Project';

  @override
  String myProjectsTabActive(int count) {
    return 'Active ($count)';
  }

  @override
  String myProjectsTabDirectRequests(int count) {
    return 'Direct Requests ($count)';
  }

  @override
  String myProjectsTabTendering(int count) {
    return 'Tendering ($count)';
  }

  @override
  String myProjectsTabDrafts(int count) {
    return 'Drafts ($count)';
  }

  @override
  String myProjectsTabDone(int count) {
    return 'Done ($count)';
  }

  @override
  String get myProjectsActiveEmptyTitle => 'No Active Projects';

  @override
  String get myProjectsActiveEmptyDescription =>
      'Projects move here once a quotation agreement is activated.';

  @override
  String get myProjectsStartDraftButton => 'Start Draft';

  @override
  String get myProjectsDirectRequestsEmptyTitle => 'No Direct Requests';

  @override
  String get myProjectsDirectRequestsEmptyDescription =>
      'No direct contractor quote requests pending.';

  @override
  String get myProjectsTenderingEmptyTitle => 'No Projects Found';

  @override
  String get myProjectsTenderingEmptyDescription =>
      'No projects currently in open tendering.';

  @override
  String get myProjectsBrowseDirectoryButton => 'Browse Directory';

  @override
  String get myProjectsDraftsEmptyTitle => 'No Saved Drafts';

  @override
  String get myProjectsDraftsEmptyDescription =>
      'No draft projects saved. Start your project with AI scope assistance.';

  @override
  String get myProjectsDraftsErrorTitle => 'Could Not Load Drafts';

  @override
  String get myProjectsDraftsErrorFallback =>
      'Unable to load your saved drafts right now.';

  @override
  String get myProjectsRetryButton => 'Retry';

  @override
  String get myProjectsDoneEmptyTitle => 'No Completed Projects';

  @override
  String get myProjectsDoneEmptyDescription =>
      'No completed or handed over projects.';

  @override
  String myProjectsLocationWithDefaultType(String location) {
    return '$location · Villa';
  }

  @override
  String get myProjectsOpenWorkspaceAction => 'Open Workspace';

  @override
  String get myProjectsUntitledDraft => 'Untitled Draft Project';

  @override
  String myProjectsDraftBudgetDuration(String budget, int months) {
    return 'Target Budget: $budget · Duration: $months Mos';
  }

  @override
  String myProjectsEstimatedBudget(String budget) {
    return 'Est: $budget';
  }

  @override
  String get myProjectsEditAction => 'Edit';

  @override
  String get myProjectsContinueSetupAction => 'Continue Setup';

  @override
  String get myProjectsDeleteDraftAction => 'Delete';

  @override
  String get myProjectsDeleteDraftTitle => 'Delete this draft?';

  @override
  String get myProjectsDeleteDraftMessage =>
      'This draft project will be permanently deleted. You can\'t undo this action.';

  @override
  String get myProjectsDeleteDraftSuccess => 'Draft project deleted';

  @override
  String get myProjectsDeleteDraftFailed =>
      'Could not delete this draft. Please try again.';

  @override
  String get myProjectsStatusActive => 'Active';

  @override
  String get myProjectsStatusHandover => 'Handover';

  @override
  String get myProjectsStatusTender => 'Tender';

  @override
  String get myProjectsStatusAgreementPending => 'Agreement Pending';

  @override
  String get myProjectsStatusCompleted => 'Completed';

  @override
  String get myProjectsStatusDraft => 'Draft';

  @override
  String get projectStepBasicScope => '1. Basic & Scope';

  @override
  String get projectStepBudgetTime => '2. Budget & Time';

  @override
  String get projectStepReadiness => '3. Readiness';

  @override
  String get projectCreateTitle => 'Create Project';

  @override
  String get projectEditTitle => 'Edit Project';

  @override
  String get projectSaveDraftAction => 'Save Draft';

  @override
  String get projectSavingDraftAction => 'Saving...';

  @override
  String get projectUnsavedDialogTitle => 'Unsaved Changes';

  @override
  String get projectUnsavedDialogContent =>
      'You have unsaved changes in this project draft. Do you want to save before leaving?';

  @override
  String get projectDiscardAction => 'Discard';

  @override
  String get projectSaveAndExitAction => 'Save & Exit';

  @override
  String get projectDraftSaveSuccess => 'Project draft saved successfully';

  @override
  String get projectDraftSaveFailed => 'Failed to save project draft';

  @override
  String get projectFieldTitle => 'Project Title *';

  @override
  String get projectFieldTitleHint =>
      'e.g. Modern Two-Storey Residence Colombo 07';

  @override
  String get projectValidationTitleRequired => 'Please enter a project title';

  @override
  String get projectValidationTitleLength =>
      'Title must be at least 5 characters';

  @override
  String get projectFieldDistrict => 'District *';

  @override
  String get projectFieldSize => 'Est. Size (sq ft)';

  @override
  String get projectFieldSizeHint => 'e.g. 2800';

  @override
  String get projectFieldDetailedLocation =>
      'Detailed Site Location / Plot Address';

  @override
  String get projectFieldDetailedLocationHint =>
      'e.g. No. 42 Ward Place, Colombo 07';

  @override
  String get projectFieldBuildingType => 'Building Typology';

  @override
  String get projectBuildingTypeResidentialTwoStorey =>
      'Residential (Two-Storey Villa)';

  @override
  String get projectBuildingTypeResidentialSingleStorey =>
      'Residential (Single-Storey)';

  @override
  String get projectBuildingTypeResidentialApartment =>
      'Residential (Multi-Storey Apartment)';

  @override
  String get projectBuildingTypeCommercialMixed => 'Commercial / Mixed Use';

  @override
  String get projectBuildingTypeRenovationExtension => 'Renovation & Extension';

  @override
  String get projectFieldFinishTier => 'Finish Quality Tier';

  @override
  String get projectFinishTierStandard => 'Standard Economy';

  @override
  String get projectFinishTierSemiLuxury => 'Semi-Luxury';

  @override
  String get projectFinishTierLuxury => 'Luxury High-End';

  @override
  String get projectFieldScopeLabel => 'Scope of Work / Key Requirements *';

  @override
  String get projectAiDraftScopeButton => 'AI Draft Scope';

  @override
  String get projectFieldScopeHint =>
      'Detail the construction requirements, foundation type, number of rooms, electrical/plumbing specs, and finishes...';

  @override
  String get projectValidationScopeRequired =>
      'Please describe the construction scope (min 10 characters)';

  @override
  String get projectFieldCoverPhoto => 'Project Cover Photo';

  @override
  String get projectChangePhotoButton => 'Change Photo';

  @override
  String get projectFieldDocuments => 'Supporting Documents & Plans';

  @override
  String get projectAddDocumentButton => 'Add Document';

  @override
  String get projectNoDocumentsMessage =>
      'No documents attached yet. You can attach architectural drawings (PDF), structural plans (DWG), or surveys.';

  @override
  String get projectContinueToFinanceAction => 'Continue to Finance';

  @override
  String get projectFinanceTitle => 'Project Budget';

  @override
  String get projectFieldTargetBudget => 'Owner Target Budget (LKR) *';

  @override
  String get projectFieldTargetBudgetHint => 'e.g. 18,500,000';

  @override
  String get projectValidationBudgetRequired => 'Please enter a target budget';

  @override
  String get projectValidationBudgetPositive =>
      'Please enter a valid positive budget amount';

  @override
  String projectFormattedBudgetPill(String formattedBudget) {
    return 'Formatted: $formattedBudget';
  }

  @override
  String get projectBudgetDiscloseTitle =>
      'Disclose Target Budget to Contractors';

  @override
  String get projectBudgetDiscloseSubtitle =>
      'When enabled, invited contractors see your target budget envelope to prepare aligned BOQ pricing.';

  @override
  String get projectFieldDuration => 'Expected Completion Duration';

  @override
  String projectDurationMonthsQuickChip(int months) {
    return '$months mo';
  }

  @override
  String projectDurationMonthsWithDate(String formattedDate) {
    return 'Months ($formattedDate)';
  }

  @override
  String get projectProjectedHandoverHeading => 'Projected Handover Target';

  @override
  String projectProjectedHandoverSummary(String formattedDate, int months) {
    return '$formattedDate (~$months months from start)';
  }

  @override
  String get projectBackToScopeAction => 'Back to Scope';

  @override
  String get projectReviewReadinessAction => 'Review Readiness';

  @override
  String get projectReadinessTitle => 'Draft Readiness';

  @override
  String get projectReadinessReadyBannerTitle =>
      'Draft Project Validated & Ready';

  @override
  String get projectReadinessReadyBannerDescription =>
      'All required scope, district, and financial parameters meet BuildZync tender standards.';

  @override
  String get projectReadinessIncompleteBannerTitle =>
      'Incomplete Draft Details';

  @override
  String get projectReadinessIncompleteBannerDescription =>
      'Please complete all required fields in Step 1 and Step 2 before sourcing contractors.';

  @override
  String get projectReadinessChecklistHeading => 'Tender Readiness Checklist';

  @override
  String get projectChecklistTitleDistrict => 'Project Title & District';

  @override
  String get projectChecklistMissingTitle => 'Missing Title';

  @override
  String get projectChecklistScope => 'Construction Scope of Work';

  @override
  String get projectChecklistScopeTooShort => 'Scope too short (min 10 chars)';

  @override
  String projectChecklistScopeReady(int charCount, String finishTier) {
    return '$charCount characters specified ($finishTier)';
  }

  @override
  String get projectChecklistBudget => 'Target Budget & Disclosure';

  @override
  String get projectChecklistBudgetMissing => 'Budget missing';

  @override
  String get projectChecklistBudgetDisclosed => 'Disclosed';

  @override
  String get projectChecklistBudgetUndisclosed => 'Undisclosed';

  @override
  String get projectChecklistDuration => 'Duration & Projected Handover';

  @override
  String projectChecklistDurationValue(int months, String date) {
    return '$months Months • Projected: $date';
  }

  @override
  String get projectChecklistDocuments => 'Supporting Documents & Drawings';

  @override
  String get projectChecklistDocumentsEmpty =>
      '0 documents (Optional but recommended)';

  @override
  String projectChecklistDocumentsAttached(int count) {
    return '$count files attached';
  }

  @override
  String get projectSummaryPreviewHeading => 'Draft Summary Preview';

  @override
  String get projectSummaryUntitled => 'Untitled Project Draft';

  @override
  String get projectSummaryEmptyScope => 'No scope description entered.';

  @override
  String get projectEditScopeAction => 'Edit Scope';

  @override
  String get projectEditBudgetAction => 'Edit Budget';

  @override
  String get projectSourcingGateHeading => 'Contractor sourcing';

  @override
  String get projectSourcingGateDescription =>
      'Launch competitive tendering to 2–3 verified CIDA contractors or dispatch a direct quotation request.';

  @override
  String get projectInviteContractorsTenderAction =>
      'Invite 2–3 Contractors (Tender)';

  @override
  String get projectSaveAndExitToMyProjectsAction =>
      'Save & Exit to My Projects';

  @override
  String get projectAiScopeModalTitle => 'AI Scope Writer';

  @override
  String get projectAiScopeModalSubtitle =>
      'Trilingual construction scope generator';

  @override
  String get projectAiScopeLanguageLabel => 'Voice & Input Language';

  @override
  String get projectAiScopeRequirementsLabel =>
      'Describe Requirements or Desired Features';

  @override
  String get projectAiScopeListening => 'Listening...';

  @override
  String get projectAiScopeVoiceDictate => 'Voice Dictate';

  @override
  String get projectAiScopeGenerateAction => 'Generate Structured Scope';

  @override
  String get projectAiScopeRegenerateAction => 'Regenerate Scope';

  @override
  String get projectAiScopePreviewTitle =>
      'Generated Scope Preview (CIDA Standard)';

  @override
  String get projectAiScopeApplyAction => 'Apply to Project Scope';

  @override
  String get projectAiBudgetSanityTitle => 'AI Budget Check';

  @override
  String projectAiBudgetSanityDescription(String district, String sqFt) {
    return 'Compare your target budget against regional residential construction indices in $district for $sqFt sq ft.';
  }

  @override
  String get projectAiBudgetSanityRunAction => 'Run Regional Sanity Check';

  @override
  String get projectAiBudgetSanityReanalyzeTooltip => 'Re-analyze';

  @override
  String get projectAiBudgetSanityWithinMarket =>
      'Within Regional Market Norms';

  @override
  String get projectAiBudgetSanityBelowMarket => 'Below Regional Baseline';

  @override
  String get projectAiBudgetSanityAboveMarket => 'Above Premium Range';

  @override
  String get projectAiBudgetSanityRegionalBenchmark => 'Regional Benchmark';

  @override
  String get projectAiBudgetSanityExpectedRange => 'Expected Range';

  @override
  String projectAiBudgetSanityBenchmarkPerSqFt(
    String minPrice,
    String maxPrice,
  ) {
    return 'LKR $minPrice–$maxPrice / sq ft';
  }

  @override
  String get projectAiBudgetSanityDisclaimer =>
      'Advisory cost benchmark only. Does not restrict or invalidate owner target budget.';

  @override
  String get projectAiBudgetSanityLoading =>
      'Analyzing regional CIDA construction indices...';

  @override
  String get projectAiBudgetSanityUnavailable => 'Benchmark Unavailable';

  @override
  String projectAiBudgetSanityErrorPrefix(String error) {
    return 'Could not retrieve benchmark data: $error';
  }

  @override
  String get projectAiBudgetSanityRetryAction => 'Retry Analysis';

  @override
  String get workspaceTitle => 'Project Workspace';

  @override
  String get workspaceActiveTitle => 'Active Workspace';

  @override
  String get workspaceErrorTitle => 'Workspace Error';

  @override
  String get workspaceProjectNotAvailable => 'Project Not Available';

  @override
  String get workspaceLoadingMessage => 'Loading project workspace...';

  @override
  String get workspaceTabOverview => 'Overview';

  @override
  String get workspaceTabProgress => 'Progress';

  @override
  String get workspaceTabDocuments => 'Documents';

  @override
  String get workspaceTabFinance => 'Finance';

  @override
  String get workspaceTabActions => 'Actions';

  @override
  String get workspaceRetryAction => 'Try Again';

  @override
  String get workspaceNotificationCentreTooltip => 'Notification Centre';

  @override
  String get workspaceProjectInfoTooltip => 'Project Information';

  @override
  String get workspaceActionAcceptTask => 'Accept Task';

  @override
  String get workspaceActionFlagIssue => 'Flag Issue';

  @override
  String get workspaceActionReturnForCorrection => 'Return for Correction';

  @override
  String get workspaceStatusPublished => 'Published';

  @override
  String get workspaceStatusAwaitingPmReview => 'Awaiting PM Review';

  @override
  String get workspaceStatusReinspection => 'Reinspection';

  @override
  String get workspaceTermClaim => 'Claim';

  @override
  String get workspaceTermExternalPaymentProof => 'External Payment Proof';

  @override
  String get workspaceTermReceiptConfirmed => 'Receipt Confirmed';

  @override
  String get workspaceTermVariation => 'Variation';

  @override
  String get workspaceActionAcknowledgeHandover => 'Acknowledge Handover';

  @override
  String get tenderRoundBadgeAwarded => 'PROJECT ACTIVE · TENDER AWARDED';

  @override
  String get tenderRoundBadgeCancelled => 'TENDER CANCELLED';

  @override
  String get tenderRoundBadgeClosed => 'TENDER CLOSED';

  @override
  String get tenderRoundBadgeOpen => 'TENDER OPEN';

  @override
  String get tenderRoundNoticeAwarded =>
      'Project activated. This tender is closed; the awarded contractor is shown below.';

  @override
  String get tenderRoundNoticeCancelled =>
      'This tender was cancelled. Contractors can no longer respond.';

  @override
  String get tenderRoundNoticeClosed =>
      'This tender round is closed. Contractors can no longer respond.';

  @override
  String get tenderInvitationInvitedShort => 'PENDING';

  @override
  String get tenderInvitationInvited => 'Invited · Pending Response';

  @override
  String get tenderInvitationAcceptedShort => 'ACCEPTED';

  @override
  String get tenderInvitationAccepted => 'Accepted · Preparing Quotation';

  @override
  String get tenderInvitationSubmittedShort => 'SUBMITTED';

  @override
  String get tenderInvitationSubmitted => 'Quotation Submitted';

  @override
  String get tenderInvitationDeclinedShort => 'DECLINED';

  @override
  String get tenderInvitationDeclined => 'Declined';

  @override
  String get tenderInvitationCancelledShort => 'CANCELLED';

  @override
  String get tenderInvitationCancelled => 'Cancelled';

  @override
  String get tenderInvitationAwardedShort => 'AWARDED';

  @override
  String get tenderInvitationAwarded => 'Awarded · Project Active';

  @override
  String get tenderInvitationNotSelectedShort => 'NOT SELECTED';

  @override
  String get tenderInvitationNotSelected =>
      'Tender closed · Another contractor selected';

  @override
  String get tenderInvitationExpiredShort => 'EXPIRED';

  @override
  String get tenderInvitationExpired =>
      'Invitation expired · Response deadline passed';

  @override
  String get tenderInvitationUnknownShort => 'UNKNOWN';

  @override
  String get tenderInvitationUnknown => 'Status unavailable';
}
