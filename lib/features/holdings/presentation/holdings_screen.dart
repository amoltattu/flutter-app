import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../market/domain/market_feed.dart';
import '../../orders/presentation/portfolio_controller.dart';
import '../domain/holding.dart';
import '../domain/holding_snapshot.dart';
import 'widgets/holding_row.dart';
import 'widgets/holdings_summary_card.dart';

/// Feature 4: Portfolio Holdings view with realtime P&L, live sorting,
/// exact aggregate summary, and tap-to-trade integration.
class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({
    super.key,
    required this.portfolioController,
    required this.marketFeed,
    required this.onSelectHolding,
    required this.onExploreMarkets,
  });

  final PortfolioController portfolioController;
  final MarketFeed marketFeed;
  final ValueChanged<String> onSelectHolding;
  final VoidCallback onExploreMarkets;

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsSortField _sortField = HoldingsSortField.pnl;
  bool _sortDescending = true;

  List<String> _orderedSymbols = const [];
  final Set<String> _subscribedSymbols = {};

  @override
  void initState() {
    super.initState();
    widget.portfolioController.addListener(_onPortfolioChanged);
    _syncSubscriptionsAndOrder(notify: false);
  }

  @override
  void didUpdateWidget(covariant HoldingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.portfolioController != widget.portfolioController) {
      oldWidget.portfolioController.removeListener(_onPortfolioChanged);
      widget.portfolioController.addListener(_onPortfolioChanged);
    }
    if (oldWidget.marketFeed != widget.marketFeed) {
      for (final sym in _subscribedSymbols) {
        oldWidget.marketFeed.listenTo(sym).removeListener(_onHeldPriceTick);
      }
      _subscribedSymbols.clear();
      _syncSubscriptionsAndOrder(notify: false);
    }
  }

  @override
  void dispose() {
    widget.portfolioController.removeListener(_onPortfolioChanged);
    for (final sym in _subscribedSymbols) {
      widget.marketFeed.listenTo(sym).removeListener(_onHeldPriceTick);
    }
    _subscribedSymbols.clear();
    super.dispose();
  }

  void _onPortfolioChanged() {
    if (!mounted) return;
    _syncSubscriptionsAndOrder(notify: true);
  }

  void _onHeldPriceTick() {
    if (!mounted) return;
    if (_sortField == HoldingsSortField.symbol) {
      // Symbol sort never changes on price ticks; rows & header update directly.
      return;
    }

    final sorted = sortHoldings(
      holdings: widget.portfolioController.holdings,
      marketFeed: widget.marketFeed,
      sortField: _sortField,
      descending: _sortDescending,
    );
    final nextSymbols = [for (final h in sorted) h.symbol];
    if (!listEquals(_orderedSymbols, nextSymbols)) {
      setState(() {
        _orderedSymbols = nextSymbols;
      });
    }
  }

  void _syncSubscriptionsAndOrder({required bool notify}) {
    final holdings = widget.portfolioController.holdings;
    final heldSet = {for (final h in holdings) h.symbol};

    // Detach listeners for symbols no longer held
    final removed = _subscribedSymbols.difference(heldSet);
    for (final sym in removed) {
      widget.marketFeed.listenTo(sym).removeListener(_onHeldPriceTick);
      _subscribedSymbols.remove(sym);
    }

    // Attach listeners for newly acquired symbols
    final added = heldSet.difference(_subscribedSymbols);
    for (final sym in added) {
      widget.marketFeed.listenTo(sym).addListener(_onHeldPriceTick);
      _subscribedSymbols.add(sym);
    }

    final sorted = sortHoldings(
      holdings: holdings,
      marketFeed: widget.marketFeed,
      sortField: _sortField,
      descending: _sortDescending,
    );
    final nextSymbols = [for (final h in sorted) h.symbol];

    if (notify) {
      setState(() {
        _orderedSymbols = nextSymbols;
      });
    } else {
      _orderedSymbols = nextSymbols;
    }
  }

  void _changeSort(HoldingsSortField field) {
    setState(() {
      if (_sortField == field) {
        _sortDescending = !_sortDescending;
      } else {
        _sortField = field;
        // Default: P&L & Value descending, Symbol ascending
        _sortDescending = field != HoldingsSortField.symbol;
      }
      final sorted = sortHoldings(
        holdings: widget.portfolioController.holdings,
        marketFeed: widget.marketFeed,
        sortField: _sortField,
        descending: _sortDescending,
      );
      _orderedSymbols = [for (final h in sorted) h.symbol];
    });
  }

  @override
  Widget build(BuildContext context) {
    final holdings = widget.portfolioController.holdings;

    if (holdings.isEmpty) {
      return _EmptyHoldingsState(
        walletBalancePaise: widget.portfolioController.walletBalancePaise,
        onExploreMarkets: widget.onExploreMarkets,
      );
    }

    final Map<String, Holding> bySymbol = {
      for (final h in holdings) h.symbol: h,
    };

    return Column(
      children: [
        HoldingsSummaryCard(
          holdings: holdings,
          marketFeed: widget.marketFeed,
          walletBalancePaise: widget.portfolioController.walletBalancePaise,
        ),
        _SortHeaderBar(
          activeField: _sortField,
          descending: _sortDescending,
          count: holdings.length,
          onSelectSort: _changeSort,
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Expanded(
          child: ListView.builder(
            itemCount: _orderedSymbols.length,
            itemBuilder: (context, index) {
              final symbol = _orderedSymbols[index];
              final holding = bySymbol[symbol];
              if (holding == null) return const SizedBox.shrink();

              return HoldingRow(
                key: ValueKey(symbol),
                holding: holding,
                quoteListenable: widget.marketFeed.listenTo(symbol),
                onTap: () => widget.onSelectHolding(symbol),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SortHeaderBar extends StatelessWidget {
  const _SortHeaderBar({
    required this.activeField,
    required this.descending,
    required this.count,
    required this.onSelectSort,
  });

  final HoldingsSortField activeField;
  final bool descending;
  final int count;
  final ValueChanged<HoldingsSortField> onSelectSort;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Text(
            'HOLDINGS ($count)',
            style: AppTextStyles.caption,
          ),
          const Spacer(),
          _SortChip(
            label: 'P&L',
            selected: activeField == HoldingsSortField.pnl,
            descending: descending,
            onTap: () => onSelectSort(HoldingsSortField.pnl),
          ),
          const SizedBox(width: 6),
          _SortChip(
            label: 'Value',
            selected: activeField == HoldingsSortField.currentValue,
            descending: descending,
            onTap: () => onSelectSort(HoldingsSortField.currentValue),
          ),
          const SizedBox(width: 6),
          _SortChip(
            label: 'Symbol',
            selected: activeField == HoldingsSortField.symbol,
            descending: descending,
            onTap: () => onSelectSort(HoldingsSortField.symbol),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.descending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool descending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentTint(40) : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 3),
              Icon(
                descending
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 12,
                color: AppColors.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyHoldingsState extends StatelessWidget {
  const _EmptyHoldingsState({
    required this.walletBalancePaise,
    required this.onExploreMarkets,
  });

  final int walletBalancePaise;
  final VoidCallback onExploreMarkets;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.pie_chart_outline_rounded,
              size: 52,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 14),
            const Text(
              'No Holdings Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Buy shares from any Watchlist or Live Markets row to build your portfolio.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onExploreMarkets,
              icon: const Icon(Icons.candlestick_chart_rounded),
              label: const Text('Browse Live Markets'),
            ),
          ],
        ),
      ),
    );
  }
}
