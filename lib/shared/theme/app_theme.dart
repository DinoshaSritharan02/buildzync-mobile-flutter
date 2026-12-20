import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Centralized Material 3 Theme for BuildZync Project Owner App.
/// Integrates [AppTypography] and [AppTokens] to deliver balanced, legible typography
/// optimized for Android mobile displays and projector mirroring during viva presentations.
abstract final class AppTheme {
  static const SystemUiOverlayStyle defaultSystemOverlayStyle =
      SystemUiOverlayStyle(
        statusBarColor: AppTokens.statusBarBackground,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppTokens.backgroundLight,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      );

  static ThemeData get light {
    final colorScheme = ColorScheme.light(
      primary: AppTokens.navyPrimary,
      onPrimary: AppTokens.textOnNavy,
      primaryContainer: AppTokens.navyLight,
      onPrimaryContainer: AppTokens.textOnNavy,
      secondary: AppTokens.emerald,
      onSecondary: Colors.white,
      secondaryContainer: AppTokens.emeraldLight,
      onSecondaryContainer: AppTokens.emeraldDark,
      tertiary: AppTokens.constructionOrange,
      onTertiary: Colors.white,
      error: AppTokens.dangerRed,
      onError: Colors.white,
      errorContainer: AppTokens.dangerRedLight,
      onErrorContainer: AppTokens.dangerRed,
      surface: AppTokens.surfaceWhite,
      onSurface: AppTokens.textPrimary,
      surfaceContainerHighest: AppTokens.surfaceSecondary,
      outline: AppTokens.borderLight,
      outlineVariant: AppTokens.borderMedium,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppTokens.backgroundLight,
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      textTheme: AppTypography.textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppTokens.navyPrimary,
        foregroundColor: AppTokens.textOnNavy,
        elevation: 0,
        centerTitle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        systemOverlayStyle: defaultSystemOverlayStyle,
        titleTextStyle: AppTypography.sectionHeading.copyWith(
          color: AppTokens.textOnNavy,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppTokens.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
          side: const BorderSide(color: AppTokens.borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTokens.navyPrimary,
          foregroundColor: AppTokens.textOnNavy,
          elevation: 0,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space24,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: AppTypography.buttonLabel,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTokens.navyPrimary,
          minimumSize: const Size(64, 50),
          side: const BorderSide(color: AppTokens.borderMedium, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space24,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: AppTypography.buttonLabel,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppTokens.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.navyPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.dangerRed),
        ),
        labelStyle: AppTypography.formLabel.copyWith(
          color: AppTokens.textSecondary,
        ),
        floatingLabelStyle: AppTypography.formLabel.copyWith(
          color: AppTokens.navyPrimary,
        ),
        hintStyle: AppTypography.secondaryBody.copyWith(
          color: AppTokens.textMuted,
        ),
        helperStyle: AppTypography.caption.copyWith(
          color: AppTokens.textMuted,
        ),
        errorStyle: AppTypography.caption.copyWith(
          color: AppTokens.dangerRed,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        ),
        titleTextStyle: AppTypography.sectionHeading.copyWith(
          color: AppTokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: AppTypography.primaryBody.copyWith(
          color: AppTokens.textSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
        contentTextStyle: AppTypography.secondaryBody.copyWith(
          color: Colors.white,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppTokens.navyPrimary,
        unselectedLabelColor: AppTokens.textSecondary,
        labelStyle: AppTypography.titleSmall.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTypography.titleSmall.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
