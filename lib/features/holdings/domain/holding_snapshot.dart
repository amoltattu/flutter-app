import '../../../core/money/money.dart';
import '../../market/domain/market_feed.dart';
import 'holding.dart';

enum HoldingsSortField { pnl, symbol, currentValue }

/// Live valuation snapshot for a single holding row.
class HoldingValuation {
  const HoldingValuation({
    required this.holding,
    required this.ltpPaise,
    required this.currentValuePaise,
    required this.pnlPaise,
  });

  factory HoldingValuation.compute(Holding holding, int ltpPaise) {
    final currentValue = holding.quantity * ltpPaise;
    final pnl = currentValue - holding.totalInvestedPaise;
    return HoldingValuation(
      holding: holding,
      ltpPaise: ltpPaise,
      currentValuePaise: currentValue,
      pnlPaise: pnl,
    );
  }

  final Holding holding;
  final int ltpPaise;
  final int currentValuePaise;
  final int pnlPaise;

  int get investedPaise => holding.totalInvestedPaise;

  double get pnlPercent =>
      Money.percentValue(pnlPaise, holding.totalInvestedPaise);
}

/// Aggregate portfolio totals computed directly as the exact integer sum
/// of individual [HoldingValuation] rows.
class PortfolioSummary {
  const PortfolioSummary({
    required this.totalInvestedPaise,
    required this.totalCurrentValuePaise,
    required this.totalPnlPaise,
  });

  factory PortfolioSummary.fromHoldings(
    Iterable<Holding> holdings,
    MarketFeed marketFeed,
  ) {
    var invested = 0;
    var currentVal = 0;
    for (final h in holdings) {
      final ltp = marketFeed.currentQuote(h.symbol).ltpPaise;
      invested += h.totalInvestedPaise;
      currentVal += h.quantity * ltp;
    }
    return PortfolioSummary(
      totalInvestedPaise: invested,
      totalCurrentValuePaise: currentVal,
      totalPnlPaise: currentVal - invested,
    );
  }

  final int totalInvestedPaise;
  final int totalCurrentValuePaise;
  final int totalPnlPaise;

  double get totalPnlPercent =>
      Money.percentValue(totalPnlPaise, totalInvestedPaise);
}

/// Returns a deterministically sorted list of holdings for the active sort mode.
List<Holding> sortHoldings({
  required Iterable<Holding> holdings,
  required MarketFeed marketFeed,
  required HoldingsSortField sortField,
  required bool descending,
}) {
  final valuations = [
    for (final h in holdings)
      HoldingValuation.compute(h, marketFeed.currentQuote(h.symbol).ltpPaise),
  ];

  valuations.sort((a, b) {
    int cmp;
    switch (sortField) {
      case HoldingsSortField.pnl:
        cmp = a.pnlPaise.compareTo(b.pnlPaise);
      case HoldingsSortField.currentValue:
        cmp = a.currentValuePaise.compareTo(b.currentValuePaise);
      case HoldingsSortField.symbol:
        cmp = a.holding.symbol.compareTo(b.holding.symbol);
    }
    if (descending) {
      cmp = -cmp;
    }
    if (cmp != 0) return cmp;
    return a.holding.symbol.compareTo(b.holding.symbol);
  });

  return [for (final v in valuations) v.holding];
}
