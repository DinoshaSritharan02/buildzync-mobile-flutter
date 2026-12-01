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
