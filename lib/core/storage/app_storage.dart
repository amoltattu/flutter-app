import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight key-value storage abstraction so persistence can be tested
/// deterministically without platform channels.
abstract class AppStorage {
  String? getString(String key);
  Future<void> setString(String key, String value);

  int? getInt(String key);
  Future<void> setInt(String key, int value);

  bool containsKey(String key);
}

class SharedPreferencesStorage implements AppStorage {
  SharedPreferencesStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<SharedPreferencesStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SharedPreferencesStorage(prefs);
  }

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  int? getInt(String key) => _prefs.getInt(key);

  @override
  Future<void> setInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  @override
  bool containsKey(String key) => _prefs.containsKey(key);
}

/// In-memory [AppStorage] implementation for unit tests.
class InMemoryStorage implements AppStorage {
  final Map<String, Object> _store = {};

  @override
  String? getString(String key) {
    final val = _store[key];
    return val is String ? val : null;
  }

  @override
  Future<void> setString(String key, String value) {
    _store[key] = value;
    return SynchronousFuture<void>(null);
  }

  @override
  int? getInt(String key) {
    final val = _store[key];
    return val is int ? val : null;
  }

  @override
  Future<void> setInt(String key, int value) {
    _store[key] = value;
    return SynchronousFuture<void>(null);
  }

  @override
  bool containsKey(String key) => _store.containsKey(key);
}
