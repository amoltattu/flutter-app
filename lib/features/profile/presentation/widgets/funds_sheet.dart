import 'package:flutter/material.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../orders/presentation/portfolio_controller.dart';

Future<void> showFundsSheet(
  BuildContext context, {
  required PortfolioController portfolioController,
  WalletTransactionType initialType = WalletTransactionType.deposit,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _FundsSheet(
      portfolioController: portfolioController,
      initialType: initialType,
    ),
  );
}

class _FundsSheet extends StatefulWidget {
  const _FundsSheet({
    required this.portfolioController,
    required this.initialType,
  });

  final PortfolioController portfolioController;
  final WalletTransactionType initialType;

  @override
  State<_FundsSheet> createState() => _FundsSheetState();
}

class _FundsSheetState extends State<_FundsSheet> {
  late WalletTransactionType _type;
  late final TextEditingController _amountController;
  bool _hasInteracted = false;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setAmountText(String value) {
    setState(() {
      _hasInteracted = true;
      _submitError = null;
      _amountController.text = value;
      _amountController.selection = TextSelection.collapsed(
        offset: _amountController.text.length,
      );
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _hasInteracted = true;
      _isSubmitting = true;
      _submitError = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    final res = _type == WalletTransactionType.deposit
        ? widget.portfolioController.depositFunds(_amountController.text)
        : widget.portfolioController.withdrawFunds(_amountController.text);

    if (res.success && res.transaction != null) {
      final txn = res.transaction!;
      final verb = _type == WalletTransactionType.deposit ? 'Added' : 'Withdrew';
      final msg = '$verb ${Money.formatPaise(txn.amountPaise)} successfully';
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } else {
      setState(() {
        _isSubmitting = false;
        _submitError = res.error ?? 'Unable to process transfer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isDeposit = _type == WalletTransactionType.deposit;
    final accent = isDeposit ? AppColors.gain : AppColors.accent;
    final availablePaise = widget.portfolioController.walletBalancePaise;

    final parsed =
        widget.portfolioController.parseTransferAmount(_amountController.text);
    String? inlineError = _submitError;
    if (inlineError == null && _hasInteracted) {
      if (parsed.error != null) {
        inlineError = parsed.error;
      } else if (!isDeposit &&
          parsed.paise != null &&
          parsed.paise! > availablePaise) {
        inlineError =
            'Insufficient cash balance. Available ${Money.formatPaise(availablePaise)}.';
      }
    }

    final isValid = parsed.paise != null &&
        parsed.error == null &&
        (isDeposit || parsed.paise! <= availablePaise);

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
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
            const SizedBox(height: 14),
            const Text(
              'Manage Funds',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TypeTab(
                    label: 'ADD AMOUNT',
                    selected: isDeposit,
                    color: AppColors.gain,
                    onTap: () => setState(() {
                      _type = WalletTransactionType.deposit;
                      _submitError = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TypeTab(
                    label: 'WITHDRAW',
                    selected: !isDeposit,
                    color: AppColors.accent,
                    onTap: () => setState(() {
                      _type = WalletTransactionType.withdraw;
                      _submitError = null;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Available Cash Balance',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    Money.formatPaise(availablePaise),
                    style: const TextStyle(
                      fontSize: 14,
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
              controller: _amountController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTextStyles.tabular,
              ),
              onChanged: (_) => setState(() {
                _hasInteracted = true;
                _submitError = null;
              }),
              decoration: InputDecoration(
                prefixText: '₹ ',
                labelText: isDeposit ? 'Deposit Amount' : 'Withdraw Amount',
                hintText: 'e.g. 25000',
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
                for (final preset in const [5000, 25000, 100000])
                  ActionChip(
                    label: Text(
                      '₹${preset == 100000 ? '1,00,000' : preset == 25000 ? '25,000' : '5,000'}',
                    ),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.surfaceElevated,
                    side: const BorderSide(color: AppColors.border),
                    onPressed: () => _setAmountText('$preset'),
                  ),
                if (!isDeposit && availablePaise > 0)
                  ActionChip(
                    label: const Text('Max'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.surfaceElevated,
                    side: const BorderSide(color: AppColors.border),
                    onPressed: () {
                      final whole = availablePaise ~/ 100;
                      final rem = availablePaise % 100;
                      final maxStr = rem == 0
                          ? '$whole'
                          : '$whole.${rem.toString().padLeft(2, '0')}';
                      _setAmountText(maxStr);
                    },
                  ),
              ],
            ),
            if (inlineError != null) ...[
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
                        inlineError,
                        style: const TextStyle(
                          fontSize: 12,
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
                backgroundColor:
                    isValid ? accent : AppColors.surfaceElevated,
                foregroundColor: isValid ? Colors.white : AppColors.textMuted,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: (isValid && !_isSubmitting) ? _submit : null,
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
                        Text('PROCESSING...'),
                      ],
                    )
                  : Text(
                      isDeposit ? 'ADD TO WALLET' : 'WITHDRAW FUNDS',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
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
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? color : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
