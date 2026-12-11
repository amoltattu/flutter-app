import '../../../core/money/money.dart';

enum TickDirection { up, down, flat }

/// Immutable realtime market quote for a single stock symbol.
class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.companyName,
    required this.sector,
    required this.prevClosePaise,
    required this.ltpPaise,
    required this.lastDirection,
    required this.tickSeq,
  });

  final String symbol;
  final String companyName;
  final String sector;
  final int prevClosePaise;
  final int ltpPaise;
  final TickDirection lastDirection;

  /// Monotonically increasing per-symbol tick counter so UI flash cells
  /// detect every new tick even if a price happens to revisit a value.
  final int tickSeq;

  int get changePaise => ltpPaise - prevClosePaise;

  double get changePercent =>
      Money.percentValue(changePaise, prevClosePaise);

  StockQuote copyWith({
    int? ltpPaise,
    TickDirection? lastDirection,
    int? tickSeq,
  }) {
    return StockQuote(
      symbol: symbol,
      companyName: companyName,
      sector: sector,
      prevClosePaise: prevClosePaise,
      ltpPaise: ltpPaise ?? this.ltpPaise,
      lastDirection: lastDirection ?? this.lastDirection,
      tickSeq: tickSeq ?? this.tickSeq,
    );
  }
}
