import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/utils/financial_utils.dart';

void main() {
  group('FinancialUtils — Minor Units & Decimal String Precision', () {
    test('converts decimal strings to exact minor units (LKR cents)', () {
      expect(FinancialUtils.decimalStringToMinorUnits('12500.75'), equals(1250075));
      expect(FinancialUtils.decimalStringToMinorUnits('12500.00'), equals(1250000));
      expect(FinancialUtils.decimalStringToMinorUnits('12500'), equals(1250000));
      expect(FinancialUtils.decimalStringToMinorUnits('0.50'), equals(50));
      expect(FinancialUtils.decimalStringToMinorUnits('0.05'), equals(5));
      expect(FinancialUtils.decimalStringToMinorUnits('0.00'), equals(0));
      expect(FinancialUtils.decimalStringToMinorUnits('0'), equals(0));
    });

    test('handles single fractional digit by multiplying by 10', () {
      expect(FinancialUtils.decimalStringToMinorUnits('10.5'), equals(1050));
      expect(FinancialUtils.decimalStringToMinorUnits('0.1'), equals(10));
    });

    test('handles sub-cent fractions by half-up rounding to nearest cent', () {
      // 12.344 -> 1234 cents
      expect(FinancialUtils.decimalStringToMinorUnits('12.344'), equals(1234));
      // 12.345 -> 1235 cents
      expect(FinancialUtils.decimalStringToMinorUnits('12.345'), equals(1235));
      // 12.349 -> 1235 cents
      expect(FinancialUtils.decimalStringToMinorUnits('12.349'), equals(1235));
    });

    test('handles signed negative amounts', () {
      expect(FinancialUtils.decimalStringToMinorUnits('-12500.75'), equals(-1250075));
      expect(FinancialUtils.decimalStringToMinorUnits('-0.50'), equals(-50));
    });

    test('converts minor units back to exact 2-decimal string', () {
      expect(FinancialUtils.minorUnitsToDecimalString(1250075), equals('12500.75'));
      expect(FinancialUtils.minorUnitsToDecimalString(1250000), equals('12500.00'));
      expect(FinancialUtils.minorUnitsToDecimalString(50), equals('0.50'));
      expect(FinancialUtils.minorUnitsToDecimalString(5), equals('0.05'));
      expect(FinancialUtils.minorUnitsToDecimalString(0), equals('0.00'));
      expect(FinancialUtils.minorUnitsToDecimalString(-1050), equals('-10.50'));
    });

    test('verifies exact roundtrip: decimalStr -> minorUnits -> decimalStr', () {
      final sampleValues = [
        '0.00',
        '0.05',
        '0.50',
        '1.00',
        '99.99',
        '12500.75',
        '6500000.00',
        '34500000.00',
      ];

      for (final original in sampleValues) {
        final minorUnits = FinancialUtils.decimalStringToMinorUnits(original);
        final roundtrip = FinancialUtils.minorUnitsToDecimalString(minorUnits);
        expect(roundtrip, equals(original));
      }
    });

    test('formats minor units to standard LKR display string with comma grouping', () {
      expect(FinancialUtils.formatLkr(0), equals('LKR 0.00'));
      expect(FinancialUtils.formatLkr(50), equals('LKR 0.50'));
      expect(FinancialUtils.formatLkr(123456), equals('LKR 1,234.56'));
      expect(FinancialUtils.formatLkr(1250075), equals('LKR 12,500.75'));
      expect(FinancialUtils.formatLkr(650000000), equals('LKR 6,500,000.00'));
      expect(FinancialUtils.formatLkr(3450000000), equals('LKR 34,500,000.00'));
      expect(FinancialUtils.formatLkr(-1250075), equals('-LKR 12,500.75'));
    });

    test('throws FormatException on malformed inputs', () {
      expect(() => FinancialUtils.decimalStringToMinorUnits(''), throwsFormatException);
      expect(() => FinancialUtils.decimalStringToMinorUnits('   '), throwsFormatException);
      expect(() => FinancialUtils.decimalStringToMinorUnits('abc'), throwsFormatException);
      expect(() => FinancialUtils.decimalStringToMinorUnits('12.34.56'), throwsFormatException);
      expect(() => FinancialUtils.decimalStringToMinorUnits('12.ab'), throwsFormatException);
    });

    test('validates payment amount against remaining balance', () {
      expect(
        FinancialUtils.isValidPaymentAmount(
          amountCents: 100000,
          remainingClaimCents: 500000,
        ),
        isTrue,
      );
      expect(
        FinancialUtils.isValidPaymentAmount(
          amountCents: 500000,
          remainingClaimCents: 500000,
        ),
        isTrue,
      );
      // Non-positive
      expect(
        FinancialUtils.isValidPaymentAmount(
          amountCents: 0,
          remainingClaimCents: 500000,
        ),
        isFalse,
      );
      expect(
        FinancialUtils.isValidPaymentAmount(
          amountCents: -100,
          remainingClaimCents: 500000,
        ),
        isFalse,
      );
      // Exceeds remaining
      expect(
        FinancialUtils.isValidPaymentAmount(
          amountCents: 600000,
          remainingClaimCents: 500000,
        ),
        isFalse,
      );
    });
  });
}
