/// Immutable OHLC candlestick bar with exact integer-paise prices.
class Candle {
  const Candle({
    required this.index,
    required this.timestamp,
    required this.openPaise,
    required this.highPaise,
    required this.lowPaise,
    required this.closePaise,
    required this.tickCount,
  });

  final int index;
  final DateTime timestamp;
  final int openPaise;
  final int highPaise;
  final int lowPaise;
  final int closePaise;
  final int tickCount;

  bool get isBullish => closePaise >= openPaise;

  Candle addTick(int pricePaise) {
    return Candle(
      index: index,
      timestamp: timestamp,
      openPaise: openPaise,
      highPaise: pricePaise > highPaise ? pricePaise : highPaise,
      lowPaise: pricePaise < lowPaise ? pricePaise : lowPaise,
      closePaise: pricePaise,
      tickCount: tickCount + 1,
    );
  }
}
