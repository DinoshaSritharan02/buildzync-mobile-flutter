import 'package:flutter/material.dart';
import 'app_tokens.dart';

/// Centralized BuildZync Global Typography System.
///
/// Designed to provide:
/// 1. Comfortable readability on Android mobile displays (360dp–430dp).
/// 2. Clear visibility when mirrored to a projector during panel presentations / viva.
/// 3. Standardized, reusable text styles for all present and future BuildZync screens.
/// 4. Trilingual support with font fallbacks for English (Inter), Tamil (தமிழ்), and Sinhala (සිංහල).
abstract final class AppTypography {
  /// Primary font family for BuildZync applications.
  static const String fontFamily = 'Inter';

  /// Fallback font families on Android ensuring Tamil and Sinhala glyphs render smoothly.
  static const List<String> fontFamilyFallback = [
    'Roboto',
    'Noto Sans Tamil',
    'Noto Sans Sinhala',
    'sans-serif',
  ];

  // ---------------------------------------------------------------------------
  // Centralized Font Size Tokens (sp)
  // ---------------------------------------------------------------------------
  /// Large hero / splash display title (32–34 sp)
  static const double fontSizeDisplay = 32.0;

  /// Main screen title (OWN-SCR-001..004, 25–26 sp)
  static const double fontSizeMainHeading = 25.0;

  /// Major section header / AppBar title (19–21 sp)
  static const double fontSizeSectionHeading = 20.0;

  /// Card title / dialog header / item heading (17–18 sp)
  static const double fontSizeCardTitle = 17.5;

  /// Primary body text / text form inputs (15–16 sp)
  static const double fontSizePrimaryBody = 15.5;

  /// Secondary body text / descriptions / list subtitles (14–15 sp)
  static const double fontSizeSecondaryBody = 14.5;

  /// Button label / interactive action text (15–16 sp)
  static const double fontSizeButton = 15.5;

  /// Form field input text (15.5–16 sp)
  static const double fontSizeInput = 15.5;

  /// Form field label / chip text (14–15 sp)
  static const double fontSizeFormLabel = 14.5;

  /// Navigation bar labels / tab bar titles (13–14 sp)
  static const double fontSizeNavigation = 13.5;

  /// Captions / footnotes / supporting text (12.5–14 sp)
  static const double fontSizeCaption = 13.0;

  /// Badges / status tags / pill text (12–13 sp)
  static const double fontSizeBadge = 12.5;

  /// Micro text (legal, versioning, security notices - 11.5–12 sp)
  static const double fontSizeMicro = 12.0;

  // ---------------------------------------------------------------------------
  // Reusable Semantic TextStyle Definitions
  // ---------------------------------------------------------------------------

  /// Display hero style for brand splash and major headline presentations.
  static const TextStyle displayHero = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeDisplay,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.15,
    color: AppTokens.navyPrimary,
  );

  /// Main screen heading style (e.g., 'Welcome to BuildZync', 'Select Your Language').
  static const TextStyle mainScreenHeading = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeMainHeading,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    height: 1.25,
    color: AppTokens.navyPrimary,
  );

  /// Section heading style for AppBars, modal headers, and category dividers.
  static const TextStyle sectionHeading = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeSectionHeading,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.3,
    color: AppTokens.navyPrimary,
  );

  /// Card title style for project cards, milestone cards, and bid cards.
  static const TextStyle cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeCardTitle,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    height: 1.3,
    color: AppTokens.navyPrimary,
  );

  /// Primary body style for prominent descriptive text and form values.
  static const TextStyle primaryBody = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizePrimaryBody,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppTokens.textPrimary,
  );

  /// Secondary body style for subtitles, guidance paragraphs, and help text.
  static const TextStyle secondaryBody = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeSecondaryBody,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppTokens.textSecondary,
  );

  /// Button label style for primary, secondary, and outlined action buttons.
  static const TextStyle buttonLabel = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeButton,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    height: 1.2,
  );

  /// Input text style for TextFormFields and dropdown inputs.
  static const TextStyle inputText = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeInput,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppTokens.textPrimary,
  );

  /// Form label style for input headers and field titles.
  static const TextStyle formLabel = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeFormLabel,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppTokens.textPrimary,
  );

  /// Navigation style for tab bars, bottom bars, and step indicators.
  static const TextStyle navigationLabel = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeNavigation,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.2,
  );

  /// Caption style for timestamps, legends, and secondary metadata.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeCaption,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppTokens.textSecondary,
  );

  /// Badge / tag style for entity status, phase pills, and chips.
  static const TextStyle badge = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeBadge,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    height: 1.2,
  );

  /// Micro style for security disclaimers, SSL notices, and version numbers.
  static const TextStyle micro = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSizeMicro,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppTokens.textMuted,
  );

  // Material 3 semantic style aliases
  static TextStyle get titleLarge => textTheme.titleLarge!;
  static TextStyle get titleMedium => textTheme.titleMedium!;
  static TextStyle get titleSmall => textTheme.titleSmall!;
  static TextStyle get bodyLarge => textTheme.bodyLarge!;
  static TextStyle get bodyMedium => textTheme.bodyMedium!;
  static TextStyle get bodySmall => textTheme.bodySmall!;
  static TextStyle get labelLarge => textTheme.labelLarge!;
  static TextStyle get labelMedium => textTheme.labelMedium!;
  static TextStyle get labelSmall => textTheme.labelSmall!;

  // ---------------------------------------------------------------------------
  // Complete Material 3 TextTheme Generator
  // ---------------------------------------------------------------------------
  /// Generates the standard Material 3 [TextTheme] for BuildZync [ThemeData].
  static TextTheme get textTheme {
    return const TextTheme(
      // Display
      displayLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: 57.0,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.25,
        height: 1.12,
        color: AppTokens.textPrimary,
      ),
      displayMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: 45.0,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.0,
        height: 1.16,
        color: AppTokens.textPrimary,
      ),
      displaySmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: 36.0,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.0,
        height: 1.22,
        color: AppTokens.textPrimary,
      ),

      // Headline
      headlineLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeDisplay, // 32.0
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.2,
        color: AppTokens.navyPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: 28.0,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.25,
        color: AppTokens.navyPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeMainHeading, // 25.0
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.25,
        color: AppTokens.navyPrimary,
      ),

      // Title
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeSectionHeading, // 20.0
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        height: 1.28,
        color: AppTokens.navyPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeCardTitle, // 17.5
        fontWeight: FontWeight.w600,
        letterSpacing: 0.0,
        height: 1.3,
        color: AppTokens.navyPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeButton, // 15.5
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.3,
        color: AppTokens.navyPrimary,
      ),

      // Body
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizePrimaryBody, // 15.5
        fontWeight: FontWeight.w400,
        letterSpacing: 0.15,
        height: 1.45,
        color: AppTokens.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeSecondaryBody, // 14.5
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        height: 1.4,
        color: AppTokens.textSecondary,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeCaption, // 13.0
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        height: 1.35,
        color: AppTokens.textMuted,
      ),

      // Label
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeButton, // 15.5
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.2,
        color: AppTokens.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeFormLabel, // 14.5
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        height: 1.25,
        color: AppTokens.textSecondary,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        fontSize: fontSizeBadge, // 12.5
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        height: 1.2,
        color: AppTokens.textMuted,
      ),
    );
  }
}
