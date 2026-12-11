enum OrderSide { buy, sell }

/// Immutable record of an executed market order.
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executionPricePaise,
    required this.totalValuePaise,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int executionPricePaise;
  final int totalValuePaise;
  final DateTime executedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'executionPricePaise': executionPricePaise,
        'totalValuePaise': totalValuePaise,
        'executedAt': executedAt.toIso8601String(),
      };

  factory Order.fromJson(Map<String, dynamic> json) {
    final sideName = json['side'] as String?;
    final parsedSide =
        sideName == OrderSide.sell.name ? OrderSide.sell : OrderSide.buy;
    final rawDate = json['executedAt'] as String?;
    final parsedDate =
        rawDate != null ? DateTime.tryParse(rawDate) : null;

    return Order(
      id: (json['id'] as String?) ?? '',
      symbol: (json['symbol'] as String?) ?? '',
      side: parsedSide,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      executionPricePaise: (json['executionPricePaise'] as num?)?.toInt() ?? 0,
      totalValuePaise: (json['totalValuePaise'] as num?)?.toInt() ?? 0,
      executedAt: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
