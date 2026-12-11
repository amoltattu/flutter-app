import 'package:flutter/material.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../market/data/market_candle_store.dart';
import '../../market/domain/market_feed.dart';
import '../../market/domain/stock_quote.dart';
import '../../market/presentation/widgets/stock_chart_sheet.dart';
import '../domain/order.dart';
import 'order_confirmation_screen.dart';
import 'portfolio_controller.dart';

/// Opens the Buy/Sell ticket bottom sheet pre-filled with [initialSymbol].
Future<void> showBuySellSheet(
  BuildContext context, {
  required String initialSymbol,
  required MarketFeed marketFeed,
  required PortfolioController portfolioController,
  MarketCandleStore? candleStore,
  OrderSide initialSide = OrderSide.buy,
  VoidCallback? onViewHoldings,
}) async {
  final rootNavigator = Navigator.of(context);
  final executedOrder = await showModalBottomSheet<Order>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => BuySellSheet(
      initialSymbol: initialSymbol,
      initialSide: initialSide,
      marketFeed: marketFeed,
      portfolioController: portfolioController,
      candleStore: candleStore,
    ),
  );

  if (executedOrder != null && context.mounted) {
    await rootNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(
          order: executedOrder,
          remainingBalancePaise: portfolioController.walletBalancePaise,
          onViewHoldings: onViewHoldings,
        ),
      ),
    );
  }
}

/// Feature 3: Simulated market Buy/Sell order ticket.
///
/// Displays live LTP and updates projected order value in real time as ticks
/// arrive, validates balance/holdings inline, and executes at submission LTP.
class BuySellSheet extends StatefulWidget {
  const BuySellSheet({
    super.key,
    required this.initialSymbol,
    required this.marketFeed,
    required this.portfolioController,
    this.candleStore,
    this.initialSide = OrderSide.buy,
  });

  final String initialSymbol;
  final OrderSide initialSide;
  final MarketFeed marketFeed;
  final PortfolioController portfolioController;
  final MarketCandleStore? candleStore;

  @override
  State<BuySellSheet> createState() => _BuySellSheetState();
}

class _BuySellSheetState extends State<BuySellSheet> {
  late String _selectedSymbol;
  late OrderSide _side;
  late final TextEditingController _qtyController;
  bool _hasInteracted = false;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _selectedSymbol = StocksCatalog.bySymbol.containsKey(widget.initialSymbol)
        ? widget.initialSymbol
        : StocksCatalog.symbols.first;
    _side = widget.initialSide;
    _qtyController = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _setQuickQty(int qty) {
    setState(() {
      _hasInteracted = true;
      _submitError = null;
      _qtyController.text = qty.toString();
      _qtyController.selection = TextSelection.collapsed(
        offset: _qtyController.text.length,
      );
    });
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;
    setState(() {
      _hasInteracted = true;
      _isSubmitting = true;
      _submitError = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    final result = widget.portfolioController.placeMarketOrder(
      symbol: _selectedSymbol,
      side: _side,
      rawQuantity: _qtyController.text,
      marketFeed: widget.marketFeed,
    );

    if (result.success && result.order != null) {
      Navigator.of(context).pop(result.order);
    } else {
      setState(() {
        _isSubmitting = false;
        _submitError = result.error ?? 'Unable to place order.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final stockInfo = StocksCatalog.find(_selectedSymbol);

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: ValueListenableBuilder<StockQuote>(
          valueListenable: widget.marketFeed.listenTo(_selectedSymbol),
          builder: (context, quote, _) {
            final ltpPaise = quote.ltpPaise;
            final validation = widget.portfolioController.validateOrder(
              symbol: _selectedSymbol,
              side: _side,
              rawQuantity: _qtyController.text,
              ltpPaise: ltpPaise,
            );

            final heldQty =
                widget.portfolioController.heldQuantity(_selectedSymbol);
            final balancePaise = widget.portfolioController.walletBalancePaise;
            final maxBuyQty = ltpPaise > 0 ? balancePaise ~/ ltpPaise : 0;

            final int? parsedRawQty = int.tryParse(_qtyController.text.trim());
            final int projectedValuePaise;
            if (parsedRawQty != null && parsedRawQty > 0) {
              final bigVal = BigInt.from(parsedRawQty) * BigInt.from(ltpPaise);
              projectedValuePaise = bigVal > BigInt.from(9007199254740991)
                  ? 0
                  : bigVal.toInt();
            } else {
              projectedValuePaise = 0;
            }

            final showInlineError = _submitError != null ||
                ((_hasInteracted || _qtyController.text.trim().isNotEmpty) &&
                    !validation.isValid);
            final errorMessage = _submitError ?? validation.error;

            final isBuy = _side == OrderSide.buy;
            final sideColor = isBuy ? AppColors.gain : AppColors.loss;
            final changeColor = AppColors.pnlColor(quote.changePaise);

            return Column(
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
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedSymbol,
                                  isDense: true,
                                  dropdownColor: AppColors.surfaceElevated,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                  items: [
                                    for (final sym in StocksCatalog.symbols)
                                      DropdownMenuItem(
                                        value: sym,
                                        child: Text(sym),
                                      ),
                                  ],
                                  onChanged: (next) {
                                    if (next == null) return;
                                    setState(() {
                                      _selectedSymbol = next;
                                      _submitError = null;
                                    });
                                  },
                                ),
                              ),
                              if (widget.candleStore != null) ...[
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(
                                    Icons.candlestick_chart_rounded,
                                    size: 19,
                                    color: AppColors.accent,
                                  ),
                                  tooltip: 'View candlestick chart',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    showStockChartSheet(
                                      context,
                                      symbol: _selectedSymbol,
                                      marketFeed: widget.marketFeed,
                                      candleStore: widget.candleStore!,
                                      onTrade: () {},
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            stockInfo?.companyName ?? _selectedSymbol,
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
                          Money.formatPaise(ltpPaise),
                          style: AppTextStyles.priceLarge,
                        ),
                        Text(
                          '${Money.formatPaise(quote.changePaise, showSign: true)} '
                          '(${Money.formatPercentChange(quote.changePaise, quote.prevClosePaise)})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: changeColor,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _SideButton(
                        label: 'BUY',
                        selected: isBuy,
                        color: AppColors.gain,
                        onTap: () => setState(() {
                          _side = OrderSide.buy;
                          _submitError = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SideButton(
                        label: 'SELL',
                        selected: !isBuy,
                        color: AppColors.loss,
                        onTap: () => setState(() {
                          _side = OrderSide.sell;
                          _submitError = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isBuy ? 'Available Balance' : 'Shares Held ($_selectedSymbol)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        isBuy
                            ? Money.formatPaise(balancePaise)
                            : '$heldQty share${heldQty == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _qtyController,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: false,
                    decimal: false,
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTextStyles.tabular,
                  ),
                  onChanged: (_) {
                    setState(() {
                      _hasInteracted = true;
                      _submitError = null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Quantity (Market Order)',
                    hintText: 'Enter whole shares',
                    filled: true,
                    fillColor: AppColors.scaffoldBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final preset in [1, 5, 10, 25])
                      ActionChip(
                        label: Text('+$preset'),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: AppColors.surfaceElevated,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: () {
                          final current =
                              int.tryParse(_qtyController.text.trim()) ?? 0;
                          final safeBase = current < 0 ? 0 : current;
                          _setQuickQty(safeBase + preset);
                        },
                      ),
                    ActionChip(
                      label: Text(isBuy ? 'Max ($maxBuyQty)' : 'Max ($heldQty)'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.surfaceElevated,
                      side: const BorderSide(color: AppColors.border),
                      onPressed: () {
                        final targetMax = isBuy ? maxBuyQty : heldQty;
                        _setQuickQty(targetMax > 0 ? targetMax : 1);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Est. Order Value (qty × LTP)',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        Money.formatPaise(projectedValuePaise),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showInlineError && errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lossTint(28),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.loss),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.loss,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: validation.isValid
                        ? sideColor
                        : AppColors.surfaceElevated,
                    foregroundColor: validation.isValid
                        ? Colors.white
                        : AppColors.textMuted,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: (validation.isValid && !_isSubmitting)
                      ? _submitOrder
                      : null,
                  child: _isSubmitting
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'EXECUTING ORDER...',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          '${isBuy ? 'BUY' : 'SELL'} $_selectedSymbol',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withAlpha(38) : AppColors.scaffoldBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: selected ? color : AppColors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}
