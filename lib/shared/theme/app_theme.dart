import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_tokens.dart';

/// Centralized Material 3 Theme for BuildZync Project Owner App.
abstract final class AppTheme {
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
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTokens.navyPrimary,
        foregroundColor: AppTokens.textOnNavy,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        titleTextStyle: TextStyle(
          color: AppTokens.textOnNavy,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppTokens.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: const BorderSide(color: AppTokens.borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTokens.navyPrimary,
          foregroundColor: AppTokens.textOnNavy,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space24,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTokens.navyPrimary,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: AppTokens.borderMedium, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space24,
            vertical: AppTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppTokens.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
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
        labelStyle: const TextStyle(color: AppTokens.textSecondary),
        hintStyle: const TextStyle(color: AppTokens.textMuted),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
