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
}
