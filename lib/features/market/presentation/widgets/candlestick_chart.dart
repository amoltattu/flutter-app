import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/market_candle_store.dart';
import '../../domain/candle.dart';
import '../../domain/stock_quote.dart';

/// Interactive OHLC candlestick chart rendered with [CustomPainter] inside
/// a [RepaintBoundary] for smooth realtime ticks and touch/hover inspection.
class CandlestickChart extends StatefulWidget {
  const CandlestickChart({
    super.key,
    required this.symbol,
    required this.candlesListenable,
    required this.quoteListenable,
    required this.intervalListenable,
    required this.onIntervalChanged,
    this.height = 230,
  });

  final String symbol;
  final ValueListenable<List<Candle>> candlesListenable;
  final ValueListenable<StockQuote> quoteListenable;
  final ValueListenable<ChartInterval> intervalListenable;
  final ValueChanged<ChartInterval> onIntervalChanged;
  final double height;

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart> {
  int? _selectedIndex;

  void _updateTouchIndex(Offset localPosition, double width, int candleCount) {
    if (candleCount <= 0) return;
    const rightAxisWidth = 66.0;
    final plotWidth = max(1.0, width - rightAxisWidth);
    final clampedX = localPosition.dx.clamp(0.0, plotWidth - 0.01);
    final idx = ((clampedX / plotWidth) * candleCount)
        .floor()
        .clamp(0, candleCount - 1);
    if (_selectedIndex != idx) {
      setState(() => _selectedIndex = idx);
    }
  }

  void _clearSelection() {
    if (_selectedIndex != null) {
      setState(() => _selectedIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<List<Candle>>(
        valueListenable: widget.candlesListenable,
        builder: (context, candles, _) {
          if (candles.isEmpty) {
            return SizedBox(
              height: widget.height,
              child: const Center(
                child: Text(
                  'Waiting for market candles...',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
          }

          final activeIdx = (_selectedIndex != null &&
                  _selectedIndex! >= 0 &&
                  _selectedIndex! < candles.length)
              ? _selectedIndex!
              : candles.length - 1;
          final activeCandle = candles[activeIdx];
          final candleColor =
              activeCandle.isBullish ? AppColors.gain : AppColors.loss;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // OHLC readout + candle interval selector
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        _OhlcChip(
                          label: 'O',
                          paise: activeCandle.openPaise,
                          color: candleColor,
                        ),
                        _OhlcChip(
                          label: 'H',
                          paise: activeCandle.highPaise,
                          color: candleColor,
                        ),
                        _OhlcChip(
                          label: 'L',
                          paise: activeCandle.lowPaise,
                          color: candleColor,
                        ),
                        _OhlcChip(
                          label: 'C',
                          paise: activeCandle.closePaise,
                          color: candleColor,
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<ChartInterval>(
                    valueListenable: widget.intervalListenable,
                    builder: (context, interval, _) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final option in ChartInterval.values) ...[
                            InkWell(
                              onTap: () => widget.onIntervalChanged(option),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: interval == option
                                      ? AppColors.accentTint(44)
                                      : AppColors.scaffoldBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: interval == option
                                        ? AppColors.accent
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  option.label,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: interval == option
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            if (option != ChartInterval.values.last)
                              const SizedBox(width: 4),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: widget.height,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return MouseRegion(
                      onHover: (event) => _updateTouchIndex(
                        event.localPosition,
                        constraints.maxWidth,
                        candles.length,
                      ),
                      onExit: (_) => _clearSelection(),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => _updateTouchIndex(
                          d.localPosition,
                          constraints.maxWidth,
                          candles.length,
                        ),
                        onPanStart: (d) => _updateTouchIndex(
                          d.localPosition,
                          constraints.maxWidth,
                          candles.length,
                        ),
                        onPanUpdate: (d) => _updateTouchIndex(
                          d.localPosition,
                          constraints.maxWidth,
                          candles.length,
                        ),
                        onPanEnd: (_) => _clearSelection(),
                        child: ValueListenableBuilder<StockQuote>(
                          valueListenable: widget.quoteListenable,
                          builder: (context, quote, _) {
                            return CustomPaint(
                              size: Size(
                                constraints.maxWidth,
                                widget.height,
                              ),
                              painter: _CandlestickPainter(
                                candles: candles,
                                ltpPaise: quote.ltpPaise,
                                selectedIndex: _selectedIndex,
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OhlcChip extends StatelessWidget {
  const _OhlcChip({
    required this.label,
    required this.paise,
    required this.color,
  });

  final String label;
  final int paise;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          TextSpan(
            text: Money.formatPaise(paise, withSymbol: false),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  _CandlestickPainter({
    required this.candles,
    required this.ltpPaise,
    required this.selectedIndex,
  });

  final List<Candle> candles;
  final int ltpPaise;
  final int? selectedIndex;

  static const double _rightAxisWidth = 66.0;
  static const double _topPadding = 10.0;
  static const double _bottomPadding = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty || size.width <= _rightAxisWidth || size.height <= 30) {
      return;
    }

    final plotWidth = size.width - _rightAxisWidth;
    final plotHeight = size.height - _topPadding - _bottomPadding;

    var minPaise = candles.first.lowPaise;
    var maxPaise = candles.first.highPaise;
    for (final c in candles) {
      if (c.lowPaise < minPaise) minPaise = c.lowPaise;
      if (c.highPaise > maxPaise) maxPaise = c.highPaise;
    }
    if (ltpPaise < minPaise) minPaise = ltpPaise;
    if (ltpPaise > maxPaise) maxPaise = ltpPaise;

    // Add 8% vertical breathing room so wicks never clip
    final rawSpan = max(100, maxPaise - minPaise);
    final padPaise = (rawSpan * 0.08).round();
    final minBound = max(0, minPaise - padPaise);
    final maxBound = maxPaise + padPaise;
    final span = max(1, maxBound - minBound);

    double yForPrice(int paise) {
      final ratio = (paise - minBound) / span;
      return _topPadding + plotHeight * (1.0 - ratio);
    }

    // Horizontal gridlines & right-axis price labels
    final gridPaint = Paint()
      ..color = AppColors.border.withAlpha(110)
      ..strokeWidth = 0.7;

    const gridRows = 4;
    for (var i = 0; i <= gridRows; i++) {
      final frac = i / gridRows;
      final price = (maxBound - span * frac).round();
      final y = _topPadding + plotHeight * frac;
      canvas.drawLine(Offset(0, y), Offset(plotWidth, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: Money.formatPaise(price, withSymbol: false),
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textMuted,
            fontFeatures: AppTextStyles.tabular,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: _rightAxisWidth - 6);
      tp.paint(canvas, Offset(plotWidth + 6, y - tp.height / 2));
    }

    // Right axis separator line
    canvas.drawLine(
      Offset(plotWidth, 0),
      Offset(plotWidth, size.height),
      gridPaint,
    );

    // Draw candles
    final slotWidth = plotWidth / candles.length;
    final bodyWidth = (slotWidth * 0.62).clamp(3.0, 14.0);
    final wickPaint = Paint()..strokeWidth = 1.4;
    final bodyPaint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final color = c.isBullish ? AppColors.gain : AppColors.loss;
      final centerX = slotWidth * i + slotWidth / 2;

      final yHigh = yForPrice(c.highPaise);
      final yLow = yForPrice(c.lowPaise);
      final yOpen = yForPrice(c.openPaise);
      final yClose = yForPrice(c.closePaise);

      wickPaint.color = color;
      canvas.drawLine(
        Offset(centerX, yHigh),
        Offset(centerX, yLow),
        wickPaint,
      );

      final top = min(yOpen, yClose);
      final bottom = max(yOpen, yClose);
      final rectHeight = max(2.0, bottom - top);

      bodyPaint.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            centerX - bodyWidth / 2,
            top,
            bodyWidth,
            rectHeight,
          ),
          const Radius.circular(1.5),
        ),
        bodyPaint,
      );
    }

    // Crosshair for hovered/selected candle
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < candles.length) {
      final selX = slotWidth * selectedIndex! + slotWidth / 2;
      final selY = yForPrice(candles[selectedIndex!].closePaise);
      final crossPaint = Paint()
        ..color = AppColors.textSecondary.withAlpha(140)
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(selX, _topPadding),
        Offset(selX, _topPadding + plotHeight),
        crossPaint,
      );
      canvas.drawLine(
        Offset(0, selY),
        Offset(plotWidth, selY),
        crossPaint,
      );
    }

    // Live LTP dashed horizontal line + right-axis price pill
    final ltpY = yForPrice(ltpPaise);
    final lastBullish = candles.last.isBullish;
    final ltpColor = lastBullish ? AppColors.gain : AppColors.loss;
    final dashPaint = Paint()
      ..color = ltpColor.withAlpha(190)
      ..strokeWidth = 1.0;

    const dashWidth = 4.0;
    const dashGap = 3.0;
    var x = 0.0;
    while (x < plotWidth) {
      final endX = min(x + dashWidth, plotWidth);
      canvas.drawLine(Offset(x, ltpY), Offset(endX, ltpY), dashPaint);
      x += dashWidth + dashGap;
    }

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(plotWidth + 2, ltpY - 9, _rightAxisWidth - 4, 18),
      const Radius.circular(4),
    );
    canvas.drawRRect(pillRect, Paint()..color = ltpColor);

    final ltpText = TextPainter(
      text: TextSpan(
        text: Money.formatPaise(ltpPaise, withSymbol: false),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontFeatures: AppTextStyles.tabular,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: _rightAxisWidth - 8);
    ltpText.paint(
      canvas,
      Offset(plotWidth + 5, ltpY - ltpText.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CandlestickPainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.ltpPaise != ltpPaise ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
