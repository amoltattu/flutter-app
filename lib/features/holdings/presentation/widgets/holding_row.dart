import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../market/domain/stock_quote.dart';
import '../../domain/holding.dart';
import '../../domain/holding_snapshot.dart';

/// Individual holding row that listens only to its own symbol's [ValueListenable]
/// inside a [RepaintBoundary], updating LTP, Current Value, and P&L in place.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.quoteListenable,
    required this.onTap,
  });

  final Holding holding;
  final ValueListenable<StockQuote> quoteListenable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 0.7),
            ),
          ),
          child: Row(
            children: [
              // Static holding position details (never rebuilt on price ticks)
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(holding.symbol, style: AppTextStyles.symbol),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Qty ${holding.quantity}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                              fontFeatures: AppTextStyles.tabular,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Avg ${Money.formatPaise(holding.avgCostPaise)}  •  '
                      'Inv ${Money.formatPaise(holding.totalInvestedPaise)}',
                      style: AppTextStyles.numericSub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Realtime valuation & P&L columns
              Expanded(
                flex: 5,
                child: ValueListenableBuilder<StockQuote>(
                  valueListenable: quoteListenable,
                  builder: (context, quote, _) {
                    final valuation = HoldingValuation.compute(
                      holding,
                      quote.ltpPaise,
                    );
                    final pnlColor = AppColors.pnlColor(valuation.pnlPaise);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Text(
                                Money.formatPaise(
                                  valuation.pnlPaise,
                                  showSign: true,
                                ),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: pnlColor,
                                  fontFeatures: AppTextStyles.tabular,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              Money.formatPercent(valuation.pnlPercent),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pnlColor,
                                fontFeatures: AppTextStyles.tabular,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Val ${Money.formatPaise(valuation.currentValuePaise)}  •  '
                          'LTP ${Money.formatPaise(valuation.ltpPaise)}',
                          style: AppTextStyles.numericSub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
