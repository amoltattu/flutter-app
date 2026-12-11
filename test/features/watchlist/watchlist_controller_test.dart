import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/features/watchlist/presentation/watchlist_controller.dart';

void main() {
  group('WatchlistController', () {
    test('seeds default watchlist on first launch and persists changes', () {
      final storage = InMemoryStorage();
      final controller = WatchlistController(storage);

      expect(controller.watchlists.length, 1);
      expect(controller.activeWatchlist?.name, 'Nifty Core');
      expect(
        controller.activeWatchlist?.symbols,
        equals(const [
          'RELIANCE',
          'TCS',
          'INFY',
          'HDFCBANK',
          'ICICIBANK',
          'SBIN',
          'ITC',
          'LT',
          'BHARTIARTL',
          'AXISBANK',
        ]),
      );

      // Create second watchlist and add stocks
      final createRes = controller.createWatchlist('Banking');
      expect(createRes.success, isTrue);
      final bankingId = controller.activeWatchlist!.id;

      expect(controller.addStock(bankingId, 'HDFCBANK'), isTrue);
      expect(controller.addStock(bankingId, 'ICICIBANK'), isTrue);
      expect(controller.addStock(bankingId, 'SBIN'), isTrue);
      // Duplicate prevented
      expect(controller.addStock(bankingId, 'SBIN'), isFalse);

      // Reorder: move SBIN (index 2) to index 0
      controller.reorderStock(bankingId, 2, 0);
      expect(
        controller.activeWatchlist?.symbols,
        equals(['SBIN', 'HDFCBANK', 'ICICIBANK']),
      );

      // Remove HDFCBANK
      expect(controller.removeStock(bankingId, 'HDFCBANK'), isTrue);

      // Simulate app restart with same storage
      final restored = WatchlistController(storage);
      expect(restored.watchlists.length, 2);
      expect(restored.activeWatchlist?.id, bankingId);
      expect(restored.activeWatchlist?.symbols, equals(['SBIN', 'ICICIBANK']));
    });

    test('validates duplicate and empty watchlist names and supports rename/delete', () {
      final storage = InMemoryStorage();
      final controller = WatchlistController(storage);
      final firstId = controller.watchlists.first.id;

      expect(controller.createWatchlist('   ').success, isFalse);
      expect(controller.createWatchlist('nifty core').success, isFalse);

      expect(controller.renameWatchlist(firstId, 'Large Cap').success, isTrue);
      expect(controller.watchlists.first.name, 'Large Cap');

      controller.deleteWatchlist(firstId);
      expect(controller.watchlists, isEmpty);
      expect(controller.activeWatchlist, isNull);

      // Restarting when all watchlists were deleted stays empty (does not re-seed)
      final restored = WatchlistController(storage);
      expect(restored.watchlists, isEmpty);
    });
  });
}
