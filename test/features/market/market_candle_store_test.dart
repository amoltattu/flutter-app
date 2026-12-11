import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/features/market/data/market_candle_store.dart';
import 'package:pulse_trade/features/market/data/mock_market_feed.dart';

void main() {
  group('MarketCandleStore', () {
    test('seeds historical OHLC candles and rolls new candles as ticks arrive', () {
      final feed = MockMarketFeed(autoStart: false);
      final store = MarketCandleStore(feed, historicalBars: 20, maxBars: 25);
      addTearDown(() {
        store.dispose();
        feed.dispose();
      });

      final initial = store.currentCandles('RELIANCE');
      expect(initial.length, 20);
      for (final c in initial) {
        expect(c.highPaise >= c.openPaise, isTrue);
        expect(c.highPaise >= c.closePaise, isTrue);
        expect(c.lowPaise <= c.openPaise, isTrue);
        expect(c.lowPaise <= c.closePaise, isTrue);
      }

      // First tick opens a new candle (since seeded bars have tickCount == 5)
      final startPrice = feed.currentQuote('RELIANCE').ltpPaise;
      feed.emitTickForSymbol('RELIANCE', overridePricePaise: startPrice + 500);
      final afterFirstTick = store.currentCandles('RELIANCE');
      expect(afterFirstTick.length, 21);
      expect(afterFirstTick.last.highPaise, startPrice + 500);
      expect(afterFirstTick.last.closePaise, startPrice + 500);

      // Second tick updates high/low/close of the active forming candle
      feed.emitTickForSymbol('RELIANCE', overridePricePaise: startPrice - 300);
      final afterSecondTick = store.currentCandles('RELIANCE');
      expect(afterSecondTick.length, 21);
      expect(afterSecondTick.last.lowPaise, startPrice - 300);
      expect(afterSecondTick.last.closePaise, startPrice - 300);
      expect(afterSecondTick.last.tickCount, 2);
    });
  });
}
