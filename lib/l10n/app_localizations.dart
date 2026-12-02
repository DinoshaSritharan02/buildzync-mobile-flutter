import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_si.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('si'),
    Locale('ta'),
  ];

  /// Application display title
  ///
  /// In en, this message translates to:
  /// **'BuildZync'**
  String get appTitle;

  /// Top header pill label on the Language Selection screen
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSelectionBadge;

  /// Uppercase eyebrow label above the Language Selection heading
  ///
  /// In en, this message translates to:
  /// **'PREFERRED LANGUAGE'**
  String get preferredLanguageEyebrow;

  /// Main heading on the Language Selection screen
  ///
  /// In en, this message translates to:
  /// **'Select Your Language'**
  String get selectYourLanguageTitle;

  /// Subtitle explaining language selection on the Language Selection screen
  ///
  /// In en, this message translates to:
  /// **'Choose how BuildZync communicates across tenders, milestones, and site approvals.'**
  String get selectYourLanguageSubtitle;

  /// Primary continue button label on the Language Selection screen
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// Tooltip for the back navigation icon button
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backTooltip;

  /// Tooltip and accessibility label for the Welcome Screen language selector button
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguageTooltip;

  /// Top header badge label identifying the Project Owner portal
  ///
  /// In en, this message translates to:
  /// **'Owner Portal'**
  String get ownerPortalBadge;

  /// Accessibility label for the hero team photograph on the Welcome Screen
  ///
  /// In en, this message translates to:
  /// **'Construction team collaborating on site'**
  String get welcomeHeroImageLabel;

  /// Subtitle beside the BUILDZYNC brand label on the Welcome Screen
  ///
  /// In en, this message translates to:
  /// **'Project Owner Mobile Workspace'**
  String get welcomeWorkspaceSubtitle;

  /// First two lines of the main Welcome Screen hero heading
  ///
  /// In en, this message translates to:
  /// **'Plan. Build.'**
  String get welcomeHeroHeadingPrimary;

  /// Highlighted final phrase of the main Welcome Screen hero heading
  ///
  /// In en, this message translates to:
  /// **'Stay in control.'**
  String get welcomeHeroHeadingAccent;

  /// Lead description below the Welcome Screen heading
  ///
  /// In en, this message translates to:
  /// **'Find contractors and manage your construction journey in one place.'**
  String get welcomeDescription;

  /// Primary CTA button label to browse contractors as guest
  ///
  /// In en, this message translates to:
  /// **'Explore Contractors'**
  String get welcomeExploreContractorsButton;

  /// Secondary outlined CTA button label to open authentication
  ///
  /// In en, this message translates to:
  /// **'Get Started (Sign In / Register)'**
  String get welcomeGetStartedButton;

  /// Text button label to enter the home dashboard as guest
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get welcomeContinueAsGuestButton;

  /// Prompt prefix before the Create an account link on the Welcome Screen
  ///
  /// In en, this message translates to:
  /// **'New to BuildZync?'**
  String get welcomeNewToBuildZync;

  /// Actionable link text to open account registration on the Welcome Screen
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get welcomeCreateAccountLink;

  /// Heading on the guest authentication gate card in My Projects
  ///
  /// In en, this message translates to:
  /// **'Sign In to View Your Projects'**
  String get myProjectsGuestTitle;

  /// Explanation shown to guest users on the My Projects screen
  ///
  /// In en, this message translates to:
  /// **'Project workspaces, milestones, financial claims, and approved variations are private to registered project owners.'**
  String get myProjectsGuestDescription;

  /// Primary sign-in button label on the My Projects guest gate
  ///
  /// In en, this message translates to:
  /// **'Sign In to Your Account'**
  String get myProjectsGuestSignInButton;

  /// Secondary registration button label on the My Projects guest gate
  ///
  /// In en, this message translates to:
  /// **'Create a Free Account'**
  String get myProjectsGuestCreateAccountButton;

  /// Text button label to browse contractors from the My Projects guest gate
  ///
  /// In en, this message translates to:
  /// **'Browse Public Contractor Directory'**
  String get myProjectsGuestBrowseDirectoryButton;

  /// Uppercase eyebrow badge above the My Projects title
  ///
  /// In en, this message translates to:
  /// **'PORTFOLIO DASHBOARD'**
  String get myProjectsEyebrow;

  /// Main title of the My Projects screen
  ///
  /// In en, this message translates to:
  /// **'My Projects'**
  String get myProjectsTitle;

  /// Button label to start a new project draft in My Projects
  ///
  /// In en, this message translates to:
  /// **'New Project'**
  String get myProjectsNewProjectButton;

  /// Tab label for active projects with count
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String myProjectsTabActive(int count);

  /// Tab label for direct contractor quote requests with count
  ///
  /// In en, this message translates to:
  /// **'Direct Requests ({count})'**
  String myProjectsTabDirectRequests(int count);

  /// Tab label for tendering projects with count
  ///
  /// In en, this message translates to:
  /// **'Tendering ({count})'**
  String myProjectsTabTendering(int count);

  /// Tab label for draft projects with count
  ///
  /// In en, this message translates to:
  /// **'Drafts ({count})'**
  String myProjectsTabDrafts(int count);

  /// Tab label for completed projects with count
  ///
  /// In en, this message translates to:
  /// **'Done ({count})'**
  String myProjectsTabDone(int count);

  /// Empty state heading for Active Projects tab
  ///
  /// In en, this message translates to:
  /// **'No Active Projects'**
  String get myProjectsActiveEmptyTitle;

  /// Empty state description for Active Projects tab
  ///
  /// In en, this message translates to:
  /// **'Projects move here once a quotation agreement is activated.'**
  String get myProjectsActiveEmptyDescription;

  /// Action button label to create a new draft from empty state
  ///
  /// In en, this message translates to:
  /// **'Start Draft'**
  String get myProjectsStartDraftButton;

  /// Empty state heading for Direct Requests tab
  ///
  /// In en, this message translates to:
  /// **'No Direct Requests'**
  String get myProjectsDirectRequestsEmptyTitle;

  /// Empty state description for Direct Requests tab
  ///
  /// In en, this message translates to:
  /// **'No direct contractor quote requests pending.'**
  String get myProjectsDirectRequestsEmptyDescription;

  /// Empty state heading for Tendering tab
  ///
  /// In en, this message translates to:
  /// **'No Projects Found'**
  String get myProjectsTenderingEmptyTitle;

  /// Empty state description for Tendering tab
  ///
  /// In en, this message translates to:
  /// **'No projects currently in open tendering.'**
  String get myProjectsTenderingEmptyDescription;

  /// Action button label to browse contractors from Tendering empty state
  ///
  /// In en, this message translates to:
  /// **'Browse Directory'**
  String get myProjectsBrowseDirectoryButton;

  /// Empty state heading for Drafts tab
  ///
  /// In en, this message translates to:
  /// **'No Saved Drafts'**
  String get myProjectsDraftsEmptyTitle;

  /// Empty state description for Drafts tab
  ///
  /// In en, this message translates to:
  /// **'No draft projects saved. Start your project with AI scope assistance.'**
  String get myProjectsDraftsEmptyDescription;

  /// Error heading when loading saved drafts fails
  ///
  /// In en, this message translates to:
  /// **'Could Not Load Drafts'**
  String get myProjectsDraftsErrorTitle;

  /// Fallback error message when loading saved drafts fails
  ///
  /// In en, this message translates to:
  /// **'Unable to load your saved drafts right now.'**
  String get myProjectsDraftsErrorFallback;

  /// Retry button label in My Projects error view
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get myProjectsRetryButton;

  /// Empty state heading for Done tab
  ///
  /// In en, this message translates to:
  /// **'No Completed Projects'**
  String get myProjectsDoneEmptyTitle;

  /// Empty state description for Done tab
  ///
  /// In en, this message translates to:
  /// **'No completed or handed over projects.'**
  String get myProjectsDoneEmptyDescription;

  /// Project site location paired with default Villa building type
  ///
  /// In en, this message translates to:
  /// **'{location} · Villa'**
  String myProjectsLocationWithDefaultType(String location);

  /// Action link text on an active or tendering project card
  ///
  /// In en, this message translates to:
  /// **'Open Workspace'**
  String get myProjectsOpenWorkspaceAction;

  /// Fallback title when a saved project draft has no title
  ///
  /// In en, this message translates to:
  /// **'Untitled Draft Project'**
  String get myProjectsUntitledDraft;

  /// Fallback description on a draft card showing LKR budget and duration in months
  ///
  /// In en, this message translates to:
  /// **'Target Budget: {budget} · Duration: {months} Mos'**
  String myProjectsDraftBudgetDuration(String budget, int months);

  /// Compact estimated LKR budget label on a draft card footer
  ///
  /// In en, this message translates to:
  /// **'Est: {budget}'**
  String myProjectsEstimatedBudget(String budget);

  /// Text button label to edit a saved draft project
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get myProjectsEditAction;

  /// Action link text to resume setup on a draft project card
  ///
  /// In en, this message translates to:
  /// **'Continue Setup'**
  String get myProjectsContinueSetupAction;

  /// No description provided for @myProjectsDeleteDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get myProjectsDeleteDraftAction;

  /// No description provided for @myProjectsDeleteDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this draft?'**
  String get myProjectsDeleteDraftTitle;

  /// No description provided for @myProjectsDeleteDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'This draft project will be permanently deleted. You can\'t undo this action.'**
  String get myProjectsDeleteDraftMessage;

  /// No description provided for @myProjectsDeleteDraftSuccess.
  ///
  /// In en, this message translates to:
  /// **'Draft project deleted'**
  String get myProjectsDeleteDraftSuccess;

  /// No description provided for @myProjectsDeleteDraftFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this draft. Please try again.'**
  String get myProjectsDeleteDraftFailed;

  /// Localized status badge label for ACTIVE projects
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get myProjectsStatusActive;

  /// Localized status badge label for HANDOVER projects
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get myProjectsStatusHandover;

  /// Localized status badge label for TENDER projects
  ///
  /// In en, this message translates to:
  /// **'Tender'**
  String get myProjectsStatusTender;

  /// Localized status badge label for AGREEMENT_PENDING projects
  ///
  /// In en, this message translates to:
  /// **'Agreement Pending'**
  String get myProjectsStatusAgreementPending;

  /// Localized status badge label for COMPLETED projects
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get myProjectsStatusCompleted;

  /// Localized status badge label for DRAFT projects
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get myProjectsStatusDraft;

  /// Step 1 label on the Project Creation wizard step indicator
  ///
  /// In en, this message translates to:
  /// **'1. Basic & Scope'**
  String get projectStepBasicScope;

  /// Step 2 label on the Project Creation wizard step indicator
  ///
  /// In en, this message translates to:
  /// **'2. Budget & Time'**
  String get projectStepBudgetTime;

  /// Step 3 label on the Project Creation wizard step indicator
  ///
  /// In en, this message translates to:
  /// **'3. Readiness'**
  String get projectStepReadiness;

  /// AppBar title when creating a new project draft
  ///
  /// In en, this message translates to:
  /// **'Create Project'**
  String get projectCreateTitle;

  /// AppBar title when editing an existing project draft
  ///
  /// In en, this message translates to:
  /// **'Edit Project'**
  String get projectEditTitle;

  /// Action label to save current project draft
  ///
  /// In en, this message translates to:
  /// **'Save Draft'**
  String get projectSaveDraftAction;

  /// Loading state label while saving project draft
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get projectSavingDraftAction;

  /// Confirmation dialog title when navigating away with unsaved draft changes
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get projectUnsavedDialogTitle;

  /// Confirmation dialog content when navigating away with unsaved draft changes
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes in this project draft. Do you want to save before leaving?'**
  String get projectUnsavedDialogContent;

  /// Action button to discard unsaved changes and leave
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get projectDiscardAction;

  /// Action button to save draft changes and leave
  ///
  /// In en, this message translates to:
  /// **'Save & Exit'**
  String get projectSaveAndExitAction;

  /// SnackBar message when project draft is saved successfully
  ///
  /// In en, this message translates to:
  /// **'Project draft saved successfully'**
  String get projectDraftSaveSuccess;

  /// SnackBar message when project draft save fails
  ///
  /// In en, this message translates to:
  /// **'Failed to save project draft'**
  String get projectDraftSaveFailed;

  /// Field label for project title input
  ///
  /// In en, this message translates to:
  /// **'Project Title *'**
  String get projectFieldTitle;

  /// Placeholder hint for project title input
  ///
  /// In en, this message translates to:
  /// **'e.g. Modern Two-Storey Residence Colombo 07'**
  String get projectFieldTitleHint;

  /// Validation error when project title is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a project title'**
  String get projectValidationTitleRequired;

  /// Validation error when project title is shorter than 5 characters
  ///
  /// In en, this message translates to:
  /// **'Title must be at least 5 characters'**
  String get projectValidationTitleLength;

  /// Field label for district selector
  ///
  /// In en, this message translates to:
  /// **'District *'**
  String get projectFieldDistrict;

  /// Field label for estimated area size in square feet
  ///
  /// In en, this message translates to:
  /// **'Est. Size (sq ft)'**
  String get projectFieldSize;

  /// Placeholder hint for estimated area size
  ///
  /// In en, this message translates to:
  /// **'e.g. 2800'**
  String get projectFieldSizeHint;

  /// Field label for detailed site location or plot address
  ///
  /// In en, this message translates to:
  /// **'Detailed Site Location / Plot Address'**
  String get projectFieldDetailedLocation;

  /// Placeholder hint for detailed site address
  ///
  /// In en, this message translates to:
  /// **'e.g. No. 42 Ward Place, Colombo 07'**
  String get projectFieldDetailedLocationHint;

  /// Field label for building typology dropdown
  ///
  /// In en, this message translates to:
  /// **'Building Typology'**
  String get projectFieldBuildingType;

  /// Building typology option: Two-storey residential villa
  ///
  /// In en, this message translates to:
  /// **'Residential (Two-Storey Villa)'**
  String get projectBuildingTypeResidentialTwoStorey;

  /// Building typology option: Single-storey residential house
  ///
  /// In en, this message translates to:
  /// **'Residential (Single-Storey)'**
  String get projectBuildingTypeResidentialSingleStorey;

  /// Building typology option: Multi-storey apartment building
  ///
  /// In en, this message translates to:
  /// **'Residential (Multi-Storey Apartment)'**
  String get projectBuildingTypeResidentialApartment;

  /// Building typology option: Commercial or mixed-use building
  ///
  /// In en, this message translates to:
  /// **'Commercial / Mixed Use'**
  String get projectBuildingTypeCommercialMixed;

  /// Building typology option: Renovation or extension of existing structure
  ///
  /// In en, this message translates to:
  /// **'Renovation & Extension'**
  String get projectBuildingTypeRenovationExtension;

  /// Section label for finish quality tier selector
  ///
  /// In en, this message translates to:
  /// **'Finish Quality Tier'**
  String get projectFieldFinishTier;

  /// Finish quality tier option: Standard economy
  ///
  /// In en, this message translates to:
  /// **'Standard Economy'**
  String get projectFinishTierStandard;

  /// Finish quality tier option: Semi-luxury
  ///
  /// In en, this message translates to:
  /// **'Semi-Luxury'**
  String get projectFinishTierSemiLuxury;

  /// Finish quality tier option: Luxury high-end
  ///
  /// In en, this message translates to:
  /// **'Luxury High-End'**
  String get projectFinishTierLuxury;

  /// Field label for construction scope of work
  ///
  /// In en, this message translates to:
  /// **'Scope of Work / Key Requirements *'**
  String get projectFieldScopeLabel;

  /// Button label to open the AI scope writer assistant modal
  ///
  /// In en, this message translates to:
  /// **'AI Draft Scope'**
  String get projectAiDraftScopeButton;

  /// Placeholder hint for construction scope of work
  ///
  /// In en, this message translates to:
  /// **'Detail the construction requirements, foundation type, number of rooms, electrical/plumbing specs, and finishes...'**
  String get projectFieldScopeHint;

  /// Validation error when construction scope is missing or less than 10 characters
  ///
  /// In en, this message translates to:
  /// **'Please describe the construction scope (min 10 characters)'**
  String get projectValidationScopeRequired;

  /// Section label for project cover photo selector
  ///
  /// In en, this message translates to:
  /// **'Project Cover Photo'**
  String get projectFieldCoverPhoto;

  /// Button label to change project cover photo
  ///
  /// In en, this message translates to:
  /// **'Change Photo'**
  String get projectChangePhotoButton;

  /// Section label for project supporting documents and plans
  ///
  /// In en, this message translates to:
  /// **'Supporting Documents & Plans'**
  String get projectFieldDocuments;

  /// Button label to attach a supporting document
  ///
  /// In en, this message translates to:
  /// **'Add Document'**
  String get projectAddDocumentButton;

  /// Empty state description when no documents are attached to the draft
  ///
  /// In en, this message translates to:
  /// **'No documents attached yet. You can attach architectural drawings (PDF), structural plans (DWG), or surveys.'**
  String get projectNoDocumentsMessage;

  /// Primary action button to proceed from Step 1 to Step 2
  ///
  /// In en, this message translates to:
  /// **'Continue to Finance'**
  String get projectContinueToFinanceAction;

  /// AppBar title for Step 2: Budget & Timeline
  ///
  /// In en, this message translates to:
  /// **'Project Budget'**
  String get projectFinanceTitle;

  /// Field label for owner target budget in Sri Lankan Rupees
  ///
  /// In en, this message translates to:
  /// **'Owner Target Budget (LKR) *'**
  String get projectFieldTargetBudget;

  /// Placeholder hint for owner target budget
  ///
  /// In en, this message translates to:
  /// **'e.g. 18,500,000'**
  String get projectFieldTargetBudgetHint;

  /// Validation error when target budget is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a target budget'**
  String get projectValidationBudgetRequired;

  /// Validation error when target budget is zero or negative
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid positive budget amount'**
  String get projectValidationBudgetPositive;

  /// Formatted LKR budget preview pill
  ///
  /// In en, this message translates to:
  /// **'Formatted: {formattedBudget}'**
  String projectFormattedBudgetPill(String formattedBudget);

  /// Switch tile title to toggle target budget disclosure to contractors
  ///
  /// In en, this message translates to:
  /// **'Disclose Target Budget to Contractors'**
  String get projectBudgetDiscloseTitle;

  /// Explanation text below target budget disclosure switch
  ///
  /// In en, this message translates to:
  /// **'When enabled, invited contractors see your target budget envelope to prepare aligned BOQ pricing.'**
  String get projectBudgetDiscloseSubtitle;

  /// Section label for project completion duration
  ///
  /// In en, this message translates to:
  /// **'Expected Completion Duration'**
  String get projectFieldDuration;

  /// Quick chip duration label in months
  ///
  /// In en, this message translates to:
  /// **'{months} mo'**
  String projectDurationMonthsQuickChip(int months);

  /// Duration stepper suffix with target date
  ///
  /// In en, this message translates to:
  /// **'Months ({formattedDate})'**
  String projectDurationMonthsWithDate(String formattedDate);

  /// Heading on the projected handover date card
  ///
  /// In en, this message translates to:
  /// **'Projected Handover Target'**
  String get projectProjectedHandoverHeading;

  /// Summary line on projected handover date card
  ///
  /// In en, this message translates to:
  /// **'{formattedDate} (~{months} months from start)'**
  String projectProjectedHandoverSummary(String formattedDate, int months);

  /// Button label to return to Step 1 Basic Scope
  ///
  /// In en, this message translates to:
  /// **'Back to Scope'**
  String get projectBackToScopeAction;

  /// Button label to advance to Step 3 Readiness Review
  ///
  /// In en, this message translates to:
  /// **'Review Readiness'**
  String get projectReviewReadinessAction;

  /// AppBar title for Step 3: Draft Readiness & Sourcing Gate
  ///
  /// In en, this message translates to:
  /// **'Draft Readiness'**
  String get projectReadinessTitle;

  /// Banner heading when project draft passes all validation requirements
  ///
  /// In en, this message translates to:
  /// **'Draft Project Validated & Ready'**
  String get projectReadinessReadyBannerTitle;

  /// Banner description when project draft is ready for tender sourcing
  ///
  /// In en, this message translates to:
  /// **'All required scope, district, and financial parameters meet BuildZync tender standards.'**
  String get projectReadinessReadyBannerDescription;

  /// Banner heading when project draft is missing required information
  ///
  /// In en, this message translates to:
  /// **'Incomplete Draft Details'**
  String get projectReadinessIncompleteBannerTitle;

  /// Banner description when project draft is incomplete
  ///
  /// In en, this message translates to:
  /// **'Please complete all required fields in Step 1 and Step 2 before sourcing contractors.'**
  String get projectReadinessIncompleteBannerDescription;

  /// Heading for the tender readiness checklist
  ///
  /// In en, this message translates to:
  /// **'Tender Readiness Checklist'**
  String get projectReadinessChecklistHeading;

  /// Checklist item label for project title and district
  ///
  /// In en, this message translates to:
  /// **'Project Title & District'**
  String get projectChecklistTitleDistrict;

  /// Checklist item subtitle when project title is missing
  ///
  /// In en, this message translates to:
  /// **'Missing Title'**
  String get projectChecklistMissingTitle;

  /// Checklist item label for construction scope
  ///
  /// In en, this message translates to:
  /// **'Construction Scope of Work'**
  String get projectChecklistScope;

  /// Checklist item subtitle when scope is shorter than 10 characters
  ///
  /// In en, this message translates to:
  /// **'Scope too short (min 10 chars)'**
  String get projectChecklistScopeTooShort;

  /// Checklist item subtitle when scope is valid
  ///
  /// In en, this message translates to:
  /// **'{charCount} characters specified ({finishTier})'**
  String projectChecklistScopeReady(int charCount, String finishTier);

  /// Checklist item label for target budget and disclosure setting
  ///
  /// In en, this message translates to:
  /// **'Target Budget & Disclosure'**
  String get projectChecklistBudget;

  /// Checklist item subtitle when target budget is missing
  ///
  /// In en, this message translates to:
  /// **'Budget missing'**
  String get projectChecklistBudgetMissing;

  /// Label indicating target budget will be disclosed to contractors
  ///
  /// In en, this message translates to:
  /// **'Disclosed'**
  String get projectChecklistBudgetDisclosed;

  /// Label indicating target budget will be hidden from contractors
  ///
  /// In en, this message translates to:
  /// **'Undisclosed'**
  String get projectChecklistBudgetUndisclosed;

  /// Checklist item label for duration and projected handover date
  ///
  /// In en, this message translates to:
  /// **'Duration & Projected Handover'**
  String get projectChecklistDuration;

  /// Checklist item subtitle showing duration and projected handover date
  ///
  /// In en, this message translates to:
  /// **'{months} Months • Projected: {date}'**
  String projectChecklistDurationValue(int months, String date);

  /// Checklist item label for supporting documents
  ///
  /// In en, this message translates to:
  /// **'Supporting Documents & Drawings'**
  String get projectChecklistDocuments;

  /// Checklist item subtitle when no documents are attached
  ///
  /// In en, this message translates to:
  /// **'0 documents (Optional but recommended)'**
  String get projectChecklistDocumentsEmpty;

  /// Checklist item subtitle showing count of attached files
  ///
  /// In en, this message translates to:
  /// **'{count} files attached'**
  String projectChecklistDocumentsAttached(int count);

  /// Heading for the project summary preview card
  ///
  /// In en, this message translates to:
  /// **'Draft Summary Preview'**
  String get projectSummaryPreviewHeading;

  /// Fallback title when project draft has no title
  ///
  /// In en, this message translates to:
  /// **'Untitled Project Draft'**
  String get projectSummaryUntitled;

  /// Fallback text when project draft has no scope description
  ///
  /// In en, this message translates to:
  /// **'No scope description entered.'**
  String get projectSummaryEmptyScope;

  /// Shortcut button to jump to Step 1 Scope editing
  ///
  /// In en, this message translates to:
  /// **'Edit Scope'**
  String get projectEditScopeAction;

  /// Shortcut button to jump to Step 2 Budget editing
  ///
  /// In en, this message translates to:
  /// **'Edit Budget'**
  String get projectEditBudgetAction;

  /// Heading for the contractor sourcing gate section
  ///
  /// In en, this message translates to:
  /// **'Contractor sourcing'**
  String get projectSourcingGateHeading;

  /// Explanation of contractor sourcing options
  ///
  /// In en, this message translates to:
  /// **'Launch competitive tendering to 2–3 verified CIDA contractors or dispatch a direct quotation request.'**
  String get projectSourcingGateDescription;

  /// Primary action button to launch competitive tender
  ///
  /// In en, this message translates to:
  /// **'Invite 2–3 Contractors (Tender)'**
  String get projectInviteContractorsTenderAction;

  /// Secondary button to save draft and return to My Projects list
  ///
  /// In en, this message translates to:
  /// **'Save & Exit to My Projects'**
  String get projectSaveAndExitToMyProjectsAction;

  /// Modal title for the AI scope generator bottom sheet
  ///
  /// In en, this message translates to:
  /// **'AI Scope Writer'**
  String get projectAiScopeModalTitle;

  /// Modal subtitle explaining the AI scope writer functionality
  ///
  /// In en, this message translates to:
  /// **'Trilingual construction scope generator'**
  String get projectAiScopeModalSubtitle;

  /// Label for language selection chips in AI scope writer modal
  ///
  /// In en, this message translates to:
  /// **'Voice & Input Language'**
  String get projectAiScopeLanguageLabel;

  /// Label for prompt input field in AI scope writer modal
  ///
  /// In en, this message translates to:
  /// **'Describe Requirements or Desired Features'**
  String get projectAiScopeRequirementsLabel;

  /// State label while voice dictation is actively listening
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get projectAiScopeListening;

  /// Button label to start voice dictation
  ///
  /// In en, this message translates to:
  /// **'Voice Dictate'**
  String get projectAiScopeVoiceDictate;

  /// Button label to generate structured construction scope
  ///
  /// In en, this message translates to:
  /// **'Generate Structured Scope'**
  String get projectAiScopeGenerateAction;

  /// Button label to regenerate construction scope
  ///
  /// In en, this message translates to:
  /// **'Regenerate Scope'**
  String get projectAiScopeRegenerateAction;

  /// Heading above the generated scope preview box
  ///
  /// In en, this message translates to:
  /// **'Generated Scope Preview (CIDA Standard)'**
  String get projectAiScopePreviewTitle;

  /// Button label to apply generated scope into project draft
  ///
  /// In en, this message translates to:
  /// **'Apply to Project Scope'**
  String get projectAiScopeApplyAction;

  /// Title of the AI budget sanity check card component
  ///
  /// In en, this message translates to:
  /// **'AI Budget Check'**
  String get projectAiBudgetSanityTitle;

  /// Explanation text on initial budget sanity check card
  ///
  /// In en, this message translates to:
  /// **'Compare your target budget against regional residential construction indices in {district} for {sqFt} sq ft.'**
  String projectAiBudgetSanityDescription(String district, String sqFt);

  /// Button label to run AI regional budget benchmark calculation
  ///
  /// In en, this message translates to:
  /// **'Run Regional Sanity Check'**
  String get projectAiBudgetSanityRunAction;

  /// Tooltip on refresh button to re-run budget sanity analysis
  ///
  /// In en, this message translates to:
  /// **'Re-analyze'**
  String get projectAiBudgetSanityReanalyzeTooltip;

  /// Status badge label when planned budget is within regional norms
  ///
  /// In en, this message translates to:
  /// **'Within Regional Market Norms'**
  String get projectAiBudgetSanityWithinMarket;

  /// Status badge label when planned budget is below regional baseline
  ///
  /// In en, this message translates to:
  /// **'Below Regional Baseline'**
  String get projectAiBudgetSanityBelowMarket;

  /// Status badge label when planned budget is above typical premium range
  ///
  /// In en, this message translates to:
  /// **'Above Premium Range'**
  String get projectAiBudgetSanityAboveMarket;

  /// Label for regional cost per sq ft benchmark
  ///
  /// In en, this message translates to:
  /// **'Regional Benchmark'**
  String get projectAiBudgetSanityRegionalBenchmark;

  /// Label for expected total budget range
  ///
  /// In en, this message translates to:
  /// **'Expected Range'**
  String get projectAiBudgetSanityExpectedRange;

  /// Regional benchmark price range per square foot
  ///
  /// In en, this message translates to:
  /// **'LKR {minPrice}–{maxPrice} / sq ft'**
  String projectAiBudgetSanityBenchmarkPerSqFt(
    String minPrice,
    String maxPrice,
  );

  /// Disclaimer text at the bottom of the budget sanity card
  ///
  /// In en, this message translates to:
  /// **'Advisory cost benchmark only. Does not restrict or invalidate owner target budget.'**
  String get projectAiBudgetSanityDisclaimer;

  /// Loading message while analyzing regional construction indices
  ///
  /// In en, this message translates to:
  /// **'Analyzing regional CIDA construction indices...'**
  String get projectAiBudgetSanityLoading;

  /// Error heading when budget benchmark calculation fails
  ///
  /// In en, this message translates to:
  /// **'Benchmark Unavailable'**
  String get projectAiBudgetSanityUnavailable;

  /// Error message when budget benchmark fails
  ///
  /// In en, this message translates to:
  /// **'Could not retrieve benchmark data: {error}'**
  String projectAiBudgetSanityErrorPrefix(String error);

  /// Button label to retry budget sanity analysis after failure
  ///
  /// In en, this message translates to:
  /// **'Retry Analysis'**
  String get projectAiBudgetSanityRetryAction;

  /// App bar title for the Project Owner active project workspace
  ///
  /// In en, this message translates to:
  /// **'Project Workspace'**
  String get workspaceTitle;

  /// Loading app bar title for active project workspace
  ///
  /// In en, this message translates to:
  /// **'Active Workspace'**
  String get workspaceActiveTitle;

  /// Error app bar title for active project workspace
  ///
  /// In en, this message translates to:
  /// **'Workspace Error'**
  String get workspaceErrorTitle;

  /// Heading shown when an active project cannot be loaded or accessed
  ///
  /// In en, this message translates to:
  /// **'Project Not Available'**
  String get workspaceProjectNotAvailable;

  /// Loading indicator status label for the active workspace
  ///
  /// In en, this message translates to:
  /// **'Loading project workspace...'**
  String get workspaceLoadingMessage;

  /// Workspace tab label for Project Overview
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get workspaceTabOverview;

  /// Workspace tab label for Site Progress and Inspection
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get workspaceTabProgress;

  /// Workspace tab label for Controlled Documents
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get workspaceTabDocuments;

  /// Workspace tab label for Finance and Claims
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get workspaceTabFinance;

  /// Workspace tab label for Project Actions Hub
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get workspaceTabActions;

  /// Retry CTA button label on workspace error screens
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get workspaceRetryAction;

  /// Tooltip and semantics label for opening Notification Centre
  ///
  /// In en, this message translates to:
  /// **'Notification Centre'**
  String get workspaceNotificationCentreTooltip;

  /// Tooltip and semantics label for opening Project Information dialog
  ///
  /// In en, this message translates to:
  /// **'Project Information'**
  String get workspaceProjectInfoTooltip;

  /// Owner inspection action to accept a published task
  ///
  /// In en, this message translates to:
  /// **'Accept Task'**
  String get workspaceActionAcceptTask;

  /// Owner inspection action to flag a task-linked defect
  ///
  /// In en, this message translates to:
  /// **'Flag Issue'**
  String get workspaceActionFlagIssue;

  /// Action to return a deliverable or handover package with a mandatory reason
  ///
  /// In en, this message translates to:
  /// **'Return for Correction'**
  String get workspaceActionReturnForCorrection;

  /// Status indicating PM has explicitly published evidence or a revision to the Owner
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get workspaceStatusPublished;

  /// Status indicating submission is pending Contractor PM review
  ///
  /// In en, this message translates to:
  /// **'Awaiting PM Review'**
  String get workspaceStatusAwaitingPmReview;

  /// Status indicating revised rectified work is ready for Owner reinspection
  ///
  /// In en, this message translates to:
  /// **'Reinspection'**
  String get workspaceStatusReinspection;

  /// Commercial milestone valuation claim term
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get workspaceTermClaim;

  /// Owner-recorded external bank transfer proof (distinct from verified receipt)
  ///
  /// In en, this message translates to:
  /// **'External Payment Proof'**
  String get workspaceTermExternalPaymentProof;

  /// Authoritative PM-verified bank receipt confirmation status
  ///
  /// In en, this message translates to:
  /// **'Receipt Confirmed'**
  String get workspaceTermReceiptConfirmed;

  /// Formal scope or contract variation term
  ///
  /// In en, this message translates to:
  /// **'Variation'**
  String get workspaceTermVariation;

  /// Owner action to acknowledge an eligible published digital handover package
  ///
  /// In en, this message translates to:
  /// **'Acknowledge Handover'**
  String get workspaceActionAcknowledgeHandover;

  /// No description provided for @tenderRoundBadgeAwarded.
  ///
  /// In en, this message translates to:
  /// **'PROJECT ACTIVE · TENDER AWARDED'**
  String get tenderRoundBadgeAwarded;

  /// No description provided for @tenderRoundBadgeCancelled.
  ///
  /// In en, this message translates to:
  /// **'TENDER CANCELLED'**
  String get tenderRoundBadgeCancelled;

  /// No description provided for @tenderRoundBadgeClosed.
  ///
  /// In en, this message translates to:
  /// **'TENDER CLOSED'**
  String get tenderRoundBadgeClosed;

  /// No description provided for @tenderRoundBadgeOpen.
  ///
  /// In en, this message translates to:
  /// **'TENDER OPEN'**
  String get tenderRoundBadgeOpen;

  /// No description provided for @tenderRoundNoticeAwarded.
  ///
  /// In en, this message translates to:
  /// **'Project activated. This tender is closed; the awarded contractor is shown below.'**
  String get tenderRoundNoticeAwarded;

  /// No description provided for @tenderRoundNoticeCancelled.
  ///
  /// In en, this message translates to:
  /// **'This tender was cancelled. Contractors can no longer respond.'**
  String get tenderRoundNoticeCancelled;

  /// No description provided for @tenderRoundNoticeClosed.
  ///
  /// In en, this message translates to:
  /// **'This tender round is closed. Contractors can no longer respond.'**
  String get tenderRoundNoticeClosed;

  /// No description provided for @tenderInvitationInvitedShort.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get tenderInvitationInvitedShort;

  /// No description provided for @tenderInvitationInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited · Pending Response'**
  String get tenderInvitationInvited;

  /// No description provided for @tenderInvitationAcceptedShort.
  ///
  /// In en, this message translates to:
  /// **'ACCEPTED'**
  String get tenderInvitationAcceptedShort;

  /// No description provided for @tenderInvitationAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted · Preparing Quotation'**
  String get tenderInvitationAccepted;

  /// No description provided for @tenderInvitationSubmittedShort.
  ///
  /// In en, this message translates to:
  /// **'SUBMITTED'**
  String get tenderInvitationSubmittedShort;

  /// No description provided for @tenderInvitationSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Quotation Submitted'**
  String get tenderInvitationSubmitted;

  /// No description provided for @tenderInvitationDeclinedShort.
  ///
  /// In en, this message translates to:
  /// **'DECLINED'**
  String get tenderInvitationDeclinedShort;

  /// No description provided for @tenderInvitationDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get tenderInvitationDeclined;

  /// No description provided for @tenderInvitationCancelledShort.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED'**
  String get tenderInvitationCancelledShort;

  /// No description provided for @tenderInvitationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tenderInvitationCancelled;

  /// No description provided for @tenderInvitationAwardedShort.
  ///
  /// In en, this message translates to:
  /// **'AWARDED'**
  String get tenderInvitationAwardedShort;

  /// No description provided for @tenderInvitationAwarded.
  ///
  /// In en, this message translates to:
  /// **'Awarded · Project Active'**
  String get tenderInvitationAwarded;

  /// No description provided for @tenderInvitationNotSelectedShort.
  ///
  /// In en, this message translates to:
  /// **'NOT SELECTED'**
  String get tenderInvitationNotSelectedShort;

  /// No description provided for @tenderInvitationNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Tender closed · Another contractor selected'**
  String get tenderInvitationNotSelected;

  /// No description provided for @tenderInvitationExpiredShort.
  ///
  /// In en, this message translates to:
  /// **'EXPIRED'**
  String get tenderInvitationExpiredShort;

  /// No description provided for @tenderInvitationExpired.
  ///
  /// In en, this message translates to:
  /// **'Invitation expired · Response deadline passed'**
  String get tenderInvitationExpired;

  /// No description provided for @tenderInvitationUnknownShort.
  ///
  /// In en, this message translates to:
  /// **'UNKNOWN'**
  String get tenderInvitationUnknownShort;

  /// No description provided for @tenderInvitationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unavailable'**
  String get tenderInvitationUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'si', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'si':
      return AppLocalizationsSi();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
