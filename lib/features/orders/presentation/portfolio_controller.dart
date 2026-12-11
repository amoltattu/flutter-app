import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/app_storage.dart';
import '../../holdings/domain/holding.dart';
import '../../market/domain/market_feed.dart';
import '../domain/order.dart';

class OrderValidationResult {
  const OrderValidationResult.valid({
    required this.quantity,
    required this.totalValuePaise,
  })  : isValid = true,
        error = null;

  const OrderValidationResult.invalid(this.error)
      : isValid = false,
        quantity = 0,
        totalValuePaise = 0;

  final bool isValid;
  final int quantity;
  final int totalValuePaise;
  final String? error;
}

class OrderExecutionResult {
  const OrderExecutionResult.ok(this.order)
      : success = true,
        error = null;

  const OrderExecutionResult.fail(this.error)
      : success = false,
        order = null;

  final bool success;
  final Order? order;
  final String? error;
}

enum WalletTransactionType { deposit, withdraw }

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amountPaise,
    required this.balanceAfterPaise,
    required this.timestamp,
  });

  final String id;
  final WalletTransactionType type;
  final int amountPaise;
  final int balanceAfterPaise;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amountPaise': amountPaise,
        'balanceAfterPaise': balanceAfterPaise,
        'timestamp': timestamp.toIso8601String(),
      };

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String?;
    final type = rawType == WalletTransactionType.withdraw.name
        ? WalletTransactionType.withdraw
        : WalletTransactionType.deposit;
    final rawTs = json['timestamp'] as String?;
    return WalletTransaction(
      id: (json['id'] as String?) ?? '',
      type: type,
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      balanceAfterPaise: (json['balanceAfterPaise'] as num?)?.toInt() ?? 0,
      timestamp: (rawTs != null ? DateTime.tryParse(rawTs) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class FundsActionResult {
  const FundsActionResult.ok(this.transaction)
      : success = true,
        error = null;
  const FundsActionResult.fail(this.error)
      : success = false,
        transaction = null;

  final bool success;
  final WalletTransaction? transaction;
  final String? error;
}

/// Manages wallet balance, holdings positions, and executed order history
/// with exact integer-paise arithmetic and persistence across restarts.
class PortfolioController extends ChangeNotifier {
  PortfolioController(this._storage) {
    _load();
  }

  /// Starting simulated cash balance: ₹10,00,000.00 (100,000,000 paise).
  static const int defaultInitialBalancePaise = 100000000;
  static const int maxOrderQuantity = 1000000;
  static const int maxSingleTransferPaise = 10000000000; // ₹10,00,00,000.00

  static const String _balanceKey = 'wallet_balance_paise_v1';
  static const String _holdingsKey = 'holdings_v1';
  static const String _ordersKey = 'orders_v1';
  static const String _transactionsKey = 'wallet_transactions_v1';

  final AppStorage _storage;

  int _walletBalancePaise = defaultInitialBalancePaise;
  final Map<String, Holding> _holdingsBySymbol = {};
  final List<Order> _orders = [];
  final List<WalletTransaction> _transactions = [];
  int _orderSeq = 0;

  int get walletBalancePaise => _walletBalancePaise;

  List<Holding> get holdings => List.unmodifiable(_holdingsBySymbol.values);

  List<Order> get orders => List.unmodifiable(_orders);

  List<WalletTransaction> get transactions => List.unmodifiable(_transactions);

  Holding? holdingFor(String symbol) => _holdingsBySymbol[symbol];

  int heldQuantity(String symbol) => _holdingsBySymbol[symbol]?.quantity ?? 0;

  void _load() {
    if (_storage.containsKey(_balanceKey)) {
      _walletBalancePaise =
          _storage.getInt(_balanceKey) ?? defaultInitialBalancePaise;
    } else {
      _walletBalancePaise = defaultInitialBalancePaise;
      _storage.setInt(_balanceKey, _walletBalancePaise);
    }

    final rawHoldings = _storage.getString(_holdingsKey);
    if (rawHoldings != null && rawHoldings.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHoldings);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final holding = Holding.fromJson(item);
              if (StocksCatalog.bySymbol.containsKey(holding.symbol) &&
                  holding.quantity > 0 &&
                  holding.totalInvestedPaise >= 0) {
                _holdingsBySymbol[holding.symbol] = holding;
              }
            }
          }
        }
      } catch (_) {
        _holdingsBySymbol.clear();
      }
    }

    final rawOrders = _storage.getString(_ordersKey);
    if (rawOrders != null && rawOrders.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOrders);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final order = Order.fromJson(item);
              if (order.id.isNotEmpty &&
                  StocksCatalog.bySymbol.containsKey(order.symbol) &&
                  order.quantity > 0) {
                _orders.add(order);
              }
            }
          }
        }
      } catch (_) {
        _orders.clear();
      }
    }

    final rawTxns = _storage.getString(_transactionsKey);
    if (rawTxns != null && rawTxns.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTxns);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final txn = WalletTransaction.fromJson(item);
              if (txn.id.isNotEmpty && txn.amountPaise > 0) {
                _transactions.add(txn);
              }
            }
          }
        }
      } catch (_) {
        _transactions.clear();
      }
    }
  }

  Future<void> _persist() {
    return Future.wait([
      _storage.setInt(_balanceKey, _walletBalancePaise),
      _storage.setString(
        _holdingsKey,
        jsonEncode([for (final h in _holdingsBySymbol.values) h.toJson()]),
      ),
      _storage.setString(
        _ordersKey,
        jsonEncode([for (final o in _orders) o.toJson()]),
      ),
      _storage.setString(
        _transactionsKey,
        jsonEncode([for (final t in _transactions) t.toJson()]),
      ),
    ]);
  }

  /// Parses [rawQuantity] and validates balance (Buy) or held quantity (Sell)
  /// against [ltpPaise].
  OrderValidationResult validateOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    required int ltpPaise,
  }) {
    if (!StocksCatalog.bySymbol.containsKey(symbol)) {
      return const OrderValidationResult.invalid('Unknown stock symbol.');
    }
    if (ltpPaise <= 0) {
      return const OrderValidationResult.invalid('Invalid market price.');
    }

    final trimmed = rawQuantity.trim();
    if (trimmed.isEmpty) {
      return const OrderValidationResult.invalid('Enter a quantity.');
    }

    final parsedInt = int.tryParse(trimmed);
    if (parsedInt == null) {
      if (trimmed.contains('.')) {
        return const OrderValidationResult.invalid(
          'Fractional shares are not allowed; enter a whole number.',
        );
      }
      return const OrderValidationResult.invalid(
        'Enter a valid whole number.',
      );
    }

    if (parsedInt <= 0) {
      return const OrderValidationResult.invalid(
        'Quantity must be greater than 0.',
      );
    }

    if (parsedInt > maxOrderQuantity) {
      return const OrderValidationResult.invalid(
        'Maximum $maxOrderQuantity shares per order.',
      );
    }

    final bigTotal = BigInt.from(parsedInt) * BigInt.from(ltpPaise);
    // Keep safely within 53-bit integer range across all Dart runtimes
    if (bigTotal > BigInt.from(9007199254740991)) {
      return const OrderValidationResult.invalid('Order value is too large.');
    }
    final totalValuePaise = bigTotal.toInt();

    if (side == OrderSide.buy) {
      if (totalValuePaise > _walletBalancePaise) {
        return OrderValidationResult.invalid(
          'Insufficient balance. Need ${Money.formatPaise(totalValuePaise)}, '
          'available ${Money.formatPaise(_walletBalancePaise)}.',
        );
      }
    } else {
      final held = heldQuantity(symbol);
      if (held == 0) {
        return OrderValidationResult.invalid(
          'You do not hold any shares of $symbol.',
        );
      }
      if (parsedInt > held) {
        final unit = held == 1 ? 'share' : 'shares';
        return OrderValidationResult.invalid(
          'Insufficient shares. You hold $held $unit of $symbol.',
        );
      }
    }

    return OrderValidationResult.valid(
      quantity: parsedInt,
      totalValuePaise: totalValuePaise,
    );
  }

  /// Executes a market order at the current LTP from [marketFeed].
  OrderExecutionResult placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    required MarketFeed marketFeed,
  }) {
    if (!StocksCatalog.bySymbol.containsKey(symbol)) {
      return const OrderExecutionResult.fail('Unknown stock symbol.');
    }

    final executionPricePaise = marketFeed.currentQuote(symbol).ltpPaise;
    final validation = validateOrder(
      symbol: symbol,
      side: side,
      rawQuantity: rawQuantity,
      ltpPaise: executionPricePaise,
    );

    if (!validation.isValid) {
      return OrderExecutionResult.fail(validation.error ?? 'Invalid order.');
    }

    final qty = validation.quantity;
    final totalValuePaise = validation.totalValuePaise;

    if (side == OrderSide.buy) {
      _walletBalancePaise -= totalValuePaise;
      final existing = _holdingsBySymbol[symbol];
      if (existing == null) {
        _holdingsBySymbol[symbol] = Holding(
          symbol: symbol,
          quantity: qty,
          totalInvestedPaise: totalValuePaise,
        );
      } else {
        _holdingsBySymbol[symbol] = existing.copyWith(
          quantity: existing.quantity + qty,
          totalInvestedPaise: existing.totalInvestedPaise + totalValuePaise,
        );
      }
    } else {
      final existing = _holdingsBySymbol[symbol]!;
      _walletBalancePaise += totalValuePaise;

      if (qty == existing.quantity) {
        _holdingsBySymbol.remove(symbol);
      } else {
        final soldCostPaise = Money.proportionalCostPaise(
          totalInvestedPaise: existing.totalInvestedPaise,
          totalQty: existing.quantity,
          sellQty: qty,
        );
        _holdingsBySymbol[symbol] = existing.copyWith(
          quantity: existing.quantity - qty,
          totalInvestedPaise: existing.totalInvestedPaise - soldCostPaise,
        );
      }
    }

    _orderSeq++;
    final order = Order(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch}-$_orderSeq',
      symbol: symbol,
      side: side,
      quantity: qty,
      executionPricePaise: executionPricePaise,
      totalValuePaise: totalValuePaise,
      executedAt: DateTime.now(),
    );
    _orders.insert(0, order);

    _persist();
    notifyListeners();
    return OrderExecutionResult.ok(order);
  }

  /// Parses [rawRupees] and returns exact paise or an inline error message.
  ({int? paise, String? error}) parseTransferAmount(String rawRupees) {
    final cleaned = rawRupees.trim().replaceAll(',', '');
    if (cleaned.isEmpty) {
      return (paise: null, error: 'Enter an amount in rupees.');
    }
    if (cleaned.startsWith('-')) {
      return (paise: null, error: 'Amount must be greater than ₹0.');
    }
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) {
      return (
        paise: null,
        error: 'Enter a valid amount with up to 2 decimals (e.g. 5000 or 2500.50).',
      );
    }
    final paise = Money.parse(cleaned).paise;
    if (paise <= 0) {
      return (paise: null, error: 'Amount must be greater than ₹0.');
    }
    if (paise > maxSingleTransferPaise) {
      return (
        paise: null,
        error: 'Maximum ${Money.formatPaise(maxSingleTransferPaise)} per transfer.',
      );
    }
    return (paise: paise, error: null);
  }

  /// Deposits [rawRupees] into the cash wallet and records a transaction.
  FundsActionResult depositFunds(String rawRupees) {
    final parsed = parseTransferAmount(rawRupees);
    if (parsed.error != null || parsed.paise == null) {
      return FundsActionResult.fail(parsed.error ?? 'Invalid amount.');
    }
    final amountPaise = parsed.paise!;
    _walletBalancePaise += amountPaise;
    _orderSeq++;
    final txn = WalletTransaction(
      id: 'TXN-${DateTime.now().millisecondsSinceEpoch}-$_orderSeq',
      type: WalletTransactionType.deposit,
      amountPaise: amountPaise,
      balanceAfterPaise: _walletBalancePaise,
      timestamp: DateTime.now(),
    );
    _transactions.insert(0, txn);
    _persist();
    notifyListeners();
    return FundsActionResult.ok(txn);
  }

  /// Withdraws [rawRupees] from available cash balance if sufficient funds exist.
  FundsActionResult withdrawFunds(String rawRupees) {
    final parsed = parseTransferAmount(rawRupees);
    if (parsed.error != null || parsed.paise == null) {
      return FundsActionResult.fail(parsed.error ?? 'Invalid amount.');
    }
    final amountPaise = parsed.paise!;
    if (amountPaise > _walletBalancePaise) {
      return FundsActionResult.fail(
        'Insufficient cash balance. Available ${Money.formatPaise(_walletBalancePaise)}.',
      );
    }
    _walletBalancePaise -= amountPaise;
    _orderSeq++;
    final txn = WalletTransaction(
      id: 'TXN-${DateTime.now().millisecondsSinceEpoch}-$_orderSeq',
      type: WalletTransactionType.withdraw,
      amountPaise: amountPaise,
      balanceAfterPaise: _walletBalancePaise,
      timestamp: DateTime.now(),
    );
    _transactions.insert(0, txn);
    _persist();
    notifyListeners();
    return FundsActionResult.ok(txn);
  }

  /// Credits simulated paper-trading funds to the wallet balance.
  void addDemoFunds(int amountPaise) {
    if (amountPaise <= 0) return;
    _walletBalancePaise += amountPaise;
    _orderSeq++;
    _transactions.insert(
      0,
      WalletTransaction(
        id: 'TXN-${DateTime.now().millisecondsSinceEpoch}-$_orderSeq',
        type: WalletTransactionType.deposit,
        amountPaise: amountPaise,
        balanceAfterPaise: _walletBalancePaise,
        timestamp: DateTime.now(),
      ),
    );
    _persist();
    notifyListeners();
  }

  /// Resets wallet balance back to ₹10,00,000.00 and clears holdings & orders.
  void resetPortfolio() {
    _walletBalancePaise = defaultInitialBalancePaise;
    _holdingsBySymbol.clear();
    _orders.clear();
    _transactions.clear();
    _persist();
    notifyListeners();
  }
}
