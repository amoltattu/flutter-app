import 'package:flutter/material.dart';

import 'core/constants/stocks_catalog.dart';
import 'core/money/money.dart';
import 'core/storage/app_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/holdings/presentation/holdings_screen.dart';
import 'features/market/data/market_candle_store.dart';
import 'features/market/domain/market_feed.dart';
import 'features/market/presentation/live_prices_screen.dart';
import 'features/orders/domain/order.dart';
import 'features/orders/presentation/buy_sell_sheet.dart';
import 'features/orders/presentation/orders_screen.dart';
import 'features/orders/presentation/portfolio_controller.dart';
import 'features/profile/presentation/profile_controller.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/profile/presentation/sign_up_screen.dart';
import 'features/profile/presentation/widgets/sign_up_sheet.dart';
import 'features/watchlist/presentation/watchlist_screen.dart';
import 'features/watchlist/presentation/watchlist_controller.dart';

class PulseTradeApp extends StatelessWidget {
  const PulseTradeApp({
    super.key,
    required this.marketFeed,
    required this.watchlistController,
    required this.portfolioController,
    this.candleStore,
    this.profileController,
  });

  final MarketFeed marketFeed;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;
  final MarketCandleStore? candleStore;
  final ProfileController? profileController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseTrade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: _TradingShell(
        marketFeed: marketFeed,
        watchlistController: watchlistController,
        portfolioController: portfolioController,
        candleStore: candleStore,
        profileController: profileController,
      ),
    );
  }
}

class _TradingShell extends StatefulWidget {
  const _TradingShell({
    required this.marketFeed,
    required this.watchlistController,
    required this.portfolioController,
    this.candleStore,
    this.profileController,
  });

  final MarketFeed marketFeed;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;
  final MarketCandleStore? candleStore;
  final ProfileController? profileController;

  @override
  State<_TradingShell> createState() => _TradingShellState();
}

class _TradingShellState extends State<_TradingShell> {
  int _tabIndex = 0;
  late MarketCandleStore _candleStore;
  late bool _ownsCandleStore;
  late ProfileController _profileController;
  late bool _ownsProfileController;

  @override
  void initState() {
    super.initState();
    if (widget.candleStore != null) {
      _candleStore = widget.candleStore!;
      _ownsCandleStore = false;
    } else {
      _candleStore = MarketCandleStore(widget.marketFeed);
      _ownsCandleStore = true;
    }

    if (widget.profileController != null) {
      _profileController = widget.profileController!;
      _ownsProfileController = false;
    } else {
      _profileController = ProfileController(InMemoryStorage());
      _ownsProfileController = true;
    }
    _profileController.addListener(_onProfileStateChanged);
  }

  void _onProfileStateChanged() {
    if (_profileController.shouldShowSignUp && _tabIndex != 0 && mounted) {
      setState(() => _tabIndex = 0);
    }
  }

  @override
  void dispose() {
    _profileController.removeListener(_onProfileStateChanged);
    if (_ownsCandleStore) {
      _candleStore.dispose();
    }
    if (_ownsProfileController) {
      _profileController.dispose();
    }
    super.dispose();
  }

  static const List<String> _titles = [
    'Watchlists',
    'Live Markets',
    'Holdings',
    'Orders & Wallet',
    'Profile',
  ];

  void _openTradeTicket(
    String symbol, {
    OrderSide initialSide = OrderSide.buy,
  }) {
    showBuySellSheet(
      context,
      initialSymbol: symbol,
      initialSide: initialSide,
      marketFeed: widget.marketFeed,
      portfolioController: widget.portfolioController,
      candleStore: _candleStore,
      onViewHoldings: () {
        if (mounted) {
          setState(() => _tabIndex = 2);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    switch (_tabIndex) {
      case 0:
        body = WatchlistScreen(
          watchlistController: widget.watchlistController,
          marketFeed: widget.marketFeed,
          onSelectStock: _openTradeTicket,
        );
      case 1:
        body = LivePricesScreen(
          marketFeed: widget.marketFeed,
          candleStore: _candleStore,
          onSelectStock: _openTradeTicket,
        );
      case 2:
        body = HoldingsScreen(
          portfolioController: widget.portfolioController,
          marketFeed: widget.marketFeed,
          onSelectHolding: (symbol) => _openTradeTicket(
            symbol,
            initialSide: OrderSide.sell,
          ),
          onExploreMarkets: () => setState(() => _tabIndex = 1),
        );
      case 3:
        body = OrdersScreen(
          portfolioController: widget.portfolioController,
          onPlaceOrder: _openTradeTicket,
        );
      default:
        body = ProfileScreen(
          profileController: _profileController,
          portfolioController: widget.portfolioController,
          watchlistController: widget.watchlistController,
          marketFeed: widget.marketFeed,
          onNavigateTab: (index) => setState(() => _tabIndex = index),
        );
    }

    return AnimatedBuilder(
      animation: _profileController,
      builder: (context, _) {
        if (_profileController.shouldShowSignUp) {
          return SignUpScreen(profileController: _profileController);
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_tabIndex]),
        actions: [
          AnimatedBuilder(
            animation: _profileController,
            builder: (context, _) {
              final profile = _profileController.profile;
              if (profile.isRegistered) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _tabIndex = 4),
                    borderRadius: BorderRadius.circular(16),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.accentTint(48),
                      child: Text(
                        profile.initials,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () => showSignUpSheet(
                    context,
                    profileController: _profileController,
                  ),
                  child: const Text('Sign Up'),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: widget.portfolioController,
            builder: (context, _) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: () => setState(() => _tabIndex = 3),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          Money.formatPaise(
                            widget.portfolioController.walletBalancePaise,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: body,
      floatingActionButton: _tabIndex == 1
          ? FloatingActionButton.small(
              tooltip: 'Quick Trade',
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              onPressed: () => _openTradeTicket(StocksCatalog.symbols.first),
              child: const Icon(Icons.swap_horiz_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Watchlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.candlestick_chart_outlined),
            selectedIcon: Icon(Icons.candlestick_chart_rounded),
            label: 'Markets',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Holdings',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
            ],
          ),
        );
      },
    );
  }
}
