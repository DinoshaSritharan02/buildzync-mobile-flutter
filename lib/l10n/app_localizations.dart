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
