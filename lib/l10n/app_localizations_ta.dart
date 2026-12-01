// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'BuildZync';

  @override
  String get languageSelectionBadge => 'மொழி';

  @override
  String get preferredLanguageEyebrow => 'விருப்பமான மொழி';

  @override
  String get selectYourLanguageTitle => 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get selectYourLanguageSubtitle =>
      'டெண்டர்கள், மைல்கற்கள் மற்றும் தள ஒப்புதல்களில் BuildZync எவ்வாறு தொடர்பு கொள்கிறது என்பதைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get continueButton => 'தொடரவும்';

  @override
  String get backTooltip => 'பின்செல்';

  @override
  String get changeLanguageTooltip => 'மொழியை மாற்றவும்';

  @override
  String get ownerPortalBadge => 'உரிமையாளர் தளம்';

  @override
  String get welcomeHeroImageLabel =>
      'தளத்தில் இணைந்து செயல்படும் கட்டுமானக் குழு';

  @override
  String get welcomeWorkspaceSubtitle => 'திட்ட உரிமையாளர் மொபைல் பணியிடம்';

  @override
  String get welcomeHeroHeadingPrimary => 'திட்டமிடுங்கள். கட்டுங்கள்.';

  @override
  String get welcomeHeroHeadingAccent => 'கட்டுப்பாட்டில் இருங்கள்.';

  @override
  String get welcomeDescription =>
      'ஒப்பந்ததாரர்களைக் கண்டறிந்து உங்கள் கட்டுமானப் பயணத்தை ஒரே இடத்தில் நிர்வகியுங்கள்.';

  @override
  String get welcomeExploreContractorsButton => 'ஒப்பந்ததாரர்களைக் கண்டறியவும்';

  @override
  String get welcomeGetStartedButton => 'தொடங்குங்கள் (உள்நுழைக / பதிவு செய்க)';

  @override
  String get welcomeContinueAsGuestButton => 'விருந்தினராகத் தொடரவும்';

  @override
  String get welcomeNewToBuildZync => 'BuildZync-க்கு புதியவரா?';

  @override
  String get welcomeCreateAccountLink => 'கணக்கை உருவாக்கவும்';

  @override
  String get myProjectsGuestTitle => 'உங்கள் திட்டங்களைப் பார்க்க உள்நுழையவும்';

  @override
  String get myProjectsGuestDescription =>
      'திட்டப் பணியிடங்கள், மைல்கற்கள், நிதிக் கோரிக்கைகள் மற்றும் அங்கீகரிக்கப்பட்ட மாற்றங்கள் பதிவுசெய்த திட்ட உரிமையாளர்களுக்கு மட்டுமே உரியவை.';

  @override
  String get myProjectsGuestSignInButton => 'உங்கள் கணக்கில் உள்நுழையவும்';

  @override
  String get myProjectsGuestCreateAccountButton => 'இலவச கணக்கை உருவாக்கவும்';

  @override
  String get myProjectsGuestBrowseDirectoryButton =>
      'பொது ஒப்பந்ததாரர் பட்டியலைப் பார்க்கவும்';

  @override
  String get myProjectsEyebrow => 'திட்டத் தொகுப்பு முகப்பு';

  @override
  String get myProjectsTitle => 'எனது திட்டங்கள்';

  @override
  String get myProjectsNewProjectButton => 'புதிய திட்டம்';

  @override
  String myProjectsTabActive(int count) {
    return 'செயலில் ($count)';
  }

  @override
  String myProjectsTabDirectRequests(int count) {
    return 'நேரடி கோரிக்கைகள் ($count)';
  }

  @override
  String myProjectsTabTendering(int count) {
    return 'டெண்டர் ($count)';
  }

  @override
  String myProjectsTabDrafts(int count) {
    return 'வரைவுகள் ($count)';
  }

  @override
  String myProjectsTabDone(int count) {
    return 'முடிந்தவை ($count)';
  }

  @override
  String get myProjectsActiveEmptyTitle => 'செயலில் திட்டங்கள் இல்லை';

  @override
  String get myProjectsActiveEmptyDescription =>
      'விலைப்பட்டியல் ஒப்பந்தம் செயல்படுத்தப்பட்டவுடன் திட்டங்கள் இங்கு வரும்.';

  @override
  String get myProjectsStartDraftButton => 'வரைவைத் தொடங்கு';

  @override
  String get myProjectsDirectRequestsEmptyTitle => 'நேரடி கோரிக்கைகள் இல்லை';

  @override
  String get myProjectsDirectRequestsEmptyDescription =>
      'நிலுவையில் நேரடி ஒப்பந்ததாரர் விலைப்பட்டியல் கோரிக்கைகள் எதுவுமில்லை.';

  @override
  String get myProjectsTenderingEmptyTitle => 'திட்டங்கள் எதுவும் இல்லை';

  @override
  String get myProjectsTenderingEmptyDescription =>
      'தற்போது திறந்த டெண்டரில் திட்டங்கள் எதுவுமில்லை.';

  @override
  String get myProjectsBrowseDirectoryButton => 'பட்டியலைப் பார்க்கவும்';

  @override
  String get myProjectsDraftsEmptyTitle => 'சேமித்த வரைவுகள் இல்லை';

  @override
  String get myProjectsDraftsEmptyDescription =>
      'வரைவு திட்டங்கள் எதுவும் சேமிக்கப்படவில்லை. AI பணி வரம்பு உதவியுடன் உங்கள் திட்டத்தைத் தொடங்குங்கள்.';

  @override
  String get myProjectsDraftsErrorTitle => 'வரைவுகளை ஏற்ற முடியவில்லை';

  @override
  String get myProjectsDraftsErrorFallback =>
      'உங்கள் சேமித்த வரைவுகளை இப்போது ஏற்ற முடியவில்லை.';

  @override
  String get myProjectsRetryButton => 'மீண்டும் முயற்சி';

  @override
  String get myProjectsDoneEmptyTitle => 'முடிந்த திட்டங்கள் இல்லை';

  @override
  String get myProjectsDoneEmptyDescription =>
      'முடிந்த அல்லது ஒப்படைக்கப்பட்ட திட்டங்கள் எதுவுமில்லை.';

  @override
  String myProjectsLocationWithDefaultType(String location) {
    return '$location · வில்லா';
  }

  @override
  String get myProjectsOpenWorkspaceAction => 'பணியிடம் திற';

  @override
  String get myProjectsUntitledDraft => 'பெயரிடப்படாத வரைவு திட்டம்';

  @override
  String myProjectsDraftBudgetDuration(String budget, int months) {
    return 'இலக்கு பட்ஜெட்: $budget · காலம்: $months மாதங்கள்';
  }

  @override
  String myProjectsEstimatedBudget(String budget) {
    return 'மதிப்பீடு: $budget';
  }

  @override
  String get myProjectsEditAction => 'திருத்து';

  @override
  String get myProjectsContinueSetupAction => 'அமைப்பைத் தொடரவும்';

  @override
  String get myProjectsStatusActive => 'செயலில்';

  @override
  String get myProjectsStatusHandover => 'ஒப்படைப்பு';

  @override
  String get myProjectsStatusTender => 'டெண்டர்';

  @override
  String get myProjectsStatusAgreementPending => 'ஒப்பந்தம் நிலுவையில்';

  @override
  String get myProjectsStatusCompleted => 'நிறைவடைந்தது';

  @override
  String get myProjectsStatusDraft => 'வரைவு';

  @override
  String get workspaceTitle => 'திட்ட பணியிடம்';

  @override
  String get workspaceActiveTitle => 'செயலில் உள்ள பணியிடம்';

  @override
  String get workspaceErrorTitle => 'பணியிடப் பிழை';

  @override
  String get workspaceProjectNotAvailable => 'திட்டம் கிடைக்கவில்லை';

  @override
  String get workspaceLoadingMessage => 'திட்ட பணியிடம் ஏற்றப்படுகிறது...';

  @override
  String get workspaceTabOverview => 'கண்ணோட்டம்';

  @override
  String get workspaceTabProgress => 'முன்னேற்றம்';

  @override
  String get workspaceTabDocuments => 'ஆவணங்கள்';

  @override
  String get workspaceTabFinance => 'நிதி';

  @override
  String get workspaceTabActions => 'செயல்கள்';

  @override
  String get workspaceRetryAction => 'மீண்டும் முயற்சி';

  @override
  String get workspaceNotificationCentreTooltip => 'அறிவிப்பு மையம்';

  @override
  String get workspaceProjectInfoTooltip => 'திட்ட விவரங்கள்';

  @override
  String get workspaceActionAcceptTask => 'பணியை ஏற்பு';

  @override
  String get workspaceActionFlagIssue => 'சிக்கலைக் குறி';

  @override
  String get workspaceActionReturnForCorrection =>
      'திருத்தத்திற்கு திருப்பி அனுப்பு';

  @override
  String get workspaceStatusPublished => 'வெளியிடப்பட்டது';

  @override
  String get workspaceStatusAwaitingPmReview => 'PM ஆய்வுக்கு காத்திருக்கிறது';

  @override
  String get workspaceStatusReinspection => 'மறுஆய்வு';

  @override
  String get workspaceTermClaim => 'கோரிக்கை';

  @override
  String get workspaceTermExternalPaymentProof => 'வெளிப்புற கட்டண ஆதாரம்';

  @override
  String get workspaceTermReceiptConfirmed => 'ரசீது உறுதிப்படுத்தப்பட்டது';

  @override
  String get workspaceTermVariation => 'மாற்றம்';

  @override
  String get workspaceActionAcknowledgeHandover => 'ஒப்படைப்பை உறுதிப்படுத்து';
}
