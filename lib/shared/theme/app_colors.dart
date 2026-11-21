import 'package:flutter/material.dart';

/// Centralized BuildZync Design System Color Palette
/// Exact brand colors matching the approved Project Owner Prototype and UI/UX Handover v2.1.
abstract final class AppColors {
  // Brand Primary & Accents
  static const Color primary = Color(0xFFFF7A00); // BuildZync Construction Orange
  static const Color primaryDark = Color(0xFFE06900);
  static const Color primaryLight = Color(0xFFFFEEDB);

  // Structural Navy
  static const Color navy = Color(0xFF1F2937); // Header & dark elements
  static const Color navyDark = Color(0xFF111827);
  static const Color navyLight = Color(0xFF374151);

  // Secondary Accents
  static const Color blue = Color(0xFF00A8FF);
  static const Color blueLight = Color(0xFFE5F6FF);
  static const Color neutral = Color(0xFF867369);
  static const Color neutralLight = Color(0xFFF1EFEA);

  // Background & Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE2E8F0);

  // Functional Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFEFF6FF);

  // Typography Tokens
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textMutedOnDark = Color(0xFFCBD5E1);
}
