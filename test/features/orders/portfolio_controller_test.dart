import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/features/market/data/mock_market_feed.dart';
import 'package:pulse_trade/features/orders/domain/order.dart';
import 'package:pulse_trade/features/orders/presentation/portfolio_controller.dart';

void main() {
  group('PortfolioController & Order Execution', () {
    test('validates invalid, fractional, zero, negative, and excess quantities', () {
      final storage = InMemoryStorage();
      final portfolio = PortfolioController(storage);

      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              rawQuantity: '',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );

      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              rawQuantity: '1.5',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );

      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              rawQuantity: '0',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );

      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              rawQuantity: '-3',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );

      // Exceeds ₹10,00,000 balance (1000 * ₹2,945.50 = ₹29,45,500)
      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.buy,
              rawQuantity: '1000',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );

      // Selling unheld stock blocked
      expect(
        portfolio
            .validateOrder(
              symbol: 'RELIANCE',
              side: OrderSide.sell,
              rawQuantity: '1',
              ltpPaise: 294550,
            )
            .isValid,
        isFalse,
      );
    });

    test('executes Buy/Sell at current LTP, updates avg cost, and persists', () {
      final storage = InMemoryStorage();
      final feed = MockMarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      final portfolio = PortfolioController(storage);
      final initialBalance = portfolio.walletBalancePaise; // 100,000,000

      // Buy 10 ITC at ₹486.85 (48685 paise) = 486,850 paise
      feed.emitTickForSymbol('ITC', overridePricePaise: 48685);
      final buy1 = portfolio.placeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '10',
        marketFeed: feed,
      );
      expect(buy1.success, isTrue);
      expect(portfolio.walletBalancePaise, initialBalance - 486850);
      expect(portfolio.heldQuantity('ITC'), 10);
      expect(portfolio.holdingFor('ITC')!.avgCostPaise, 48685);

      // Price moves to ₹500.00 (50000 paise); Buy 10 more -> avg cost ₹493.43 (49342.5 -> 49343)
      feed.emitTickForSymbol('ITC', overridePricePaise: 50000);
      final buy2 = portfolio.placeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '10',
        marketFeed: feed,
      );
      expect(buy2.success, isTrue);
      expect(portfolio.heldQuantity('ITC'), 20);
      expect(portfolio.holdingFor('ITC')!.totalInvestedPaise, 986850);
      expect(portfolio.holdingFor('ITC')!.avgCostPaise, 49343);

      // Selling more than held (21 > 20) fails
      final badSell = portfolio.placeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '21',
        marketFeed: feed,
      );
      expect(badSell.success, isFalse);

      // Partial sell of 5 at ₹510.00 (51000 paise)
      feed.emitTickForSymbol('ITC', overridePricePaise: 51000);
      final sell1 = portfolio.placeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '5',
        marketFeed: feed,
      );
      expect(sell1.success, isTrue);
      expect(portfolio.heldQuantity('ITC'), 15);

      // Simulate app restart
      final restored = PortfolioController(storage);
      expect(restored.walletBalancePaise, portfolio.walletBalancePaise);
      expect(restored.heldQuantity('ITC'), 15);
      expect(restored.orders.length, 3);

      // Sell remaining 15 -> holding removed
      final sellAll = restored.placeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '15',
        marketFeed: feed,
      );
      expect(sellAll.success, isTrue);
      expect(restored.heldQuantity('ITC'), 0);
      expect(restored.holdingFor('ITC'), isNull);
    });

    test('validates and executes deposit and withdraw transfers with persistence', () {
      final storage = InMemoryStorage();
      final portfolio = PortfolioController(storage);
      final initial = portfolio.walletBalancePaise; // ₹10,00,000.00

      expect(portfolio.depositFunds('').success, isFalse);
      expect(portfolio.depositFunds('0').success, isFalse);
      expect(portfolio.depositFunds('-500').success, isFalse);
      expect(portfolio.depositFunds('100.123').success, isFalse);

      final dep = portfolio.depositFunds('2500.50');
      expect(dep.success, isTrue);
      expect(portfolio.walletBalancePaise, initial + 250050);

      // Cannot withdraw more than balance
      final overWithdraw = portfolio.withdrawFunds('2000000');
      expect(overWithdraw.success, isFalse);

      final wd = portfolio.withdrawFunds('500.25');
      expect(wd.success, isTrue);
      expect(portfolio.walletBalancePaise, initial + 250050 - 50025);
      expect(portfolio.transactions.length, 2);

      // Simulate restart
      final restored = PortfolioController(storage);
      expect(restored.walletBalancePaise, portfolio.walletBalancePaise);
      expect(restored.transactions.length, 2);
      expect(restored.transactions.first.type, WalletTransactionType.withdraw);
    });
  });
}
