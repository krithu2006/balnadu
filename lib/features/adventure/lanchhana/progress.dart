import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/profile_service.dart';
import 'catalog.dart';
import 'session.dart';

/// This key belongs to the child profile but is deliberately excluded from the
/// cloud snapshot allowlist. A captured owner cannot follow profile changes.
class ForestProgress {
  ForestProgress(this._prefs, String profile, this.isCurrent)
    : key = ProfileService.scopedKeyFor(
        profile,
        'lanchhana_local_v1_${Uri.encodeComponent(_prefs.getString('cloud_sync_active_space_v1') ?? 'device')}',
      );

  final SharedPreferences _prefs;
  final bool Function() isCurrent;
  final String key;
  final explored = <String>{};
  final completed = <String>{};
  ForestDifficulty difficulty = ForestDifficulty.beginner;
  final _rounds = <String, ForestRound>{};
  ForestRound? _round;
  static final _pending = <String, Future<bool>>{};

  ForestRound? get round => _round;
  set round(ForestRound? value) {
    _round = value;
    if (value != null) {
      final id = _roundKey(value.activity, value.difficulty);
      _rounds.remove(id);
      _rounds[id] = value;
    }
  }

  static String _roundKey(
    ForestActivity activity,
    ForestDifficulty difficulty,
  ) => '${activity.name}.${difficulty.name}';

  ForestRound? roundFor(ForestActivity activity, ForestDifficulty difficulty) =>
      _rounds[_roundKey(activity, difficulty)];

  ForestRound? get unfinished => _rounds.values
      .toList()
      .reversed
      .where((item) => !item.complete)
      .firstOrNull;

  Future<void> loadLatest() async {
    try {
      await _pending[key];
    } catch (_) {
      // Read the last available local snapshot after a failed save.
    }
    load();
  }

  void load() {
    if (!isCurrent()) return;
    final raw = _prefs.getString(key);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return;
      explored.addAll(
        _strings(
          data['explored'],
        ).where((id) => forestCatalog.any((record) => record.id == id)),
      );
      completed.addAll(_strings(data['completed']));
      difficulty = ForestDifficulty.values.firstWhere(
        (level) => level.name == data['difficulty'],
        orElse: () => ForestDifficulty.beginner,
      );
      final rounds = data['rounds'];
      if (rounds is List) {
        for (final value in rounds) {
          final restored = ForestRound.restore(value);
          if (restored != null) {
            _rounds[_roundKey(restored.activity, restored.difficulty)] =
                restored;
          }
        }
      }
      round = _rounds[data['current']] ?? ForestRound.restore(data['round']);
    } on FormatException {
      // An unreadable local checkpoint can be replaced by a fresh session.
    }
  }

  Iterable<String> _strings(Object? value) =>
      value is List ? value.whereType<String>() : const [];

  Future<bool> save() async {
    if (!isCurrent()) return false;
    final current = round;
    final snapshot = jsonEncode({
      'explored': explored.toList(),
      'completed': completed.toList(),
      'difficulty': difficulty.name,
      'current': current == null
          ? null
          : _roundKey(current.activity, current.difficulty),
      'rounds': _rounds.values.map((item) => item.toJson()).toList(),
    });
    Future<bool> write() async =>
        isCurrent() && await _prefs.setString(key, snapshot);
    final previous = _pending[key];
    final pending = previous == null
        ? write()
        : previous.then((_) => write(), onError: (Object _) => write());
    _pending[key] = pending;
    try {
      return await pending;
    } finally {
      if (identical(_pending[key], pending)) _pending.remove(key);
    }
  }
}
