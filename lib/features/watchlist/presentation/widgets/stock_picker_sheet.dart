import 'package:flutter/material.dart';

import '../../../../core/constants/stocks_catalog.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../market/domain/market_feed.dart';
import '../../../market/domain/stock_quote.dart';
import '../watchlist_controller.dart';

Future<void> showStockPickerSheet(
  BuildContext context, {
  required String watchlistId,
  required WatchlistController watchlistController,
  required MarketFeed marketFeed,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => _StockPickerSheet(
      watchlistId: watchlistId,
      watchlistController: watchlistController,
      marketFeed: marketFeed,
    ),
  );
}

class _StockPickerSheet extends StatefulWidget {
  const _StockPickerSheet({
    required this.watchlistId,
    required this.watchlistController,
    required this.marketFeed,
  });

  final String watchlistId;
  final WatchlistController watchlistController;
  final MarketFeed marketFeed;

  @override
  State<_StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<_StockPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.78;
    final trimmed = _query.trim().toUpperCase();
    final filtered = StocksCatalog.all.where((s) {
      if (trimmed.isEmpty) return true;
      return s.symbol.contains(trimmed) ||
          s.companyName.toUpperCase().contains(trimmed) ||
          s.sector.toUpperCase().contains(trimmed);
    }).toList();

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Add Stocks to Watchlist',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => widget.watchlistController
                      .addAllStocks(widget.watchlistId),
                  child: const Text('Add All 10'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: 'Filter 10 NSE stocks...',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: AppColors.scaffoldBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: AnimatedBuilder(
              animation: widget.watchlistController,
              builder: (context, _) {
                final matching = widget.watchlistController.watchlists
                    .where((wl) => wl.id == widget.watchlistId)
                    .toList();
                final members = matching.isEmpty
                    ? <String>{}
                    : matching.first.symbols.toSet();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'No matching stocks found.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    color: AppColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final stock = filtered[index];
                    final isAdded = members.contains(stock.symbol);

                    return ListTile(
                      onTap: () => widget.watchlistController.toggleStock(
                        widget.watchlistId,
                        stock.symbol,
                      ),
                      title: Row(
                        children: [
                          Text(stock.symbol, style: AppTextStyles.symbol),
                          const SizedBox(width: 8),
                          Text(
                            stock.sector,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        stock.companyName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<StockQuote>(
                            valueListenable:
                                widget.marketFeed.listenTo(stock.symbol),
                            builder: (context, quote, _) => Text(
                              Money.formatPaise(quote.ltpPaise),
                              style: AppTextStyles.priceRow,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            isAdded
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: isAdded
                                ? AppColors.gain
                                : AppColors.textSecondary,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
