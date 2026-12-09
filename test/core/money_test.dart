import 'package:flutter_test/flutter_test.dart';
import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/core/utils/formatters.dart';

void main() {
  group('Money', () {
    test('parses rupee strings exactly', () {
      expect(Money.parse('2945.60').paise, 294560);
      expect(Money.parse('0.1').paise, 10);
      expect(Money.parse('1,23,456.78').paise, 12345678);
      expect(Money.parse('-12').paise, -1200);
    });

    test('rejects more than two decimals rather than rounding', () {
      expect(() => Money.parse('1.005'), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
    });

    test('0.1 + 0.2 == 0.3 (no floating point drift)', () {
      expect(Money.parse('0.10') + Money.parse('0.20'), Money.parse('0.30'));
    });

    test('repeated addition stays exact', () {
      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += Money.parse('1712.45');
      }
      expect(total, Money.parse('1712450.00'));
    });

    test('division rounds half away from zero', () {
      expect(const Money.paise(10).dividedBy(4).paise, 3); // 2.5 -> 3
      expect(const Money.paise(-10).dividedBy(4).paise, -3);
      expect(const Money.paise(10).dividedBy(3).paise, 3);
    });

    test('basis points', () {
      expect(const Money.rupees(5).basisPointsOf(const Money.rupees(100)), 500);
      expect(Money.parse('-1.23').basisPointsOf(const Money.rupees(100)), -123);
      expect(const Money.rupees(1).basisPointsOf(Money.zero), 0);
    });
  });

  group('Formatters', () {
    test('Indian digit grouping', () {
      expect(Formatters.rupees(Money.parse('1234567.8')), '₹12,34,567.80');
      expect(Formatters.rupees(Money.parse('999.05')), '₹999.05');
      expect(Formatters.rupees(Money.parse('-1000')), '-₹1,000.00');
    });

    test('signed values', () {
      expect(Formatters.signedRupees(Money.parse('12.5')), '+₹12.50');
      expect(Formatters.signedRupees(Money.zero), '₹0.00');
      expect(Formatters.signedPercent(1234), '+12.34%');
      expect(Formatters.signedPercent(-5), '-0.05%');
      expect(Formatters.signedPercent(0), '0.00%');
    });
  });
}
