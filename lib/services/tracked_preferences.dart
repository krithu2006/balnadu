import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalDataChange {
  const LocalDataChange(this.key);
  final String key;
}

/// Publishes completed local persistence changes, never network operations.
/// Consumers coalesce these events; local saving is independent of cloud sync.
class TrackedPreferences {
  TrackedPreferences(this.preferences);
  final SharedPreferences preferences;
  static final changes = StreamController<LocalDataChange>.broadcast(
    sync: true,
  );
  static int _batchDepth = 0;
  static final _batchedKeys = <String>{};
  static bool get isBatching => _batchDepth > 0;

  /// Import/reset are multi-key mutations. Publish only the completed state.
  static Future<T> batch<T>(Future<T> Function() action) async {
    _batchDepth++;
    try {
      return await action();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0) {
        final keys = _batchedKeys.toList();
        _batchedKeys.clear();
        for (final key in keys) {
          changes.add(LocalDataChange(key));
        }
      }
    }
  }

  Object? get(String key) => preferences.get(key);
  bool containsKey(String key) => preferences.containsKey(key);
  String? getString(String key) => preferences.getString(key);
  List<String>? getStringList(String key) => preferences.getStringList(key);
  int? getInt(String key) => preferences.getInt(key);
  double? getDouble(String key) => preferences.getDouble(key);
  bool? getBool(String key) => preferences.getBool(key);

  Future<bool> _write(
    String key,
    Object? value,
    Future<bool> Function() save,
  ) async {
    final changed = jsonEncode(preferences.get(key)) != jsonEncode(value);
    final success = await save();
    if (success && changed) {
      if (isBatching) {
        _batchedKeys.add(key);
      } else {
        changes.add(LocalDataChange(key));
      }
    }
    return success;
  }

  Future<bool> setString(String key, String value) =>
      _write(key, value, () => preferences.setString(key, value));
  Future<bool> setStringList(String key, List<String> value) =>
      _write(key, value, () => preferences.setStringList(key, value));
  Future<bool> setInt(String key, int value) =>
      _write(key, value, () => preferences.setInt(key, value));
  Future<bool> setDouble(String key, double value) =>
      _write(key, value, () => preferences.setDouble(key, value));
  Future<bool> setBool(String key, bool value) =>
      _write(key, value, () => preferences.setBool(key, value));
  Future<bool> remove(String key) =>
      _write(key, null, () => preferences.remove(key));
}
