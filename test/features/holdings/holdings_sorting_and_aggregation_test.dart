import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/constants/stocks_catalog.dart';
import 'package:pulse_trade/features/holdings/domain/holding.dart';
import 'package:pulse_trade/features/holdings/domain/holding_snapshot.dart';
import 'package:pulse_trade/features/market/data/mock_market_feed.dart';

void main() {
  group('Holdings sorting & aggregate summary', () {
    test('reorders dynamically when a holding crosses from loss to gain', () {
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      // Invest ₹10,000 in INFY (10 shares @ 1000.00) and ₹10,000 in SBIN (10 shares @ 1000.00)
      const holdings = [
        Holding(symbol: 'INFY', quantity: 10, totalInvestedPaise: 1000000),
        Holding(symbol: 'SBIN', quantity: 10, totalInvestedPaise: 1000000),
      ];

      // Initially SBIN is in profit (+₹500), INFY is at loss (-₹500)
      feed.emitTickForSymbol('SBIN', overridePricePaise: 105000);
      feed.emitTickForSymbol('INFY', overridePricePaise: 95000);

      var sorted = sortHoldings(
        holdings: holdings,
        marketFeed: feed,
        sortField: HoldingsSortField.pnl,
        descending: true,
      );
      expect(sorted.map((h) => h.symbol), equals(['SBIN', 'INFY']));

      // INFY rallies to ₹1,200 (+₹2,000 profit), overtaking SBIN
      feed.emitTickForSymbol('INFY', overridePricePaise: 120000);
      sorted = sortHoldings(
        holdings: holdings,
        marketFeed: feed,
        sortField: HoldingsSortField.pnl,
        descending: true,
      );
      expect(sorted.map((h) => h.symbol), equals(['INFY', 'SBIN']));
    });

    test('aggregate summary equals exact sum of all 10 holding rows', () {
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      final holdings = [
        for (var i = 0; i < StocksCatalog.all.length; i++)
          Holding(
            symbol: StocksCatalog.all[i].symbol,
            quantity: i + 1,
            totalInvestedPaise:
                (i + 1) * (StocksCatalog.all[i].initialPricePaise - 150),
          ),
      ];

      // Move all 10 prices
      for (var i = 0; i < StocksCatalog.all.length; i++) {
        final sym = StocksCatalog.all[i].symbol;
        feed.emitTickForSymbol(
          sym,
          overridePricePaise: StocksCatalog.all[i].initialPricePaise + (i * 75),
        );
      }

      final summary = PortfolioSummary.fromHoldings(holdings, feed);
      final rows = [
        for (final h in holdings)
          HoldingValuation.compute(h, feed.currentQuote(h.symbol).ltpPaise),
      ];

      final sumInvested = rows.fold<int>(0, (acc, r) => acc + r.investedPaise);
      final sumCurrent =
          rows.fold<int>(0, (acc, r) => acc + r.currentValuePaise);
      final sumPnl = rows.fold<int>(0, (acc, r) => acc + r.pnlPaise);

      expect(summary.totalInvestedPaise, sumInvested);
      expect(summary.totalCurrentValuePaise, sumCurrent);
      expect(summary.totalPnlPaise, sumPnl);
    });
  });
}
