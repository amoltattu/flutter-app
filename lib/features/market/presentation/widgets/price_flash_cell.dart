import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/stock_quote.dart';

/// Displays live LTP, change (₹), and change (%) for a single stock.
///
/// Binds strictly to one symbol's [ValueListenable] inside a [RepaintBoundary]
/// so ticks only repaint this cell and never rebuild sibling rows or static labels.
class PriceFlashCell extends StatefulWidget {
  const PriceFlashCell({
    super.key,
    required this.quoteListenable,
    this.compact = false,
  });

  final ValueListenable<StockQuote> quoteListenable;
  final bool compact;

  @override
  State<PriceFlashCell> createState() => _PriceFlashCellState();
}

class _PriceFlashCellState extends State<PriceFlashCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  late int _lastSeenSeq;
  TickDirection _flashDirection = TickDirection.flat;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _lastSeenSeq = widget.quoteListenable.value.tickSeq;
    widget.quoteListenable.addListener(_onQuoteTick);
  }

  @override
  void didUpdateWidget(covariant PriceFlashCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quoteListenable != widget.quoteListenable) {
      oldWidget.quoteListenable.removeListener(_onQuoteTick);
      _lastSeenSeq = widget.quoteListenable.value.tickSeq;
      _flashDirection = TickDirection.flat;
      _flashController.reset();
      widget.quoteListenable.addListener(_onQuoteTick);
    }
  }

  void _onQuoteTick() {
    if (!mounted) return;
    final quote = widget.quoteListenable.value;
    if (quote.tickSeq == _lastSeenSeq) return;
    _lastSeenSeq = quote.tickSeq;

    if (quote.lastDirection != TickDirection.flat) {
      _flashDirection = quote.lastDirection;
      _flashController.forward(from: 0.0);
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.quoteListenable.removeListener(_onQuoteTick);
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quoteListenable.value;
    final changeColor = AppColors.pnlColor(quote.changePaise);
    final ltpFormatted = Money.formatPaise(quote.ltpPaise);
    final changeFormatted = Money.formatPaise(quote.changePaise, showSign: true);
    final pctFormatted = Money.formatPercentChange(
      quote.changePaise,
      quote.prevClosePaise,
    );

    final Color flashBaseColor;
    switch (_flashDirection) {
      case TickDirection.up:
        flashBaseColor = AppColors.gain;
      case TickDirection.down:
        flashBaseColor = AppColors.loss;
      case TickDirection.flat:
        flashBaseColor = Colors.transparent;
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flashController,
        builder: (context, child) {
          final t = 1.0 - Curves.easeOut.transform(_flashController.value);
          final alpha = _flashDirection == TickDirection.flat || !_flashController.isAnimating
              ? 0
              : (75 * t).round();
          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 8 : 10,
              vertical: widget.compact ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: flashBaseColor.withAlpha(alpha),
              borderRadius: BorderRadius.circular(8),
            ),
            child: child,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ltpFormatted,
              style: AppTextStyles.priceRow.copyWith(
                color: _flashController.isAnimating &&
                        _flashDirection != TickDirection.flat
                    ? flashBaseColor
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  changeFormatted,
                  style: AppTextStyles.numericSub.copyWith(color: changeColor),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: changeColor.withAlpha(28),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    pctFormatted,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: changeColor,
                      fontFeatures: AppTextStyles.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
