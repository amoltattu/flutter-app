import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/stocks_catalog.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/stock_quote.dart';
import 'price_flash_cell.dart';

/// Dense stock row used across Live Prices and Watchlists.
///
/// The static symbol/company metadata sits outside the [PriceFlashCell] so
/// market ticks never rebuild static widgets.
class StockPriceTile extends StatelessWidget {
  const StockPriceTile({
    super.key,
    required this.symbol,
    required this.quoteListenable,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  final String symbol;
  final ValueListenable<StockQuote> quoteListenable;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final info = StocksCatalog.find(symbol);
    final companyName = info?.companyName ?? symbol;
    final sector = info?.sector ?? 'NSE';

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.border, width: 0.7),
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          symbol,
                          style: AppTextStyles.symbol,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          sector,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    companyName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PriceFlashCell(quoteListenable: quoteListenable),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
