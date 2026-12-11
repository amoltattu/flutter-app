import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/constants/stocks_catalog.dart';
import '../../../core/storage/app_storage.dart';
import '../domain/watchlist.dart';

class WatchlistActionResult {
  const WatchlistActionResult.ok()
      : success = true,
        error = null;
  const WatchlistActionResult.fail(this.error) : success = false;

  final bool success;
  final String? error;
}

/// Manages multiple persisted watchlists, stock membership, and drag reordering.
class WatchlistController extends ChangeNotifier {
  WatchlistController(this._storage) {
    _load();
  }

  static const String _watchlistsKey = 'watchlists_v1';
  static const String _activeWatchlistIdKey = 'active_watchlist_id_v1';
  static const int maxNameLength = 30;

  final AppStorage _storage;
  final List<Watchlist> _watchlists = [];
  String? _activeWatchlistId;
  int _idCounter = 0;

  List<Watchlist> get watchlists => List.unmodifiable(_watchlists);

  String? get activeWatchlistId => _activeWatchlistId;

  Watchlist? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    for (final wl in _watchlists) {
      if (wl.id == _activeWatchlistId) return wl;
    }
    return _watchlists.first;
  }

  void _load() {
    if (!_storage.containsKey(_watchlistsKey)) {
      _watchlists.add(
        Watchlist(
          id: 'wl_default',
          name: 'Nifty Core',
          symbols: List<String>.from(StocksCatalog.symbols),
        ),
      );
      _activeWatchlistId = 'wl_default';
      _persist();
      return;
    }

    final raw = _storage.getString(_watchlistsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final wl = Watchlist.fromJson(item);
              if (wl.id.isNotEmpty) {
                final validUniqueSymbols = <String>[];
                for (final sym in wl.symbols) {
                  if (StocksCatalog.bySymbol.containsKey(sym) &&
                      !validUniqueSymbols.contains(sym)) {
                    validUniqueSymbols.add(sym);
                  }
                }
                _watchlists.add(wl.copyWith(symbols: validUniqueSymbols));
              }
            }
          }
        }
      } catch (_) {
        // Recover gracefully if persisted JSON was corrupted
        _watchlists.clear();
      }
    }

    final savedActiveId = _storage.getString(_activeWatchlistIdKey);
    if (savedActiveId != null &&
        _watchlists.any((wl) => wl.id == savedActiveId)) {
      _activeWatchlistId = savedActiveId;
    } else if (_watchlists.isNotEmpty) {
      _activeWatchlistId = _watchlists.first.id;
    } else {
      _activeWatchlistId = null;
    }
  }

  Future<void> _persist() {
    final encoded = jsonEncode([for (final wl in _watchlists) wl.toJson()]);
    return Future.wait([
      _storage.setString(_watchlistsKey, encoded),
      _storage.setString(_activeWatchlistIdKey, _activeWatchlistId ?? ''),
    ]);
  }

  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    if (!_watchlists.any((wl) => wl.id == id)) return;
    _activeWatchlistId = id;
    _persist();
    notifyListeners();
  }

  WatchlistActionResult createWatchlist(String rawName) {
    final name = rawName.trim();
    final validationError = _validateName(name);
    if (validationError != null) {
      return WatchlistActionResult.fail(validationError);
    }

    _idCounter++;
    final id = 'wl_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
    final created = Watchlist(id: id, name: name, symbols: const []);
    _watchlists.add(created);
    _activeWatchlistId = created.id;
    _persist();
    notifyListeners();
    return const WatchlistActionResult.ok();
  }

  WatchlistActionResult renameWatchlist(String id, String rawName) {
    final idx = _watchlists.indexWhere((wl) => wl.id == id);
    if (idx == -1) {
      return const WatchlistActionResult.fail('Watchlist not found.');
    }

    final name = rawName.trim();
    final validationError = _validateName(name, excludeId: id);
    if (validationError != null) {
      return WatchlistActionResult.fail(validationError);
    }

    _watchlists[idx] = _watchlists[idx].copyWith(name: name);
    _persist();
    notifyListeners();
    return const WatchlistActionResult.ok();
  }

  void deleteWatchlist(String id) {
    final idx = _watchlists.indexWhere((wl) => wl.id == id);
    if (idx == -1) return;

    _watchlists.removeAt(idx);
    if (_activeWatchlistId == id) {
      if (_watchlists.isEmpty) {
        _activeWatchlistId = null;
      } else {
        final nextIdx = idx.clamp(0, _watchlists.length - 1);
        _activeWatchlistId = _watchlists[nextIdx].id;
      }
    }
    _persist();
    notifyListeners();
  }

  bool addStock(String watchlistId, String symbol) {
    if (!StocksCatalog.bySymbol.containsKey(symbol)) return false;
    final idx = _watchlists.indexWhere((wl) => wl.id == watchlistId);
    if (idx == -1) return false;

    final wl = _watchlists[idx];
    if (wl.symbols.contains(symbol)) return false;

    final updated = List<String>.from(wl.symbols)..add(symbol);
    _watchlists[idx] = wl.copyWith(symbols: updated);
    _persist();
    notifyListeners();
    return true;
  }

  void addAllStocks(String watchlistId) {
    final idx = _watchlists.indexWhere((wl) => wl.id == watchlistId);
    if (idx == -1) return;

    final wl = _watchlists[idx];
    final updated = List<String>.from(wl.symbols);
    var changed = false;
    for (final sym in StocksCatalog.symbols) {
      if (!updated.contains(sym)) {
        updated.add(sym);
        changed = true;
      }
    }
    if (!changed) return;

    _watchlists[idx] = wl.copyWith(symbols: updated);
    _persist();
    notifyListeners();
  }

  bool removeStock(String watchlistId, String symbol) {
    final idx = _watchlists.indexWhere((wl) => wl.id == watchlistId);
    if (idx == -1) return false;

    final wl = _watchlists[idx];
    if (!wl.symbols.contains(symbol)) return false;

    final updated = List<String>.from(wl.symbols)..remove(symbol);
    _watchlists[idx] = wl.copyWith(symbols: updated);
    _persist();
    notifyListeners();
    return true;
  }

  bool toggleStock(String watchlistId, String symbol) {
    final idx = _watchlists.indexWhere((wl) => wl.id == watchlistId);
    if (idx == -1) return false;
    if (_watchlists[idx].symbols.contains(symbol)) {
      return removeStock(watchlistId, symbol);
    }
    return addStock(watchlistId, symbol);
  }

  void reorderStock(String watchlistId, int oldIndex, int newIndex) {
    final idx = _watchlists.indexWhere((wl) => wl.id == watchlistId);
    if (idx == -1) return;

    final symbols = List<String>.from(_watchlists[idx].symbols);
    if (oldIndex < 0 || oldIndex >= symbols.length) return;
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= symbols.length || oldIndex == newIndex) {
      return;
    }

    final item = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, item);
    _watchlists[idx] = _watchlists[idx].copyWith(symbols: symbols);
    _persist();
    notifyListeners();
  }

  String? _validateName(String trimmedName, {String? excludeId}) {
    if (trimmedName.isEmpty) {
      return 'Watchlist name cannot be empty.';
    }
    if (trimmedName.length > maxNameLength) {
      return 'Name must be $maxNameLength characters or fewer.';
    }
    final lower = trimmedName.toLowerCase();
    final duplicate = _watchlists.any(
      (wl) => wl.id != excludeId && wl.name.toLowerCase() == lower,
    );
    if (duplicate) {
      return 'A watchlist named "$trimmedName" already exists.';
    }
    return null;
  }
}
