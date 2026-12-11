import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../domain/market_feed.dart';
import '../domain/stock_quote.dart';

/// Frame-paced mock market-data feed powering all screens in the app.
///
/// Uses a single 50 Hz scheduler timer and an accumulator to emit ticks at the
/// configured per-stock rate (including stress levels of 5-20+ ticks/sec/stock)
/// without flooding the Dart event loop or rebuilding unrelated widgets.
class MockMarketFeed implements MarketFeed {
  MockMarketFeed({
    int initialTickRatePerStock = defaultTickRatePerStock,
    bool autoStart = true,
    int? randomSeed,
  })  : _random = Random(randomSeed),
        _tickRatePerStock = ValueNotifier<int>(
          initialTickRatePerStock.clamp(minTickRate, maxTickRate),
        ),
        _isRunning = ValueNotifier<bool>(false) {
    for (final stock in StocksCatalog.all) {
      _notifiers[stock.symbol] = ValueNotifier<StockQuote>(
        StockQuote(
          symbol: stock.symbol,
          companyName: stock.companyName,
          sector: stock.sector,
          prevClosePaise: stock.initialPricePaise,
          ltpPaise: stock.initialPricePaise,
          lastDirection: TickDirection.flat,
          tickSeq: 0,
        ),
      );
    }

    if (autoStart) {
      start();
    }
  }

  static const int defaultTickRatePerStock = 1;
  static const int minTickRate = 1;
  static const int maxTickRate = 20;
  static const Duration _schedulerInterval = Duration(milliseconds: 20);

  final Random _random;
  final Map<String, ValueNotifier<StockQuote>> _notifiers = {};
  final ValueNotifier<int> _tickRatePerStock;
  final ValueNotifier<bool> _isRunning;

  Timer? _timer;
  double _pendingTicks = 0;
  int _roundRobinIndex = 0;
  bool _disposed = false;

  @override
  List<String> get symbols => StocksCatalog.symbols;

  @override
  ValueListenable<int> get tickRatePerStock => _tickRatePerStock;

  @override
  ValueListenable<bool> get isRunning => _isRunning;

  @override
  ValueListenable<StockQuote> listenTo(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  @override
  StockQuote currentQuote(String symbol) => listenTo(symbol).value;

  @override
  void setTickRatePerStock(int ticksPerSec) {
    if (_disposed) return;
    _tickRatePerStock.value = ticksPerSec.clamp(minTickRate, maxTickRate);
  }

  @override
  void start() {
    if (_disposed || _timer != null) return;
    _isRunning.value = true;
    _timer = Timer.periodic(_schedulerInterval, (_) => _onSchedulerTick());
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _pendingTicks = 0;
    if (!_disposed) {
      _isRunning.value = false;
    }
  }

  @override
  void toggleRunning() {
    if (_isRunning.value) {
      stop();
    } else {
      start();
    }
  }

  void _onSchedulerTick() {
    if (_disposed) return;
    final totalTicksPerSec = _tickRatePerStock.value * _notifiers.length;
    _pendingTicks += totalTicksPerSec * (_schedulerInterval.inMilliseconds / 1000.0);

    var count = _pendingTicks.floor();
    if (count <= 0) return;
    _pendingTicks -= count;

    // Cap burst per 20ms frame so background resume never stalls UI
    final maxBurst = _notifiers.length * 2;
    if (count > maxBurst) {
      count = maxBurst;
    }

    final symbolList = StocksCatalog.symbols;
    for (var i = 0; i < count; i++) {
      // Mix round-robin fairness with jitter so all 10 stocks tick evenly
      if (_roundRobinIndex % symbolList.length == 0 && i == 0) {
        _roundRobinIndex = _random.nextInt(symbolList.length);
      }
      final symbol = symbolList[_roundRobinIndex % symbolList.length];
      _roundRobinIndex++;
      emitTickForSymbol(symbol);
    }
  }

  /// Emits a single realistic tick for [symbol], or sets an exact [overridePricePaise]
  /// (useful for deterministic unit & widget tests).
  void emitTickForSymbol(String symbol, {int? overridePricePaise}) {
    if (_disposed) return;
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }

    final current = notifier.value;
    final int nextPaise;

    if (overridePricePaise != null) {
      nextPaise = overridePricePaise.clamp(100, 1000000000);
    } else {
      // NSE tick size is 5 paise (₹0.05). Step between 1 and ~0.35% of price.
      final maxSteps = max(1, (current.ltpPaise * 0.0035 / 5).round());
      final magnitudeSteps = 1 + _random.nextInt(maxSteps);

      // Slight mean-reversion bias toward prevClose so prices don't pin at bounds
      final deviation = (current.ltpPaise - current.prevClosePaise) /
          current.prevClosePaise;
      final upProbability = (0.5 - deviation * 1.5).clamp(0.35, 0.65);
      final goUp = _random.nextDouble() < upProbability;

      final deltaPaise = (goUp ? 1 : -1) * magnitudeSteps * 5;
      final minAllowed = max(100, (current.prevClosePaise * 0.85).round());
      final maxAllowed = (current.prevClosePaise * 1.15).round();
      var candidate = (current.ltpPaise + deltaPaise).clamp(minAllowed, maxAllowed);
      if (candidate == current.ltpPaise) {
        candidate = (current.ltpPaise + (goUp ? -5 : 5))
            .clamp(minAllowed, maxAllowed);
      }
      nextPaise = candidate;
    }

    final TickDirection dir;
    if (nextPaise > current.ltpPaise) {
      dir = TickDirection.up;
    } else if (nextPaise < current.ltpPaise) {
      dir = TickDirection.down;
    } else {
      dir = TickDirection.flat;
    }

    notifier.value = current.copyWith(
      ltpPaise: nextPaise,
      lastDirection: dir,
      tickSeq: current.tickSeq + 1,
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    _tickRatePerStock.dispose();
    _isRunning.dispose();
  }
}
