import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/money/money.dart';

void main() {
  group('Money exact integer arithmetic & formatting', () {
    test('parses decimal strings without floating-point drift', () {
      expect(Money.parse('2945.50').paise, 294550);
      expect(Money.parse('0.1').paise + Money.parse('0.2').paise, 30);
      expect(Money.parse('-123.45').paise, -12345);
      expect(Money.parse('100.005').paise, 10001); // half-up rounding
    });

    test('formats Indian rupee grouping and signs accurately', () {
      expect(const Money(100000000).format(), '₹10,00,000.00');
      expect(const Money(294550).format(), '₹2,945.50');
      expect(const Money(50).format(), '₹0.50');
      expect(const Money(-12345).format(), '-₹123.45');
      expect(const Money(12345).format(showSign: true), '+₹123.45');
      expect(Money.zero.format(showSign: true), '₹0.00');
    });

    test('computes half-up average cost and proportional sold cost', () {
      // 3 @ 100.05 (30015) + 2 @ 100.08 (20016) = 50031 paise for 5 shares
      // 50031 / 5 = 10006.2 -> 10006 paise
      expect(Money.average(50031, 5).paise, 10006);

      // Half-up tie: 5 / 2 = 2.5 -> 3 paise
      expect(Money.average(5, 2).paise, 3);

      final soldCost = Money.proportionalCostPaise(
        totalInvestedPaise: 50031,
        totalQty: 5,
        sellQty: 2,
      );
      // 50031 * 2 / 5 = 20012.4 -> 20012
      expect(soldCost, 20012);
    });

    test('formats percentages cleanly without negative zero', () {
      expect(Money.formatPercent(-0.001), '0.00%');
      expect(Money.formatPercent(2.345), '+2.35%');
      expect(Money.formatPercent(-1.2), '-1.20%');
    });
  });
}
