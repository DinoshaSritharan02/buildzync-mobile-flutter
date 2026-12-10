import 'package:flutter/material.dart';

/// BuildZync Design System Tokens
/// Applies centralized brand colors, typography, spacing, and radius
/// across the Owner Mobile Application per BZ-RULE-FLUTTER-001.
abstract final class AppTokens {
  // Brand Colors
  static const Color statusBarBackground = Color(0xFF0A101D);
  static const Color navyPrimary = Color(0xFF1E293B);
  static const Color navyDark = Color(0xFF0F172A);
  static const Color navyLight = Color(0xFF334155);

  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldLight = Color(0xFFD1FAE5);
  static const Color emeraldDark = Color(0xFF047857);

  static const Color amber = Color(0xFFF59E0B);
  static const Color amberLight = Color(0xFFFEF3C7);
  static const Color amberDark = Color(0xFFB45309);

  static const Color constructionOrange = Color(0xFFF97316);
  static const Color constructionOrangeLight = Color(0xFFFFEDD5);

  // Unified Authenticated Brand & AI Accents (additive tokens — keeps auth/ untouched)
  static const Color accentOrange = Color(0xFFFF7A00);
  static const Color accentOrangeDark = Color(0xFFE06900);
  static const Color accentOrangeLight = Color(0xFFFFEEDB);
  static const Color aiAccent = Color(0xFF4F46E5);
  static const Color aiSurface = Color(0xFFEEF2FF);
  static const Color aiBorder = Color(0xFFC7D2FE);

  static const Color infoBlue = Color(0xFF0284C7);
  static const Color infoBlueLight = Color(0xFFE0F2FE);

  static const Color dangerRed = Color(0xFFEF4444);
  static const Color dangerRedLight = Color(0xFFFEE2E2);

  // Neutral / Surface Colors
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF1F5F9);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderMedium = Color(0xFFCBD5E1);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnNavy = Color(0xFFFFFFFF);

  // Spacing Tokens
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space6 = 6.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;

  // Typography Size Tokens (sp)
  static const double fontSizeDisplay = 32.0;
  static const double fontSizeMainHeading = 25.0;
  static const double fontSizeSectionHeading = 20.0;
  static const double fontSizeCardTitle = 17.5;
  static const double fontSizePrimaryBody = 15.5;
  static const double fontSizeSecondaryBody = 14.5;
  static const double fontSizeButton = 15.5;
  static const double fontSizeInput = 15.5;
  static const double fontSizeFormLabel = 14.5;
  static const double fontSizeNavigation = 13.5;
  static const double fontSizeCaption = 13.0;
  static const double fontSizeBadge = 12.5;
  static const double fontSizeMicro = 12.0;

  // Radius Tokens
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radius2Xl = 24.0;
  static const double radiusFull = 999.0;

  // Elevations
  static const List<BoxShadow> shadowSm = [
    BoxShadow(
      color: Color(0x0D000000),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  static const List<BoxShadow> shadowMd = [
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -1,
    ),
  ];

  static const List<BoxShadow> shadowLg = [
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 10),
      blurRadius: 15,
      spreadRadius: -3,
    ),
  ];

  // Token Aliases
  static const double radius8 = radiusMd;
  static const double radius12 = radiusLg;
  static const double cardRadius = radiusXl; // 16.0
  static const double innerRadius = radiusLg; // 12.0
  static const double sheetRadius = radius2Xl; // 24.0
  static const double minTouchTarget = space48; // 48.0
  static const Color successGreen = emerald;
  static const Color slateNeutral = Color(0xFF64748B);

  static const List<BoxShadow> shadowCard = [
    BoxShadow(
      color: Color(0x0A0F172A),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
    BoxShadow(
      color: Color(0x050F172A),
      offset: Offset(0, 1),
      blurRadius: 3,
    ),
  ];

  static const List<BoxShadow> shadowFloating = [
    BoxShadow(
      color: Color(0x280F172A),
      offset: Offset(0, 6),
      blurRadius: 18,
    ),
  ];
}
