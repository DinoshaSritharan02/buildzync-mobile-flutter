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
  String get myProjectsDeleteDraftAction => 'நீக்கு';

  @override
  String get myProjectsDeleteDraftTitle => 'இந்த வரைவை நீக்கவா?';

  @override
  String get myProjectsDeleteDraftMessage =>
      'இந்த வரைவு திட்டம் நிரந்தரமாக நீக்கப்படும். இதை மீட்டெடுக்க முடியாது.';

  @override
  String get myProjectsDeleteDraftSuccess => 'வரைவு திட்டம் நீக்கப்பட்டது';

  @override
  String get myProjectsDeleteDraftFailed =>
      'வரைவை நீக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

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
  String get projectStepBasicScope => '1. அடிப்படை & பணி விவரம்';

  @override
  String get projectStepBudgetTime => '2. பட்ஜெட் & கால அளவு';

  @override
  String get projectStepReadiness => '3. தயார்நிலை';

  @override
  String get projectCreateTitle => 'புதிய திட்டத்தை உருவாக்கு';

  @override
  String get projectEditTitle => 'திட்டத்தைத் திருத்து';

  @override
  String get projectSaveDraftAction => 'வரைவைச் சேமி';

  @override
  String get projectSavingDraftAction => 'சேமிக்கப்படுகிறது...';

  @override
  String get projectUnsavedDialogTitle => 'சேமிக்கப்படாத மாற்றங்கள்';

  @override
  String get projectUnsavedDialogContent =>
      'இந்த திட்ட வரைவில் சேமிக்கப்படாத மாற்றங்கள் உள்ளன. வெளியேறும் முன் சேமிக்க விரும்புகிறீர்களா?';

  @override
  String get projectDiscardAction => 'நிராகரி';

  @override
  String get projectSaveAndExitAction => 'சேமித்து வெளியேறு';

  @override
  String get projectDraftSaveSuccess =>
      'திட்ட வரைவு வெற்றிகரமாகச் சேமிக்கப்பட்டது';

  @override
  String get projectDraftSaveFailed => 'திட்ட வரைவைச் சேமிக்க முடியவில்லை';

  @override
  String get projectFieldTitle => 'திட்டத்தின் பெயர் *';

  @override
  String get projectFieldTitleHint => 'எ.கா: நவீன இரு மாடி இல்லம் கொழும்பு 07';

  @override
  String get projectValidationTitleRequired =>
      'தயவுசெய்து திட்டத்தின் பெயரை உள்ளிடவும்';

  @override
  String get projectValidationTitleLength =>
      'பெயர் குறைந்தது 5 எழுத்துக்களைக் கொண்டிருக்க வேண்டும்';

  @override
  String get projectFieldDistrict => 'மாவட்டம் *';

  @override
  String get projectFieldSize => 'மதிப்பிடப்பட்ட பரப்பளவு (ச.அடி)';

  @override
  String get projectFieldSizeHint => 'எ.கா: 2800';

  @override
  String get projectFieldDetailedLocation =>
      'விரிவான நில அமைவிடம் / காணி முகவரி';

  @override
  String get projectFieldDetailedLocationHint =>
      'எ.கா: இல. 42 வார்ட் பிளேஸ், கொழும்பு 07';

  @override
  String get projectFieldBuildingType => 'கட்டிட வகை';

  @override
  String get projectBuildingTypeResidentialTwoStorey =>
      'குடியிருப்பு (இரு மாடி வில்லா)';

  @override
  String get projectBuildingTypeResidentialSingleStorey =>
      'குடியிருப்பு (தனி மாடி)';

  @override
  String get projectBuildingTypeResidentialApartment =>
      'குடியிருப்பு (பல அடுக்கு மாடி குடியிருப்பு)';

  @override
  String get projectBuildingTypeCommercialMixed => 'வணிக / பல்துறை பயன்பாடு';

  @override
  String get projectBuildingTypeRenovationExtension =>
      'புதுப்பித்தல் & விரிவாக்கம்';

  @override
  String get projectFieldFinishTier => 'வேலைப்பாட்டின் தரம்';

  @override
  String get projectFinishTierStandard => 'வழக்கமான சிக்கன நிலை';

  @override
  String get projectFinishTierSemiLuxury => 'அரை சொகுசு';

  @override
  String get projectFinishTierLuxury => 'உயர் தர சொகுசு';

  @override
  String get projectFieldScopeLabel =>
      'திட்டப் பணிகளின் விவரம் / முக்கிய தேவைகள் *';

  @override
  String get projectAiDraftScopeButton => 'AI பணி விவர வரைவு';

  @override
  String get projectFieldScopeHint =>
      'கட்டுமான தேவைகள், அடித்தள வகை, அறைகளின் எண்ணிக்கை, மின்சாரம்/குழாய் விவரங்கள் மற்றும் வேலைப்பாடுகளை விவரிக்கவும்...';

  @override
  String get projectValidationScopeRequired =>
      'கட்டுமான பணி விவரத்தை உள்ளிடவும் (குறைந்தது 10 எழுத்துக்கள்)';

  @override
  String get projectFieldCoverPhoto => 'திட்ட முகப்புப் படம்';

  @override
  String get projectChangePhotoButton => 'படத்தை மாற்று';

  @override
  String get projectFieldDocuments => 'துணை ஆவணங்கள் & திட்ட வரைபடங்கள்';

  @override
  String get projectAddDocumentButton => 'ஆவணத்தைச் சேர்';

  @override
  String get projectNoDocumentsMessage =>
      'ஆவணங்கள் எதுவும் இன்னும் இணைக்கப்படவில்லை. கட்டிடக் கலை வரைபடங்கள் (PDF), கட்டமைப்பு திட்டங்கள் (DWG) அல்லது நில அளவை வரைபடங்களை இணைக்கலாம்.';

  @override
  String get projectContinueToFinanceAction => 'நிதி விவரங்களுக்குத் தொடர்க';

  @override
  String get projectFinanceTitle => 'திட்ட பட்ஜெட்';

  @override
  String get projectFieldTargetBudget => 'உரிமையாளரின் இலக்கு பட்ஜெட் (LKR) *';

  @override
  String get projectFieldTargetBudgetHint => 'எ.கா: 18,500,000';

  @override
  String get projectValidationBudgetRequired =>
      'தயவுசெய்து இலக்கு பட்ஜெட்டை உள்ளிடவும்';

  @override
  String get projectValidationBudgetPositive =>
      'சரியான நேர்மறை பட்ஜெட் தொகையை உள்ளிடவும்';

  @override
  String projectFormattedBudgetPill(String formattedBudget) {
    return 'வடிவமைக்கப்பட்டது: $formattedBudget';
  }

  @override
  String get projectBudgetDiscloseTitle =>
      'ஒப்பந்ததாரர்களுக்கு இலக்கு பட்ஜெட்டை வெளிப்படுத்து';

  @override
  String get projectBudgetDiscloseSubtitle =>
      'இயக்கப்பட்டால், அழைக்கப்பட்ட ஒப்பந்ததாரர்கள் தகுந்த BOQ விலையைத் தயாரிக்க உங்கள் இலக்கு பட்ஜெட்டைக் காண்பார்கள்.';

  @override
  String get projectFieldDuration => 'எதிர்பார்க்கப்படும் பூர்த்தி கால அளவு';

  @override
  String projectDurationMonthsQuickChip(int months) {
    return '$months மாதம்';
  }

  @override
  String projectDurationMonthsWithDate(String formattedDate) {
    return 'மாதங்கள் ($formattedDate)';
  }

  @override
  String get projectProjectedHandoverHeading =>
      'திட்டமிடப்பட்ட ஒப்படைப்பு இலக்கு';

  @override
  String projectProjectedHandoverSummary(String formattedDate, int months) {
    return '$formattedDate (தொடக்கத்திலிருந்து ~$months மாதங்கள்)';
  }

  @override
  String get projectBackToScopeAction => 'பணி விவரத்திற்குத் திரும்பு';

  @override
  String get projectReviewReadinessAction => 'தயார்நிலையை மதிப்பாய்வு செய்';

  @override
  String get projectReadinessTitle => 'வரைவு தயார்நிலை';

  @override
  String get projectReadinessReadyBannerTitle =>
      'திட்ட வரைவு சரிபார்க்கப்பட்டு தயாராக உள்ளது';

  @override
  String get projectReadinessReadyBannerDescription =>
      'அனைத்து தேவையான பணி விவரங்கள், மாவட்டம் மற்றும் நிதி வரம்புகள் BuildZync டெண்டர் தரநிலைகளை பூர்த்தி செய்கின்றன.';

  @override
  String get projectReadinessIncompleteBannerTitle =>
      'முழுமையற்ற வரைவு விவரங்கள்';

  @override
  String get projectReadinessIncompleteBannerDescription =>
      'ஒப்பந்ததாரர்களைத் தேர்ந்தெடுப்பதற்கு முன் படி 1 மற்றும் படி 2-ல் தேவையான அனைத்து விவரங்களையும் நிரப்பவும்.';

  @override
  String get projectReadinessChecklistHeading =>
      'டெண்டர் தயார்நிலை சரிபார்ப்புப் பட்டியல்';

  @override
  String get projectChecklistTitleDistrict => 'திட்டத்தின் பெயர் & மாவட்டம்';

  @override
  String get projectChecklistMissingTitle => 'பெயர் விடுபட்டுள்ளது';

  @override
  String get projectChecklistScope => 'கட்டுமானப் பணிகளின் விவரம்';

  @override
  String get projectChecklistScopeTooShort =>
      'பணி விவரம் மிகக் குறைவு (குறைந்தது 10 எழுத்துக்கள்)';

  @override
  String projectChecklistScopeReady(int charCount, String finishTier) {
    return '$charCount எழுத்துக்கள் குறிப்பிடப்பட்டுள்ளன ($finishTier)';
  }

  @override
  String get projectChecklistBudget => 'இலக்கு பட்ஜெட் & வெளிப்படுத்தல்';

  @override
  String get projectChecklistBudgetMissing => 'பட்ஜெட் விடுபட்டுள்ளது';

  @override
  String get projectChecklistBudgetDisclosed => 'வெளிப்படுத்தப்பட்டது';

  @override
  String get projectChecklistBudgetUndisclosed => 'வெளிப்படுத்தப்படாதது';

  @override
  String get projectChecklistDuration => 'கால அளவு & திட்டமிடப்பட்ட ஒப்படைப்பு';

  @override
  String projectChecklistDurationValue(int months, String date) {
    return '$months மாதங்கள் • திட்டமிடப்பட்டது: $date';
  }

  @override
  String get projectChecklistDocuments => 'துணை ஆவணங்கள் & வரைபடங்கள்';

  @override
  String get projectChecklistDocumentsEmpty =>
      '0 ஆவணங்கள் (விருப்பத்திற்குரியது ஆனால் பரிந்துரைக்கப்படுகிறது)';

  @override
  String projectChecklistDocumentsAttached(int count) {
    return '$count கோப்புகள் இணைக்கப்பட்டுள்ளன';
  }

  @override
  String get projectSummaryPreviewHeading => 'வரைவு சுருக்க முன்னோட்டம்';

  @override
  String get projectSummaryUntitled => 'பெயரிடப்படாத திட்ட வரைவு';

  @override
  String get projectSummaryEmptyScope => 'பணி விவரம் எதுவும் உள்ளிடப்படவில்லை.';

  @override
  String get projectEditScopeAction => 'பணி விவரத்தைத் திருத்து';

  @override
  String get projectEditBudgetAction => 'பட்ஜெட்டைத் திருத்து';

  @override
  String get projectSourcingGateHeading => 'ஒப்பந்ததாரர் தேர்வு';

  @override
  String get projectSourcingGateDescription =>
      'சரிபார்க்கப்பட்ட 2-3 CIDA ஒப்பந்ததாரர்களுக்கு போட்டி டெண்டரைத் தொடங்குங்கள் அல்லது நேரடி விலைப்பட்டியல் கோரிக்கையை அனுப்புங்கள்.';

  @override
  String get projectInviteContractorsTenderAction =>
      '2–3 ஒப்பந்ததாரர்களை அழைக்கவும் (டெண்டர்)';

  @override
  String get projectSaveAndExitToMyProjectsAction =>
      'சேமித்து எனது திட்டங்களுக்கு வெளியேறு';

  @override
  String get projectAiScopeModalTitle => 'AI பணி விவர உதவியாளர்';

  @override
  String get projectAiScopeModalSubtitle =>
      'மும்மொழி கட்டுமானப் பணி விவர உருவாக்கி';

  @override
  String get projectAiScopeLanguageLabel => 'குரல் & உள்ளீட்டு மொழி';

  @override
  String get projectAiScopeRequirementsLabel =>
      'தேவைகள் அல்லது விரும்பிய அம்சங்களை விவரிக்கவும்';

  @override
  String get projectAiScopeListening => 'கேட்கிறது...';

  @override
  String get projectAiScopeVoiceDictate => 'குரல் உள்ளீடு';

  @override
  String get projectAiScopeGenerateAction =>
      'கட்டமைக்கப்பட்ட பணி விவரத்தை உருவாக்கு';

  @override
  String get projectAiScopeRegenerateAction => 'மீண்டும் உருவாக்கு';

  @override
  String get projectAiScopePreviewTitle =>
      'உருவாக்கப்பட்ட பணி விவர முன்னோட்டம் (CIDA தரம்)';

  @override
  String get projectAiScopeApplyAction => 'திட்டப் பணி விவரத்தில் சேர்க்கவும்';

  @override
  String get projectAiBudgetSanityTitle => 'AI பட்ஜெட் சரிபார்ப்பு';

  @override
  String projectAiBudgetSanityDescription(String district, String sqFt) {
    return '$district மாவட்டத்தில் $sqFt ச.அடி குடியிருப்பு கட்டுமான குறியீடுகளுடன் உங்கள் இலக்கு பட்ஜெட்டை ஒப்பிடுங்கள்.';
  }

  @override
  String get projectAiBudgetSanityRunAction =>
      'பிராந்திய நம்பகத்தன்மை சரிபார்ப்பை இயக்கு';

  @override
  String get projectAiBudgetSanityReanalyzeTooltip =>
      'மீண்டும் பகுப்பாய்வு செய்';

  @override
  String get projectAiBudgetSanityWithinMarket =>
      'பிராந்திய சந்தை அளவுக்குள் உள்ளது';

  @override
  String get projectAiBudgetSanityBelowMarket =>
      'பிராந்திய அடிப்படை நிலைக்குக் கீழ் உள்ளது';

  @override
  String get projectAiBudgetSanityAboveMarket => 'உயர் தர விலைக்கு மேல் உள்ளது';

  @override
  String get projectAiBudgetSanityRegionalBenchmark => 'பிராந்திய அளவுகோல்';

  @override
  String get projectAiBudgetSanityExpectedRange =>
      'எதிர்பார்க்கப்படும் விலை வரம்பு';

  @override
  String projectAiBudgetSanityBenchmarkPerSqFt(
    String minPrice,
    String maxPrice,
  ) {
    return 'LKR $minPrice–$maxPrice / ச.அடி';
  }

  @override
  String get projectAiBudgetSanityDisclaimer =>
      'ஆலோசனைக்கான மதிப்பீடு மட்டுமே. உரிமையாளரின் இலக்கு பட்ஜெட்டைக் கட்டுப்படுத்தவோ நிராகரிக்கவோ செய்யாது.';

  @override
  String get projectAiBudgetSanityLoading =>
      'பிராந்திய CIDA கட்டுமான குறியீடுகள் பகுப்பாய்வு செய்யப்படுகின்றன...';

  @override
  String get projectAiBudgetSanityUnavailable =>
      'அளவுகோல் விவரங்கள் கிடைக்கவில்லை';

  @override
  String projectAiBudgetSanityErrorPrefix(String error) {
    return 'அளவுகோல் தரவை பெற முடியவில்லை: $error';
  }

  @override
  String get projectAiBudgetSanityRetryAction => 'மீண்டும் பகுப்பாய்வு செய்';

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

  @override
  String get tenderRoundBadgeAwarded =>
      'திட்டம் செயலில் · டெண்டர் வழங்கப்பட்டது';

  @override
  String get tenderRoundBadgeCancelled => 'டெண்டர் ரத்து செய்யப்பட்டது';

  @override
  String get tenderRoundBadgeClosed => 'டெண்டர் முடிந்தது';

  @override
  String get tenderRoundBadgeOpen => 'டெண்டர் திறந்துள்ளது';

  @override
  String get tenderRoundNoticeAwarded =>
      'திட்டம் செயலில் உள்ளது. இந்த டெண்டர் முடிந்தது; தேர்ந்தெடுக்கப்பட்ட ஒப்பந்ததாரர் கீழே காட்டப்பட்டுள்ளார்.';

  @override
  String get tenderRoundNoticeCancelled =>
      'இந்த டெண்டர் ரத்து செய்யப்பட்டது. ஒப்பந்ததாரர்கள் இனி பதிலளிக்க முடியாது.';

  @override
  String get tenderRoundNoticeClosed =>
      'இந்த டெண்டர் சுற்று முடிந்தது. ஒப்பந்ததாரர்கள் இனி பதிலளிக்க முடியாது.';

  @override
  String get tenderInvitationInvitedShort => 'நிலுவை';

  @override
  String get tenderInvitationInvited =>
      'அழைப்பு அனுப்பப்பட்டது · பதிலுக்காக காத்திருக்கிறது';

  @override
  String get tenderInvitationAcceptedShort => 'ஏற்றது';

  @override
  String get tenderInvitationAccepted =>
      'ஏற்றுக்கொள்ளப்பட்டது · விலைப்புள்ளி தயாராகிறது';

  @override
  String get tenderInvitationSubmittedShort => 'சமர்ப்பித்தது';

  @override
  String get tenderInvitationSubmitted => 'விலைப்புள்ளி சமர்ப்பிக்கப்பட்டது';

  @override
  String get tenderInvitationDeclinedShort => 'நிராகரிப்பு';

  @override
  String get tenderInvitationDeclined => 'அழைப்பு நிராகரிக்கப்பட்டது';

  @override
  String get tenderInvitationCancelledShort => 'ரத்து';

  @override
  String get tenderInvitationCancelled => 'அழைப்பு ரத்து செய்யப்பட்டது';

  @override
  String get tenderInvitationAwardedShort => 'வழங்கப்பட்டது';

  @override
  String get tenderInvitationAwarded =>
      'டெண்டர் வழங்கப்பட்டது · திட்டம் செயலில் உள்ளது';

  @override
  String get tenderInvitationNotSelectedShort => 'தேர்வாகவில்லை';

  @override
  String get tenderInvitationNotSelected =>
      'வேறு ஒப்பந்ததாரர் தேர்ந்தெடுக்கப்பட்டார் · டெண்டர் முடிந்தது';

  @override
  String get tenderInvitationExpiredShort => 'காலாவதி';

  @override
  String get tenderInvitationExpired =>
      'அழைப்பு காலாவதியானது · பதிலளிக்கும் காலக்கெடு முடிந்தது';

  @override
  String get tenderInvitationUnknownShort => 'தெரியவில்லை';

  @override
  String get tenderInvitationUnknown => 'நிலையை அறிய முடியவில்லை';
}
