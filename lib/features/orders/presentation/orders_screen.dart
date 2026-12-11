import 'package:flutter/material.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/presentation/widgets/funds_sheet.dart';
import '../domain/order.dart';
import 'portfolio_controller.dart';

/// Orders & Wallet tab displaying persisted cash balance, trade shortcut,
/// portfolio reset option, and executed order history across restarts.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({
    super.key,
    required this.portfolioController,
    required this.onPlaceOrder,
  });

  final PortfolioController portfolioController;
  final ValueChanged<String> onPlaceOrder;

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset Demo Portfolio?'),
        content: const Text(
          'This restores your cash balance to ₹10,00,000.00 and clears all holdings and order history.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.loss),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      portfolioController.resetPortfolio();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: portfolioController,
      builder: (context, _) {
        final orders = portfolioController.orders;
        final balancePaise = portfolioController.walletBalancePaise;

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AVAILABLE CASH BALANCE',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Money.formatPaise(balancePaise),
                          style: AppTextStyles.priceLarge,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    onPressed: () => showFundsSheet(
                      context,
                      portfolioController: portfolioController,
                    ),
                    child: const Text('Funds'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: () => onPlaceOrder(StocksCatalog.symbols.first),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                    label: const Text('Trade'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Reset demo balance',
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => _confirmReset(context),
                  ),
                ],
              ),
            ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'ORDER HISTORY (${orders.length})',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Expanded(
              child: orders.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 46,
                              color: AppColors.textMuted,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No Executed Orders',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Your completed Buy and Sell orders will appear here and persist across restarts.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: AppColors.border,
                      ),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        final isBuy = order.side == OrderSide.buy;
                        final badgeColor =
                            isBuy ? AppColors.gain : AppColors.loss;

                        return ListTile(
                          onTap: () => onPlaceOrder(order.symbol),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          title: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withAlpha(30),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isBuy ? 'BUY' : 'SELL',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: badgeColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(order.symbol, style: AppTextStyles.symbol),
                              const Spacer(),
                              Text(
                                Money.formatPaise(order.totalValuePaise),
                                style: AppTextStyles.priceRow,
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Text(
                                  '${order.quantity} qty @ ${Money.formatPaise(order.executionPricePaise)}',
                                  style: AppTextStyles.numericSub,
                                ),
                                const Spacer(),
                                Text(
                                  _formatTimestamp(order.executedAt),
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  static String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')} $hh:$mm:$ss';
  }
}
