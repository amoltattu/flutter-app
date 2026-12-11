import 'package:flutter/material.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../holdings/domain/holding_snapshot.dart';
import '../../market/domain/market_feed.dart';
import '../../orders/domain/order.dart';
import '../../orders/presentation/portfolio_controller.dart';
import '../../watchlist/presentation/watchlist_controller.dart';
import 'profile_controller.dart';
import 'widgets/funds_sheet.dart';
import 'widgets/sign_up_sheet.dart';

/// Account & Trading Profile screen featuring trader identity, sign-up/out,
/// live funds/margin summary, deposit/withdraw funds, and feed preferences.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.profileController,
    required this.portfolioController,
    required this.watchlistController,
    required this.marketFeed,
    required this.onNavigateTab,
  });

  final ProfileController profileController;
  final PortfolioController portfolioController;
  final WatchlistController watchlistController;
  final MarketFeed marketFeed;
  final ValueChanged<int> onNavigateTab;

  static const List<int> _presetRates = [1, 2, 5, 10, 20];

  Future<void> _showEditProfileDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _EditProfileDialog(profileController: profileController),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset Demo Account?'),
        content: const Text(
          'This restores available cash to ₹10,00,000.00 and clears all holdings and order history.',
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

    if (confirmed == true) {
      portfolioController.resetPortfolio();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demo portfolio reset to ₹10,00,000.00')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        // Trader identity card
        AnimatedBuilder(
          animation: profileController,
          builder: (context, _) {
            final profile = profileController.profile;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.accentTint(48),
                        child: Text(
                          profile.initials,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    profile.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: profile.isRegistered
                                        ? AppColors.accentTint(36)
                                        : AppColors.gainTint(28),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    profile.isRegistered ? 'ACCOUNT' : 'DEMO',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: profile.isRegistered
                                          ? AppColors.accent
                                          : AppColors.gain,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ID: ${profile.clientId}  •  ${profile.email}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (profile.phone.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Mobile: ${profile.phone}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit profile',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => _showEditProfileDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!profile.isRegistered)
                    FilledButton.icon(
                      onPressed: () => showSignUpSheet(
                        context,
                        profileController: profileController,
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Sign Up / Create Account'),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.border),
                            ),
                            onPressed: () => showSignUpSheet(
                              context,
                              profileController: profileController,
                            ),
                            icon: const Icon(Icons.switch_account_outlined, size: 18),
                            label: const Text('New Account'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.loss,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          onPressed: () {
                            profileController.signOut();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Signed out to Demo Guest'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Sign Out'),
                        ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // Funds & Live Account Valuation Card
        AnimatedBuilder(
          animation: portfolioController,
          builder: (context, _) {
            final holdings = portfolioController.holdings;
            final listenables = <Listenable>[
              for (final h in holdings) marketFeed.listenTo(h.symbol),
            ];

            return AnimatedBuilder(
              animation: Listenable.merge(listenables),
              builder: (context, _) {
                final summary = PortfolioSummary.fromHoldings(
                  holdings,
                  marketFeed,
                );
                final cashPaise = portfolioController.walletBalancePaise;
                final netWorthPaise = cashPaise + summary.totalCurrentValuePaise;
                final pnlColor = AppColors.pnlColor(summary.totalPnlPaise);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'FUNDS & ACCOUNT SUMMARY',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCell(
                              label: 'Net Account Value',
                              value: Money.formatPaise(netWorthPaise),
                              large: true,
                            ),
                          ),
                          Expanded(
                            child: _StatCell(
                              label: 'Available Cash',
                              value: Money.formatPaise(cashPaise),
                              alignEnd: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCell(
                              label: 'Invested',
                              value: Money.formatPaise(
                                summary.totalInvestedPaise,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _StatCell(
                              label: 'Unrealized P&L',
                              value:
                                  '${Money.formatPaise(summary.totalPnlPaise, showSign: true)} '
                                  '(${Money.formatPercent(summary.totalPnlPercent)})',
                              valueColor: pnlColor,
                              alignEnd: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.gain,
                              ),
                              onPressed: () => showFundsSheet(
                                context,
                                portfolioController: portfolioController,
                                initialType: WalletTransactionType.deposit,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Amount'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(color: AppColors.border),
                              ),
                              onPressed: () => showFundsSheet(
                                context,
                                portfolioController: portfolioController,
                                initialType: WalletTransactionType.withdraw,
                              ),
                              icon: const Icon(
                                Icons.account_balance_outlined,
                                size: 17,
                              ),
                              label: const Text('Withdraw'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Reset demo portfolio',
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 20,
                              color: AppColors.loss,
                            ),
                            onPressed: () => _confirmReset(context),
                          ),
                        ],
                      ),
                      if (portfolioController.transactions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 10),
                        const Text(
                          'RECENT TRANSFERS',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 6),
                        for (final txn
                            in portfolioController.transactions.take(4))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Icon(
                                  txn.type == WalletTransactionType.deposit
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  size: 14,
                                  color: txn.type == WalletTransactionType.deposit
                                      ? AppColors.gain
                                      : AppColors.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  txn.type == WalletTransactionType.deposit
                                      ? 'Added'
                                      : 'Withdrawn',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${txn.type == WalletTransactionType.deposit ? '+' : '-'}${Money.formatPaise(txn.amountPaise)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: txn.type == WalletTransactionType.deposit
                                        ? AppColors.gain
                                        : AppColors.textPrimary,
                                    fontFeatures: AppTextStyles.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),

        // Trading Activity Stats
        AnimatedBuilder(
          animation: Listenable.merge([
            portfolioController,
            watchlistController,
          ]),
          builder: (context, _) {
            final orders = portfolioController.orders;
            final buyCount =
                orders.where((o) => o.side == OrderSide.buy).length;
            final sellCount =
                orders.where((o) => o.side == OrderSide.sell).length;
            final holdingsCount = portfolioController.holdings.length;
            final watchlistsCount = watchlistController.watchlists.length;

            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TRADING ACTIVITY',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ActivityBox(
                          label: 'Orders',
                          value: '${orders.length}',
                          sub: '$buyCount Buy • $sellCount Sell',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActivityBox(
                          label: 'Holdings',
                          value: '$holdingsCount / ${StocksCatalog.all.length}',
                          sub: 'NSE Equities',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActivityBox(
                          label: 'Watchlists',
                          value: '$watchlistsCount',
                          sub: 'Persisted',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // Market Data & Feed Preferences
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MARKET FEED SETTINGS',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: marketFeed.isRunning,
                  builder: (context, running, _) {
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Realtime Mock Feed',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        running
                            ? 'Streaming live prices across all 10 stocks'
                            : 'Feed paused (prices frozen)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      value: running,
                      onChanged: (_) => marketFeed.toggleRunning(),
                    );
                  },
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<int>(
                  valueListenable: marketFeed.tickRatePerStock,
                  builder: (context, rate, _) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tick Speed (per stock)',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _presetRates.contains(rate)
                                ? rate
                                : _presetRates.first,
                            isDense: true,
                            dropdownColor: AppColors.surfaceElevated,
                            items: [
                              for (final r in _presetRates)
                                DropdownMenuItem(
                                  value: r,
                                  child: Text(
                                    r >= 5 ? '${r}x/s (Stress)' : '${r}x/s',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                            ],
                            onChanged: (next) {
                              if (next != null) {
                                marketFeed.setTickRatePerStock(next);
                              }
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Quick Navigation Links
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.pie_chart_outline_rounded,
                  color: AppColors.accent,
                ),
                title: const Text('Portfolio & Live P&L'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onNavigateTab(2),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.accent,
                ),
                title: const Text('Order Book & History'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onNavigateTab(3),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: const Icon(
                  Icons.candlestick_chart_outlined,
                  color: AppColors.accent,
                ),
                title: const Text('Live Markets & Candlestick Chart'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onNavigateTab(1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
    this.large = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: large ? 18 : 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: AppTextStyles.tabular,
          ),
        ),
      ],
    );
  }
}

class _ActivityBox extends StatelessWidget {
  const _ActivityBox({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.profileController});

  final ProfileController profileController;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final current = widget.profileController.profile;
    _nameController = TextEditingController(text: current.name);
    _emailController = TextEditingController(text: current.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    final res = widget.profileController.updateProfile(
      rawName: _nameController.text,
      rawEmail: _emailController.text,
    );
    if (res.success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _errorText = res.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Edit Trader Profile'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Email Address',
              errorText: _errorText,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
