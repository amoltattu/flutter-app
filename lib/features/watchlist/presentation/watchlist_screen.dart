import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../market/domain/market_feed.dart';
import '../../market/presentation/widgets/stock_price_tile.dart';
import '../domain/watchlist.dart';
import 'watchlist_controller.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_dialogs.dart';

/// Feature 1: Multi-watchlist manager with drag reordering, persistence,
/// stock picker, and tap-to-trade integration.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({
    super.key,
    required this.watchlistController,
    required this.marketFeed,
    required this.onSelectStock,
  });

  final WatchlistController watchlistController;
  final MarketFeed marketFeed;
  final ValueChanged<String> onSelectStock;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: watchlistController,
      builder: (context, _) {
        final watchlists = watchlistController.watchlists;
        final active = watchlistController.activeWatchlist;

        if (watchlists.isEmpty || active == null) {
          return _EmptyWatchlistsState(
            onCreate: () =>
                showCreateWatchlistDialog(context, watchlistController),
          );
        }

        return Column(
          children: [
            _WatchlistSelectorBar(
              watchlists: watchlists,
              activeId: active.id,
              onSelect: watchlistController.selectWatchlist,
              onCreate: () =>
                  showCreateWatchlistDialog(context, watchlistController),
              onRename: () => showRenameWatchlistDialog(
                context,
                watchlistController,
                watchlistId: active.id,
                currentName: active.name,
              ),
              onDelete: () => showDeleteWatchlistDialog(
                context,
                watchlistController,
                watchlistId: active.id,
                name: active.name,
              ),
              onAddStocks: () => showStockPickerSheet(
                context,
                watchlistId: active.id,
                watchlistController: watchlistController,
                marketFeed: marketFeed,
              ),
            ),
            if (active.symbols.isEmpty)
              Expanded(
                child: _EmptyWatchlistStocksState(
                  watchlistName: active.name,
                  onAddStocks: () => showStockPickerSheet(
                    context,
                    watchlistId: active.id,
                    watchlistController: watchlistController,
                    marketFeed: marketFeed,
                  ),
                ),
              )
            else ...[
              Container(
                color: AppColors.surface,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: const Row(
                  children: [
                    SizedBox(width: 28),
                    Expanded(
                      child: Text(
                        'STOCK (DRAG TO REORDER)',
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
              Expanded(
                child: ReorderableListView.builder(
                  key: ValueKey('watchlist_list_${active.id}'),
                  buildDefaultDragHandles: false,
                  itemCount: active.symbols.length,
                  onReorder: (oldIndex, newIndex) =>
                      watchlistController.reorderStock(
                    active.id,
                    oldIndex,
                    newIndex,
                  ),
                  proxyDecorator: (child, index, animation) {
                    return Material(
                      color: AppColors.surfaceElevated,
                      elevation: 6,
                      child: child,
                    );
                  },
                  itemBuilder: (context, index) {
                    final symbol = active.symbols[index];
                    return StockPriceTile(
                      key: ValueKey(symbol),
                      symbol: symbol,
                      quoteListenable: marketFeed.listenTo(symbol),
                      onTap: () => onSelectStock(symbol),
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        tooltip: 'Remove $symbol',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => watchlistController.removeStock(
                          active.id,
                          symbol,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _WatchlistSelectorBar extends StatelessWidget {
  const _WatchlistSelectorBar({
    required this.watchlists,
    required this.activeId,
    required this.onSelect,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    required this.onAddStocks,
  });

  final List<Watchlist> watchlists;
  final String activeId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreate;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onAddStocks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final wl in watchlists) ...[
                    _WatchlistTabChip(
                      label: '${wl.name} (${wl.symbols.length})',
                      selected: wl.id == activeId,
                      onTap: () => onSelect(wl.id),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('New'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: onCreate,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: 'Add stocks',
            onPressed: onAddStocks,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            color: AppColors.surfaceElevated,
            onSelected: (action) {
              if (action == 'rename') onRename();
              if (action == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Rename watchlist'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: AppColors.loss),
                    SizedBox(width: 10),
                    Text(
                      'Delete watchlist',
                      style: TextStyle(color: AppColors.loss),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WatchlistTabChip extends StatelessWidget {
  const _WatchlistTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentTint(44) : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _EmptyWatchlistsState extends StatelessWidget {
  const _EmptyWatchlistsState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmarks_outlined,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 14),
            const Text(
              'No Watchlists Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Create a watchlist to track live prices and quickly place trades.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create Watchlist'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWatchlistStocksState extends StatelessWidget {
  const _EmptyWatchlistStocksState({
    required this.watchlistName,
    required this.onAddStocks,
  });

  final String watchlistName;
  final VoidCallback onAddStocks;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.show_chart_rounded,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 14),
            Text(
              '"$watchlistName" is empty',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add from the 10 NSE stocks to monitor live prices and place orders.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAddStocks,
              icon: const Icon(Icons.playlist_add_rounded),
              label: const Text('Add Stocks'),
            ),
          ],
        ),
      ),
    );
  }
}
