import 'package:flutter/foundation.dart';

import 'stock_quote.dart';

/// Single source of truth for realtime stock prices across the entire app.
abstract class MarketFeed {
  List<String> get symbols;

  /// Per-symbol [ValueListenable] so widgets bind only to the stocks they show.
  ValueListenable<StockQuote> listenTo(String symbol);

  /// Synchronous read of the latest quote for [symbol].
  StockQuote currentQuote(String symbol);

  /// Configurable ticks per second *per stock* (overall rate = rate * 10).
  ValueListenable<int> get tickRatePerStock;

  ValueListenable<bool> get isRunning;

  void setTickRatePerStock(int ticksPerSec);
  void start();
  void stop();
  void toggleRunning();
  void dispose();
}
