import 'package:flutter/material.dart';

import '../../../../core/constants/stocks_catalog.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/market_candle_store.dart';
import '../../domain/market_feed.dart';
import '../../domain/stock_quote.dart';
import 'candlestick_chart.dart';

/// Modal bottom sheet showing the live OHLC Candlestick Chart for any stock
/// with a direct Trade action.
Future<void> showStockChartSheet(
  BuildContext context, {
  required String symbol,
  required MarketFeed marketFeed,
  required MarketCandleStore candleStore,
  required VoidCallback onTrade,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<StockQuote>(
            valueListenable: marketFeed.listenTo(symbol),
            builder: (context, quote, _) {
              final info = StocksCatalog.find(symbol);
              final chgColor = AppColors.pnlColor(quote.changePaise);
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(symbol, style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        )),
                        Text(
                          info?.companyName ?? symbol,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Money.formatPaise(quote.ltpPaise),
                        style: AppTextStyles.priceLarge,
                      ),
                      Text(
                        '${Money.formatPaise(quote.changePaise, showSign: true)} '
                        '(${Money.formatPercentChange(quote.changePaise, quote.prevClosePaise)})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: chgColor,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: CandlestickChart(
              symbol: symbol,
              candlesListenable: candleStore.listenToCandles(symbol),
              quoteListenable: marketFeed.listenTo(symbol),
              intervalListenable: candleStore.interval,
              onIntervalChanged: candleStore.setInterval,
              height: 260,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              onTrade();
            },
            icon: const Icon(Icons.swap_horiz_rounded),
            label: Text('Buy / Sell $symbol'),
          ),
        ],
      ),
    ),
  );
}
