import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../data/market_candle_store.dart';
import '../domain/market_feed.dart';
import '../domain/stock_quote.dart';
import 'widgets/candlestick_chart.dart';
import 'widgets/stock_price_tile.dart';

/// Feature 2: Live Prices Mimic with integrated realtime Candlestick Chart.
///
/// Shows realtime prices for all 10 NSE stocks with configurable tick rates
/// (including stress-test levels) and isolated per-cell flash animations.
class LivePricesScreen extends StatefulWidget {
  const LivePricesScreen({
    super.key,
    required this.marketFeed,
    required this.candleStore,
    required this.onSelectStock,
  });

  final MarketFeed marketFeed;
  final MarketCandleStore candleStore;
  final ValueChanged<String> onSelectStock;

  @override
  State<LivePricesScreen> createState() => _LivePricesScreenState();
}

class _LivePricesScreenState extends State<LivePricesScreen> {
  static const List<int> _presetRates = [1, 2, 5, 10, 20];

  late String _chartSymbol;
  bool _showChart = true;

  @override
  void initState() {
    super.initState();
    _chartSymbol = widget.marketFeed.symbols.first;
  }

  void _focusChart(String symbol) {
    setState(() {
      _chartSymbol = symbol;
      _showChart = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final symbols = widget.marketFeed.symbols;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _MarketControlsBanner(
            marketFeed: widget.marketFeed,
            presetRates: _presetRates,
          ),
        ),
        SliverToBoxAdapter(
          child: _CandlestickPanel(
            selectedSymbol: _chartSymbol,
            symbols: symbols,
            marketFeed: widget.marketFeed,
            candleStore: widget.candleStore,
            expanded: _showChart,
            onToggleExpanded: () => setState(() => _showChart = !_showChart),
            onSelectSymbol: (sym) => setState(() => _chartSymbol = sym),
            onTrade: () => widget.onSelectStock(_chartSymbol),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            children: [
              Container(
                color: AppColors.surface,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SYMBOL / SECTOR',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    Text(
                      'LTP / CHG (%)',
                      style: AppTextStyles.caption,
                    ),
                    SizedBox(width: 36),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
            ],
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final symbol = symbols[index];
              final isCharted = _showChart && _chartSymbol == symbol;
              return StockPriceTile(
                key: ValueKey('live_$symbol'),
                symbol: symbol,
                quoteListenable: widget.marketFeed.listenTo(symbol),
                onTap: () => widget.onSelectStock(symbol),
                trailing: IconButton(
                  icon: Icon(
                    Icons.candlestick_chart_rounded,
                    size: 19,
                    color: isCharted ? AppColors.accent : AppColors.textMuted,
                  ),
                  tooltip: 'Chart $symbol',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _focusChart(symbol),
                ),
              );
            },
            childCount: symbols.length,
          ),
        ),
      ],
    );
  }
}

class _CandlestickPanel extends StatelessWidget {
  const _CandlestickPanel({
    required this.selectedSymbol,
    required this.symbols,
    required this.marketFeed,
    required this.candleStore,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onSelectSymbol,
    required this.onTrade,
  });

  final String selectedSymbol;
  final List<String> symbols;
  final MarketFeed marketFeed;
  final MarketCandleStore candleStore;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onSelectSymbol;
  final VoidCallback onTrade;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.candlestick_chart_rounded,
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedSymbol,
                  isDense: true,
                  dropdownColor: AppColors.surfaceElevated,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  items: [
                    for (final sym in symbols)
                      DropdownMenuItem(value: sym, child: Text(sym)),
                  ],
                  onChanged: (next) {
                    if (next != null) onSelectSymbol(next);
                  },
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<StockQuote>(
                valueListenable: marketFeed.listenTo(selectedSymbol),
                builder: (context, quote, _) {
                  final color = AppColors.pnlColor(quote.changePaise);
                  return Expanded(
                    child: Text(
                      '${Money.formatPaise(quote.ltpPaise)} '
                      '(${Money.formatPercentChange(quote.changePaise, quote.prevClosePaise)})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onTrade,
                child: const Text('Trade'),
              ),
              IconButton(
                icon: Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textSecondary,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: expanded ? 'Collapse chart' : 'Expand chart',
                onPressed: onToggleExpanded,
              ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: 8),
            CandlestickChart(
              symbol: selectedSymbol,
              candlesListenable: candleStore.listenToCandles(selectedSymbol),
              quoteListenable: marketFeed.listenTo(selectedSymbol),
              intervalListenable: candleStore.interval,
              onIntervalChanged: candleStore.setInterval,
              height: 190,
            ),
          ],
        ],
      ),
    );
  }
}

class _MarketControlsBanner extends StatelessWidget {
  const _MarketControlsBanner({
    required this.marketFeed,
    required this.presetRates,
  });

  final MarketFeed marketFeed;
  final List<int> presetRates;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _BreadthPill(marketFeed: marketFeed),
              const Spacer(),
              ValueListenableBuilder<bool>(
                valueListenable: marketFeed.isRunning,
                builder: (context, running, _) {
                  return InkWell(
                    onTap: marketFeed.toggleRunning,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: running
                            ? AppColors.gainTint(28)
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: running ? AppColors.gain : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 16,
                            color: running
                                ? AppColors.gain
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            running ? 'LIVE' : 'PAUSED',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: running
                                  ? AppColors.gain
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<int>(
            valueListenable: marketFeed.tickRatePerStock,
            builder: (context, rate, _) {
              final totalPerSec = rate * marketFeed.symbols.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Feed Speed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$rate/s per stock • $totalPerSec ticks/s total',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final preset in presetRates) ...[
                          _RateChip(
                            rate: preset,
                            selected: rate == preset,
                            onTap: () => marketFeed.setTickRatePerStock(preset),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RateChip extends StatelessWidget {
  const _RateChip({
    required this.rate,
    required this.selected,
    required this.onTap,
  });

  final int rate;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isStress = rate >= 5;
    final label = isStress ? '${rate}x Stress' : '${rate}x';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? (isStress ? AppColors.warning.withAlpha(36) : AppColors.accentTint(44))
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? (isStress ? AppColors.warning : AppColors.accent)
                : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected
                ? (isStress ? AppColors.warning : AppColors.accent)
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _BreadthPill extends StatelessWidget {
  const _BreadthPill({required this.marketFeed});

  final MarketFeed marketFeed;

  @override
  Widget build(BuildContext context) {
    final listenables = [
      for (final s in marketFeed.symbols) marketFeed.listenTo(s),
    ];

    return AnimatedBuilder(
      animation: Listenable.merge(listenables),
      builder: (context, _) {
        var adv = 0;
        var dec = 0;
        for (final s in marketFeed.symbols) {
          final chg = marketFeed.currentQuote(s).changePaise;
          if (chg > 0) {
            adv++;
          } else if (chg < 0) {
            dec++;
          }
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$adv Up',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.gain,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
            const Text(
              '  •  ',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            Text(
              '$dec Down',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.loss,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ],
        );
      },
    );
  }
}
