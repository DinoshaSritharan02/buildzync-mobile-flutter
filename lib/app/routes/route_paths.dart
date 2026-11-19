/// Centralized route paths for BuildZync Project Owner App
abstract final class RoutePaths {
  // Pre-Active & Onboarding Routes (Dev5)
  static const String welcome = '/';
  static const String languageSelection = '/language-selection';
  static const String auth = '/auth';
  static const String myProjects = '/projects';
  static const String contractorDirectory = '/contractors';
  static const String contractorProfile = '/contractors/:contractorId';
  static const String tenderComposer = '/projects/:projectId/tenders/new';
  static const String quotationInbox = '/projects/:projectId/quotations';
  static const String agreementReview = '/agreements/:agreementId';

  // Active Project Workspace Routes (Dev6)
  static const String workspace = '/workspace/:projectId';
  static const String workspaceOverview = '/workspace/:projectId/overview';
  static const String workspaceProgress = '/workspace/:projectId/progress';
  static const String workspaceDocuments = '/workspace/:projectId/documents';
  static const String workspaceFinance = '/workspace/:projectId/finance';
  static const String workspaceActions = '/workspace/:projectId/actions';
}
