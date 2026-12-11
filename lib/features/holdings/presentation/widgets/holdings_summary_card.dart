import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../market/domain/market_feed.dart';
import '../../domain/holding.dart';
import '../../domain/holding_snapshot.dart';

/// Top portfolio aggregate card displaying Total Invested, Current Value,
/// and Total P&L (₹ and %), always matching the exact sum of the rows below.
class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({
    super.key,
    required this.holdings,
    required this.marketFeed,
    required this.walletBalancePaise,
  });

  final List<Holding> holdings;
  final MarketFeed marketFeed;
  final int walletBalancePaise;

  @override
  Widget build(BuildContext context) {
    final List<Listenable> listenables = [
      for (final h in holdings) marketFeed.listenTo(h.symbol),
    ];

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge(listenables),
        builder: (context, _) {
          final summary = PortfolioSummary.fromHoldings(holdings, marketFeed);
          final pnlColor = AppColors.pnlColor(summary.totalPnlPaise);
          final pnlFormatted = Money.formatPaise(
            summary.totalPnlPaise,
            showSign: true,
          );
          final pnlPctFormatted = Money.formatPercent(summary.totalPnlPercent);

          return Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TOTAL P&L',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  pnlFormatted,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: pnlColor,
                                    fontFeatures: AppTextStyles.tabular,
                                    letterSpacing: -0.3,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: pnlColor.withAlpha(30),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  pnlPctFormatted,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: pnlColor,
                                    fontFeatures: AppTextStyles.tabular,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'CASH BALANCE',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Money.formatPaise(walletBalancePaise),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricBlock(
                        label: 'Invested',
                        value: Money.formatPaise(summary.totalInvestedPaise),
                      ),
                    ),
                    Expanded(
                      child: _MetricBlock(
                        label: 'Current Value',
                        value: Money.formatPaise(summary.totalCurrentValuePaise),
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: AppTextStyles.tabular,
          ),
        ),
      ],
    );
  }
}
