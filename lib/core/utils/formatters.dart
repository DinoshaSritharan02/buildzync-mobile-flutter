import 'package:intl/intl.dart';

/// Centralized Formatters for BuildZync Project Owner App
/// Enforces integer minor-unit (cents) LKR financial standards
/// per BZ-CONTRACT-DB-001 and API v2.4.
abstract final class Formatters {
  static final NumberFormat _lkrStandardFormat = NumberFormat('#,##0.00', 'en_US');
  static final DateFormat _shortDateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');

  /// Formats signed integer minor units (LKR cents) into a standard formatted currency string.
  /// Example:
  ///   34000000 -> "LKR 340,000.00"
  ///   123456 -> "LKR 1,234.56"
  ///   0 -> "LKR 0.00"
  ///   null -> "LKR 0.00" (or unpriced if indicated)
  static String formatLkr(int? minorUnits, {bool showUnpricedForNull = false}) {
    if (minorUnits == null) {
      return showUnpricedForNull ? 'Unpriced' : 'LKR 0.00';
    }

    final double rupees = minorUnits / 100.0;
    final isNegative = rupees < 0;
    final absoluteRupees = rupees.abs();
    final formatted = _lkrStandardFormat.format(absoluteRupees);

    return isNegative ? '-LKR $formatted' : 'LKR $formatted';
  }

  /// Formats signed integer minor units (LKR cents) into a compact, human-readable string.
  /// Example:
  ///   3400000000 (34M) -> "LKR 34M"
  ///   15000000 (150K) -> "LKR 150K"
  ///   250000 (2.5K) -> "LKR 2.5K"
  ///   50000 (500) -> "LKR 500"
  static String formatLkrCompact(int? minorUnits) {
    if (minorUnits == null || minorUnits == 0) {
      return 'LKR 0';
    }

    final double rupees = minorUnits / 100.0;
    final isNegative = rupees < 0;
    final double absVal = rupees.abs();

    String result;
    if (absVal >= 1000000000) {
      final b = absVal / 1000000000.0;
      result = '${b.toStringAsFixed(b.truncateToDouble() == b ? 0 : 1)}B';
    } else if (absVal >= 1000000) {
      final m = absVal / 1000000.0;
      result = '${m.toStringAsFixed(m.truncateToDouble() == m ? 0 : 1)}M';
    } else if (absVal >= 1000) {
      final k = absVal / 1000.0;
      result = '${k.toStringAsFixed(k.truncateToDouble() == k ? 0 : 1)}K';
    } else {
      result = absVal.toStringAsFixed(0);
    }

    return isNegative ? '-LKR $result' : 'LKR $result';
  }

  /// Formats date to "19 Nov 2026"
  static String formatDateShort(DateTime? date) {
    if (date == null) return '-';
    return _shortDateFormat.format(date);
  }

  /// Formats datetime to "19 Nov 2026, 01:30 PM"
  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return _dateTimeFormat.format(dateTime);
  }

  /// Formats date to ISO "2026-11-19"
  static String formatDateIso(DateTime? date) {
    if (date == null) return '';
    return _isoDateFormat.format(date);
  }

  /// Parses an integer string from JSON minor unit (e.g. "34000000") safely to int
  static int parseMinorUnits(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      return int.tryParse(value.trim()) ?? 0;
    }
    return 0;
  }
}
