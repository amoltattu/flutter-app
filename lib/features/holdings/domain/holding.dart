import '../../../core/money/money.dart';

/// Persisted portfolio position for a single stock symbol.
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalInvestedPaise,
  });

  final String symbol;
  final int quantity;
  final int totalInvestedPaise;

  /// Average acquisition cost per share in paise (half-up rounded).
  int get avgCostPaise => Money.average(totalInvestedPaise, quantity).paise;

  Holding copyWith({
    int? quantity,
    int? totalInvestedPaise,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      totalInvestedPaise: totalInvestedPaise ?? this.totalInvestedPaise,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'totalInvestedPaise': totalInvestedPaise,
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: (json['symbol'] as String?) ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      totalInvestedPaise: (json['totalInvestedPaise'] as num?)?.toInt() ?? 0,
    );
  }
}
