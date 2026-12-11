import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/constants/stocks_catalog.dart';
import 'package:pulse_trade/features/market/data/mock_market_feed.dart';
import 'package:pulse_trade/features/market/domain/stock_quote.dart';

void main() {
  group('MockMarketFeed', () {
    test('exposes all 10 required NSE stocks', () {
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      expect(
        feed.symbols,
        equals(const [
          'RELIANCE',
          'TCS',
          'INFY',
          'HDFCBANK',
          'ICICIBANK',
          'SBIN',
          'ITC',
          'LT',
          'BHARTIARTL',
          'AXISBANK',
        ]),
      );
      expect(StocksCatalog.all.length, 10);
    });

    test('only notifies the ticked symbol notifier without touching others', () {
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      var relianceNotifications = 0;
      var tcsNotifications = 0;

      feed.listenTo('RELIANCE').addListener(() => relianceNotifications++);
      feed.listenTo('TCS').addListener(() => tcsNotifications++);

      final initialReliance = feed.currentQuote('RELIANCE').ltpPaise;
      feed.emitTickForSymbol(
        'RELIANCE',
        overridePricePaise: initialReliance + 500,
      );

      expect(relianceNotifications, 1);
      expect(tcsNotifications, 0);
      expect(feed.currentQuote('RELIANCE').lastDirection, TickDirection.up);
      expect(feed.currentQuote('TCS').tickSeq, 0);

      feed.emitTickForSymbol(
        'RELIANCE',
        overridePricePaise: initialReliance - 250,
      );
      expect(relianceNotifications, 2);
      expect(feed.currentQuote('RELIANCE').lastDirection, TickDirection.down);
    });

    test('supports configurable tick rates including stress levels', () {
      final feed = MockMarketFeed(autoStart: false, initialTickRatePerStock: 1);
      addTearDown(feed.dispose);

      expect(feed.tickRatePerStock.value, 1);
      feed.setTickRatePerStock(10);
      expect(feed.tickRatePerStock.value, 10);

      // Clamps out-of-range rates safely
      feed.setTickRatePerStock(999);
      expect(feed.tickRatePerStock.value, MockMarketFeed.maxTickRate);
    });
  });
}
