import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/order.dart';

/// Confirmation screen shown immediately after a Buy or Sell order executes.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
    required this.remainingBalancePaise,
    this.onViewHoldings,
  });

  final Order order;
  final int remainingBalancePaise;
  final VoidCallback? onViewHoldings;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final accent = isBuy ? AppColors.gain : AppColors.loss;
    final sideLabel = isBuy ? 'BUY' : 'SELL';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: accent.withAlpha(32),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: 2),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 38,
                  color: accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '$sideLabel Order Executed',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${order.quantity} share${order.quantity == 1 ? '' : 's'} of ${order.symbol} '
                'at ${Money.formatPaise(order.executionPricePaise)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _DetailRow(
                      label: 'Symbol',
                      value: order.symbol,
                      valueBold: true,
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Side',
                      value: sideLabel,
                      valueColor: accent,
                      valueBold: true,
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Quantity',
                      value: '${order.quantity}',
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Executed LTP',
                      value: Money.formatPaise(order.executionPricePaise),
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Order Value',
                      value: Money.formatPaise(order.totalValuePaise),
                      valueBold: true,
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Available Balance',
                      value: Money.formatPaise(remainingBalancePaise),
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    _DetailRow(
                      label: 'Order ID',
                      value: order.id,
                      valueColor: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  if (onViewHoldings != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          onViewHoldings!();
                        },
                        child: const Text('View Holdings'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool valueBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: valueBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
        ),
      ],
    );
  }
}
