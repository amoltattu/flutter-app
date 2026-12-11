/// Exact monetary value stored as integer paise (1 INR = 100 paise)
/// to eliminate IEEE-754 floating-point drift across order math and P&L.
class Money implements Comparable<Money> {
  const Money(this.paise);

  static const Money zero = Money(0);

  /// Creates [Money] from a decimal rupee string without touching `double`.
  factory Money.parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty money string');
    }
    final isNegative = trimmed.startsWith('-');
    final unsigned = (isNegative || trimmed.startsWith('+'))
        ? trimmed.substring(1)
        : trimmed;
    final parts = unsigned.split('.');
    if (parts.length > 2) {
      throw FormatException('Invalid money format: $raw');
    }
    final wholePart = parts[0].isEmpty ? '0' : parts[0];
    final whole = int.parse(wholePart);
    var fracPaise = 0;
    if (parts.length == 2 && parts[1].isNotEmpty) {
      final frac = parts[1];
      if (frac.length == 1) {
        fracPaise = int.parse(frac) * 10;
      } else if (frac.length == 2) {
        fracPaise = int.parse(frac);
      } else {
        // Round half-up on the 3rd decimal digit
        final base = int.parse(frac.substring(0, 2));
        final third = int.parse(frac[2]);
        fracPaise = third >= 5 ? base + 1 : base;
      }
    }
    final total = whole * 100 + fracPaise;
    return Money(isNegative ? -total : total);
  }

  /// Exact integer paise (1/100th of ₹1).
  final int paise;

  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;
  bool get isZero => paise == 0;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);
  Money operator *(int quantity) => Money(paise * quantity);

  /// Exact half-up average per unit in paise (uses BigInt to avoid overflow).
  static Money average(int totalPaise, int quantity) {
    if (quantity <= 0) return Money.zero;
    final absTotal = BigInt.from(totalPaise).abs();
    final qty = BigInt.from(quantity);
    final rounded = (absTotal * BigInt.two + qty) ~/ (BigInt.two * qty);
    final signed = totalPaise < 0 ? -rounded : rounded;
    return Money(signed.toInt());
  }

  /// Proportional cost basis removed when selling [sellQty] of [totalQty] shares,
  /// rounded half-up to the nearest paisa.
  static int proportionalCostPaise({
    required int totalInvestedPaise,
    required int totalQty,
    required int sellQty,
  }) {
    if (totalQty <= 0 || sellQty <= 0) return 0;
    if (sellQty >= totalQty) return totalInvestedPaise;
    final num = BigInt.from(totalInvestedPaise) * BigInt.from(sellQty);
    final den = BigInt.from(totalQty);
    final rounded = (num * BigInt.two + den) ~/ (BigInt.two * den);
    return rounded.toInt();
  }

  /// Formats using Indian rupee grouping, e.g., `₹12,34,567.89` or `+₹450.50`.
  String format({bool showSign = false, bool withSymbol = true}) {
    final absPaise = paise.abs();
    final whole = absPaise ~/ 100;
    final rem = absPaise % 100;

    final groupedWhole = _formatIndianGrouping(whole);
    final decimals = rem.toString().padLeft(2, '0');
    final symbol = withSymbol ? '₹' : '';

    final String sign;
    if (paise < 0) {
      sign = '-';
    } else if (showSign && paise > 0) {
      sign = '+';
    } else {
      sign = '';
    }
    return '$sign$symbol$groupedWhole.$decimals';
  }

  /// Compact Indian formatting for tight headers/cards when needed.
  static String formatPaise(
    int paise, {
    bool showSign = false,
    bool withSymbol = true,
  }) =>
      Money(paise).format(showSign: showSign, withSymbol: withSymbol);

  /// Formats a percentage change from [numeratorPaise] / [denominatorPaise].
  static String formatPercentChange(
    int numeratorPaise,
    int denominatorPaise, {
    bool showSign = true,
  }) {
    final pct = percentValue(numeratorPaise, denominatorPaise);
    return formatPercent(pct, showSign: showSign);
  }

  static double percentValue(int numeratorPaise, int denominatorPaise) {
    if (denominatorPaise == 0) return 0.0;
    return (numeratorPaise * 100.0) / denominatorPaise;
  }

  static String formatPercent(double pct, {bool showSign = true}) {
    // Avoid "-0.00%" when rounding tiny negative numbers near zero
    final normalized = pct.abs() < 0.005 ? 0.0 : pct;
    final sign = (showSign && normalized > 0) ? '+' : '';
    return '$sign${normalized.toStringAsFixed(2)}%';
  }

  static String _formatIndianGrouping(int whole) {
    final s = whole.toString();
    if (s.length <= 3) return s;

    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final chunks = <String>[];
    var idx = rest.length;
    while (idx > 0) {
      final start = (idx - 2) < 0 ? 0 : (idx - 2);
      chunks.add(rest.substring(start, idx));
      idx = start;
    }
    return '${chunks.reversed.join(',')},$lastThree';
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();
}
