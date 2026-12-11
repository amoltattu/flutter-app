import 'package:flutter/material.dart';

import 'app.dart';
import 'core/storage/app_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_loading_screen.dart';
import 'features/market/data/market_candle_store.dart';
import 'features/market/data/mock_market_feed.dart';
import 'features/orders/presentation/portfolio_controller.dart';
import 'features/profile/presentation/profile_controller.dart';
import 'features/watchlist/presentation/watchlist_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _PulseTradeBootstrap());
}

class _PulseTradeBootstrap extends StatefulWidget {
  const _PulseTradeBootstrap();

  @override
  State<_PulseTradeBootstrap> createState() => _PulseTradeBootstrapState();
}

class _PulseTradeBootstrapState extends State<_PulseTradeBootstrap> {
  late final Future<_AppDependencies> _initFuture;
  _AppDependencies? _deps;

  @override
  void initState() {
    super.initState();
    _initFuture = _initialize();
  }

  Future<_AppDependencies> _initialize() async {
    final storage = await SharedPreferencesStorage.create();
    final marketFeed = MockMarketFeed();
    final candleStore = MarketCandleStore(marketFeed);
    final watchlistController = WatchlistController(storage);
    final portfolioController = PortfolioController(storage);
    final profileController = ProfileController(storage);
    final deps = _AppDependencies(
      marketFeed: marketFeed,
      candleStore: candleStore,
      watchlistController: watchlistController,
      portfolioController: portfolioController,
      profileController: profileController,
    );
    _deps = deps;
    return deps;
  }

  @override
  void dispose() {
    _deps?.candleStore.dispose();
    _deps?.marketFeed.dispose();
    _deps?.watchlistController.dispose();
    _deps?.portfolioController.dispose();
    _deps?.profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppDependencies>(
      future: _initFuture,
      builder: (context, snapshot) {
        final deps = snapshot.data;
        if (deps == null) {
          return MaterialApp(
            title: 'PulseTrade',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(),
            home: const AppLoadingScreen(),
          );
        }

        return PulseTradeApp(
          marketFeed: deps.marketFeed,
          candleStore: deps.candleStore,
          watchlistController: deps.watchlistController,
          portfolioController: deps.portfolioController,
          profileController: deps.profileController,
        );
      },
    );
  }
}

class _AppDependencies {
  const _AppDependencies({
    required this.marketFeed,
    required this.candleStore,
    required this.watchlistController,
    required this.portfolioController,
    required this.profileController,
  });

  final MockMarketFeed marketFeed;
  final MarketCandleStore candleStore;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;
  final ProfileController profileController;
}
