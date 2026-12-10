/// Centralized route paths for BuildZync Project Owner App
abstract final class RoutePaths {
  // Pre-Active & Onboarding Routes (Dev5)
  static const String splash = '/splash';
  static const String start = '/start';
  static const String welcome = '/';
  static const String welcomeAlias = '/welcome';
  static const String home = '/home';
  static const String languageSelection = '/language-selection';
  static const String languageAlias = '/language';
  static const String auth = '/auth';
  static const String onboarding = '/onboarding';
  static const String profile = '/profile';
  static const String account = '/account';
  static const String myProjects = '/projects';
  static const String myProjectsAlias = '/my-projects';
  static const String contractorDirectory = '/contractors';
  static const String exploreAlias = '/explore';
  static const String contractorProfile = '/contractors/:contractorId';
  static const String contractorProfileAlias = '/contractor/:contractorId';
  static const String directContractorIntake = '/contractors/:contractorId/direct-intake';
  static const String directContractorIntakeAlias = '/contractor/:contractorId/direct-intake';

  // Project Intake & Draft Wizard Routes (Dev5 - M2-06 / OWN-SCR-010 to 012)
  static const String projectIntakeBasic = '/project/:projectId/create/basic';
  static const String projectIntakeFinance = '/project/:projectId/create/finance';
  static const String projectDraftReadiness = '/project/:projectId/draft-readiness';

  // Tender Composer & Tracking Routes (Dev5 - M2-07 / OWN-SCR-013 & OWN-SCR-014)
  static const String tenderComposer = '/project/:projectId/tenders/composer';
  static const String tenderComposerAlias = '/projects/:projectId/tenders/new';
  static const String tenderTracking = '/project/:projectId/tenders';
  static const String tenderTrackingAlias = '/project/:projectId/tenders/tracking';

  // Quotation Inbox & Comparison Routes (Dev5 - M2-08 / OWN-SCR-015 & OWN-SCR-016)
  static const String quotationInbox = '/project/:projectId/tenders/quotes';
  static const String quotationInboxAlias = '/projects/:projectId/quotations';
  static const String quotationDetail = '/project/:projectId/tenders/quotes/:quoteId';
  static const String quotationDetailAlias = '/projects/:projectId/quotations/:quoteId';
  static const String agreementReview = '/agreements/:agreementId';

  // Contract Agreement Review & Dual Confirmation Routes (Dev5 - M3-05 / OWN-SCR-017)
  static const String agreementSelect = '/project/:projectId/agreement/select/:quoteId';
  static const String agreementSelectAlias = '/projects/:projectId/agreement/select/:quoteId';
  static const String agreementDirect = '/project/:projectId/agreement/direct';
  static const String agreementDirectAlias = '/projects/:projectId/agreement/direct';
  static const String agreementReviewByProject = '/project/:projectId/agreement/review';
  static const String agreementReviewByProjectAlias = '/projects/:projectId/agreement/review';

  // Active Project Workspace Routes (Dev6)
  static const String workspace = '/workspace/:projectId';
  static const String workspaceOverview = '/workspace/:projectId/overview';
  static const String workspaceProgress = '/workspace/:projectId/progress';
  static const String workspaceDocuments = '/workspace/:projectId/documents';
  static const String workspaceFinance = '/workspace/:projectId/finance';
  static const String workspaceActions = '/workspace/:projectId/actions';
  static const String workspaceHandover = '/workspace/:projectId/actions/handover';
  static const String projectHandoverAlias = '/project/:projectId/actions/handover';
}
