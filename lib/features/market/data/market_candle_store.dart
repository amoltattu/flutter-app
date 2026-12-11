import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../domain/candle.dart';
import '../domain/market_feed.dart';
import '../domain/stock_quote.dart';

enum ChartInterval {
  fast('5T', 5),
  medium('10T', 10),
  wide('20T', 20);

  const ChartInterval(this.label, this.ticksPerCandle);

  final String label;
  final int ticksPerCandle;
}

/// Aggregates realtime [MarketFeed] ticks into rolling OHLC [Candle] series
/// per stock symbol, seeded with realistic historical bars on startup.
class MarketCandleStore {
  MarketCandleStore(
    this._marketFeed, {
    int historicalBars = 28,
    int maxBars = 60,
    int randomSeed = 42,
  })  : _maxBars = maxBars,
        _interval = ValueNotifier<ChartInterval>(ChartInterval.fast),
        _random = Random(randomSeed) {
    for (final symbol in _marketFeed.symbols) {
      final quote = _marketFeed.currentQuote(symbol);
      final seeded = _seedHistory(
        targetClosePaise: quote.ltpPaise,
        count: historicalBars,
      );
      _candlesBySymbol[symbol] = seeded;
      _notifiers[symbol] = ValueNotifier<List<Candle>>(
        List<Candle>.unmodifiable(seeded),
      );

      final quoteListenable = _marketFeed.listenTo(symbol);
      _lastSeqBySymbol[symbol] = quoteListenable.value.tickSeq;
      void listener() => _onQuoteTick(symbol, quoteListenable.value);
      _listeners[symbol] = listener;
      quoteListenable.addListener(listener);
    }
  }

  final MarketFeed _marketFeed;
  final int _maxBars;
  final Random _random;
  final ValueNotifier<ChartInterval> _interval;

  final Map<String, List<Candle>> _candlesBySymbol = {};
  final Map<String, ValueNotifier<List<Candle>>> _notifiers = {};
  final Map<String, int> _lastSeqBySymbol = {};
  final Map<String, VoidCallback> _listeners = {};
  bool _disposed = false;

  ValueListenable<ChartInterval> get interval => _interval;

  ValueListenable<List<Candle>> listenToCandles(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  List<Candle> currentCandles(String symbol) => listenToCandles(symbol).value;

  void setInterval(ChartInterval next) {
    if (_disposed || _interval.value == next) return;
    _interval.value = next;
  }

  List<Candle> _seedHistory({
    required int targetClosePaise,
    required int count,
  }) {
    // Build backwards from targetClosePaise so the final historical bar
    // aligns seamlessly with the live market opening price.
    final bars = List<Candle?>.filled(count, null);
    final now = DateTime.now();
    var close = targetClosePaise;

    for (var i = count - 1; i >= 0; i--) {
      final stepCount = 1 + _random.nextInt(max(2, (close * 0.006 / 5).round()));
      final goUp = _random.nextBool();
      final bodyDelta = (goUp ? 1 : -1) * stepCount * 5;
      final open = max(100, close - bodyDelta);

      final upperWick = (1 + _random.nextInt(max(1, stepCount ~/ 2))) * 5;
      final lowerWick = (1 + _random.nextInt(max(1, stepCount ~/ 2))) * 5;
      final high = max(open, close) + upperWick;
      final low = max(100, min(open, close) - lowerWick);

      bars[i] = Candle(
        index: i,
        timestamp: now.subtract(Duration(minutes: count - i)),
        openPaise: open,
        highPaise: high,
        lowPaise: low,
        closePaise: close,
        tickCount: ChartInterval.fast.ticksPerCandle,
      );
      close = open;
    }

    return [for (final c in bars) c!];
  }

  void _onQuoteTick(String symbol, StockQuote quote) {
    if (_disposed) return;
    if (quote.tickSeq == _lastSeqBySymbol[symbol]) return;
    _lastSeqBySymbol[symbol] = quote.tickSeq;

    final list = _candlesBySymbol[symbol];
    final notifier = _notifiers[symbol];
    if (list == null || notifier == null || list.isEmpty) return;

    final last = list.last;
    final ticksLimit = _interval.value.ticksPerCandle;
    if (last.tickCount >= ticksLimit) {
      final nextCandle = Candle(
        index: last.index + 1,
        timestamp: DateTime.now(),
        openPaise: last.closePaise,
        highPaise: max(last.closePaise, quote.ltpPaise),
        lowPaise: min(last.closePaise, quote.ltpPaise),
        closePaise: quote.ltpPaise,
        tickCount: 1,
      );
      list.add(nextCandle);
      if (list.length > _maxBars) {
        list.removeAt(0);
      }
    } else {
      list[list.length - 1] = last.addTick(quote.ltpPaise);
    }

    notifier.value = List<Candle>.unmodifiable(list);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final symbol in StocksCatalog.symbols) {
      final listener = _listeners[symbol];
      if (listener != null) {
        _marketFeed.listenTo(symbol).removeListener(listener);
      }
      _notifiers[symbol]?.dispose();
    }
    _listeners.clear();
    _notifiers.clear();
    _interval.dispose();
  }
}
