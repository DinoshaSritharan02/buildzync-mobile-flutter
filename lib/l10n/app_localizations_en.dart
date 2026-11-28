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
}
