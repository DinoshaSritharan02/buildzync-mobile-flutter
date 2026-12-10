/// Financial Utilities for BuildZync Clean Architecture & Precision Accounting.
/// Complies with BZ-CONTRACT-DB-001, API v2.4, and M6-11 Testing standard:
/// "Decimal string/minor-unit roundtrip; proof not payment success."
/// All arithmetic strictly operates on 64-bit integer minor units (LKR cents).
abstract final class FinancialUtils {
  /// Converts an exact decimal string (e.g. "12500.75", "12500", "0.50")
  /// to integer minor units (cents) WITHOUT intermediate floating-point operations.
  /// Throws [FormatException] if the string is not a valid decimal representation.
  static int decimalStringToMinorUnits(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty decimal string cannot be parsed to minor units');
    }

    final isNegative = trimmed.startsWith('-');
    final clean = isNegative ? trimmed.substring(1) : trimmed;

    final parts = clean.split('.');
    if (parts.length > 2) {
      throw FormatException('Invalid decimal format: too many decimal points in "$input"');
    }

    final wholePartStr = parts[0];
    if (wholePartStr.isNotEmpty && !RegExp(r'^\d+$').hasMatch(wholePartStr)) {
      throw FormatException('Invalid whole number part in "$input"');
    }

    final int wholePart = wholePartStr.isEmpty ? 0 : int.parse(wholePartStr);

    int cents = 0;
    if (parts.length == 2) {
      final fracStr = parts[1];
      if (!RegExp(r'^\d+$').hasMatch(fracStr)) {
        throw FormatException('Invalid fractional part in "$input"');
      }

      if (fracStr.length == 1) {
        cents = int.parse(fracStr) * 10;
      } else if (fracStr.length == 2) {
        cents = int.parse(fracStr);
      } else {
        // Round half-up to 2 decimal places if sub-cent fractions provided
        final twoDigits = int.parse(fracStr.substring(0, 2));
        final nextDigit = int.parse(fracStr[2]);
        cents = nextDigit >= 5 ? twoDigits + 1 : twoDigits;
      }
    }

    final total = wholePart * 100 + cents;
    return isNegative ? -total : total;
  }

  /// Converts integer minor units (cents) to an exact decimal string with 2 fractional digits.
  /// Example:
  ///   1250075 -> "12500.75"
  ///   50 -> "0.50"
  ///   5 -> "0.05"
  ///   0 -> "0.00"
  ///   -1250 -> "-12.50"
  static String minorUnitsToDecimalString(int minorUnits) {
    final isNegative = minorUnits < 0;
    final absVal = minorUnits.abs();
    final whole = absVal ~/ 100;
    final cents = absVal % 100;
    final centsStr = cents.toString().padLeft(2, '0');
    return '${isNegative ? '-' : ''}$whole.$centsStr';
  }

  /// Formats integer minor units into standard display currency: "LKR 12,500.75".
  static String formatLkrMinor(int minorUnits) => formatLkr(minorUnits);

  /// Formats integer minor units into standard display currency: "LKR 12,500.75".
  static String formatLkr(int minorUnits) {
    final isNegative = minorUnits < 0;
    final absVal = minorUnits.abs();
    final whole = absVal ~/ 100;
    final cents = absVal % 100;
    final centsStr = cents.toString().padLeft(2, '0');

    // Add thousands separators to whole part
    final wholeStr = whole.toString();
    final buffer = StringBuffer();
    final len = wholeStr.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(wholeStr[i]);
    }

    final formatted = '${buffer.toString()}.$centsStr';
    return isNegative ? '-LKR $formatted' : 'LKR $formatted';
  }

  /// Formats signed integer minor units with explicit sign: "+ LKR 450,000.00" or "- LKR 200,000.00".
  /// For zero amounts returns "LKR 0.00".
  static String formatSignedLkr(int minorUnits) {
    if (minorUnits == 0) return 'LKR 0.00';
    final isNegative = minorUnits < 0;
    final absVal = minorUnits.abs();
    final whole = absVal ~/ 100;
    final cents = absVal % 100;
    final centsStr = cents.toString().padLeft(2, '0');

    final wholeStr = whole.toString();
    final buffer = StringBuffer();
    final len = wholeStr.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(wholeStr[i]);
    }

    final formatted = '${buffer.toString()}.$centsStr';
    return isNegative ? '- LKR $formatted' : '+ LKR $formatted';
  }

  /// Validates whether a payment amount is positive and does not exceed the remaining claim amount.
  static bool isValidPaymentAmount({
    required int amountCents,
    required int remainingClaimCents,
  }) {
    return amountCents > 0 && amountCents <= remainingClaimCents;
  }
}
