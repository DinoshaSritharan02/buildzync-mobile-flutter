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
}
