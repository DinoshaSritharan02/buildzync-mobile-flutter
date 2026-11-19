import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/utils/formatters.dart';

void main() {
  group('Formatters - LKR Currency Format Tests', () {
    test('formatLkr handles standard integer cents accurately', () {
      expect(Formatters.formatLkr(34000000), 'LKR 340,000.00');
      expect(Formatters.formatLkr(123456), 'LKR 1,234.56');
      expect(Formatters.formatLkr(500), 'LKR 5.00');
      expect(Formatters.formatLkr(99), 'LKR 0.99');
      expect(Formatters.formatLkr(0), 'LKR 0.00');
    });

    test('formatLkr handles negative amounts with proper sign', () {
      expect(Formatters.formatLkr(-500000), '-LKR 5,000.00');
      expect(Formatters.formatLkr(-1250), '-LKR 12.50');
    });

    test('formatLkr handles null values and unpriced option', () {
      expect(Formatters.formatLkr(null), 'LKR 0.00');
      expect(Formatters.formatLkr(null, showUnpricedForNull: true), 'Unpriced');
    });

    test('formatLkrCompact formats large amounts to compact human-readable strings', () {
      expect(Formatters.formatLkrCompact(3400000000), 'LKR 34M'); // 34 Million
      expect(Formatters.formatLkrCompact(150000000), 'LKR 1.5M'); // 1.5 Million
      expect(Formatters.formatLkrCompact(15000000), 'LKR 150K'); // 150 Thousand
      expect(Formatters.formatLkrCompact(250000), 'LKR 2.5K'); // 2.5 Thousand
      expect(Formatters.formatLkrCompact(50000), 'LKR 500'); // 500
      expect(Formatters.formatLkrCompact(0), 'LKR 0');
      expect(Formatters.formatLkrCompact(null), 'LKR 0');
    });

    test('parseMinorUnits safely parses varied JSON inputs', () {
      expect(Formatters.parseMinorUnits(34000000), 34000000);
      expect(Formatters.parseMinorUnits('34000000'), 34000000);
      expect(Formatters.parseMinorUnits(' 123456 '), 123456);
      expect(Formatters.parseMinorUnits(null), 0);
      expect(Formatters.parseMinorUnits('invalid'), 0);
      expect(Formatters.parseMinorUnits(123.45), 123);
    });
  });

  group('Formatters - Date & Time Tests', () {
    test('formatDateShort formats DateTime to dd MMM yyyy', () {
      final date = DateTime(2026, 11, 19);
      expect(Formatters.formatDateShort(date), '19 Nov 2026');
      expect(Formatters.formatDateShort(null), '-');
    });

    test('formatDateIso formats to yyyy-MM-dd', () {
      final date = DateTime(2026, 11, 19);
      expect(Formatters.formatDateIso(date), '2026-11-19');
      expect(Formatters.formatDateIso(null), '');
    });
  });
}
