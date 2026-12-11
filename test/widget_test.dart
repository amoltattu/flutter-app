import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/app.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/core/widgets/app_loading_screen.dart';
import 'package:pulse_trade/features/market/data/mock_market_feed.dart';
import 'package:pulse_trade/features/market/presentation/widgets/candlestick_chart.dart';
import 'package:pulse_trade/features/orders/presentation/portfolio_controller.dart';
import 'package:pulse_trade/features/watchlist/presentation/watchlist_controller.dart';

void main() {
  testWidgets(
    'End-to-end trading flow: watchlist tap -> live buy/sell ticket -> confirmation -> holdings',
    (WidgetTester tester) async {
      final storage = InMemoryStorage();
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      final watchlists = WatchlistController(storage);
      final portfolio = PortfolioController(storage);

      await tester.pumpWidget(
        PulseTradeApp(
          marketFeed: feed,
          watchlistController: watchlists,
          portfolioController: portfolio,
        ),
      );
      await tester.pumpAndSettle();

      // Initial screen is the Sign Up onboarding page
      expect(find.text('Create Your Trading Account'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue as Demo Guest'));
      await tester.tap(find.text('Continue as Demo Guest'));
      await tester.pumpAndSettle();

      // Watchlist screen renders default RELIANCE row
      expect(find.text('RELIANCE'), findsOneWidget);

      // Tap RELIANCE row to open Buy/Sell ticket pre-filled
      await tester.tap(find.text('RELIANCE'));
      await tester.pumpAndSettle();

      expect(find.text('BUY RELIANCE'), findsOneWidget);

      // Enter fractional quantity -> inline error blocks submit
      await tester.enterText(find.byType(TextField), '1.5');
      await tester.pump();
      expect(
        find.text('Fractional shares are not allowed; enter a whole number.'),
        findsOneWidget,
      );

      // Enter valid quantity 2 and verify live price tick updates order value
      await tester.enterText(find.byType(TextField), '2');
      await tester.pump();

      feed.emitTickForSymbol('RELIANCE', overridePricePaise: 300000); // ₹3,000.00
      await tester.pump();

      expect(find.text('₹6,000.00'), findsOneWidget);

      // Submit BUY order -> navigates to OrderConfirmationScreen
      await tester.tap(find.text('BUY RELIANCE'));
      await tester.pumpAndSettle();

      expect(find.text('Order Confirmation'), findsOneWidget);
      expect(find.text('BUY Order Executed'), findsOneWidget);

      // Navigate to Holdings via confirmation CTA
      await tester.tap(find.text('View Holdings'));
      await tester.pumpAndSettle();

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('Qty 2'), findsOneWidget);

      // Switch to Markets tab and verify CandlestickChart is displayed
      await tester.tap(find.text('Markets'));
      await tester.pumpAndSettle();
      expect(find.byType(CandlestickChart), findsOneWidget);

      // Switch back to Watchlist tab and test creating a new watchlist via dialog
      await tester.tap(find.text('Watchlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Banking');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Banking (0)'), findsOneWidget);

      // Switch to Profile tab and test Add Amount, Withdraw, and Sign Up
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Demo Trader'), findsOneWidget);

      await tester.ensureVisible(find.text('Add Amount'));
      await tester.tap(find.text('Add Amount'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('₹5,000'));
      await tester.pump();
      await tester.ensureVisible(find.text('ADD TO WALLET'));
      await tester.tap(find.text('ADD TO WALLET'));
      await tester.pumpAndSettle();
      expect(find.text('Added ₹5,000.00 successfully'), findsOneWidget);

      await tester.ensureVisible(find.text('Withdraw'));
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '2500');
      await tester.pump();
      await tester.ensureVisible(find.text('WITHDRAW FUNDS'));
      await tester.tap(find.text('WITHDRAW FUNDS'));
      await tester.pumpAndSettle();
      expect(find.text('Withdrew ₹2,500.00 successfully'), findsOneWidget);

      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sign Up / Create Account'));
      await tester.tap(find.text('Sign Up / Create Account'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Amol Tattu');
      await tester.enterText(fields.at(1), 'amol@example.com');
      await tester.enterText(fields.at(2), '9876543210');
      await tester.enterText(fields.at(3), 'secret123');
      await tester.ensureVisible(find.text('SIGN UP'));
      await tester.tap(find.text('SIGN UP'));
      await tester.pumpAndSettle();
      expect(find.text('Amol Tattu'), findsOneWidget);
    },
  );

  testWidgets('AppLoadingScreen renders branded startup loader', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AppLoadingScreen()),
    );
    expect(find.text('PulseTrade'), findsOneWidget);
    expect(find.text('Connecting to market feed...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
