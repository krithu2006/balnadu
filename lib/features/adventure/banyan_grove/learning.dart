import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/profile_service.dart';
import 'access.dart';

/// Consolidated alias to [banyanReligiousContentApproved] so inconsistent flags
/// can never accidentally expose unapproved religious content.
const bool banyanReligiousContentApprovedV1 = banyanReligiousContentApproved;

class LearningRecord {
  const LearningRecord(this.id, this.sequence);
  final String id;
  final int sequence;
}

/// Anonymous fixtures have no educational or religious meaning.
const banyanFixtureRecords = <LearningRecord>[
  LearningRecord('fixture_a', 1),
  LearningRecord('fixture_b', 2),
  LearningRecord('fixture_c', 3),
  LearningRecord('fixture_d', 4),
];

enum RecallDirection { forward, reverse }

class LearningQuestion {
  const LearningQuestion(this.recordId, this.direction, this.choices);
  final String recordId;
  final RecallDirection direction;
  final List<String> choices;
}

/// Tracks teaching separately from recall; observing never grants mastery.
class BanyanLearning {
  BanyanLearning({Random? random}) : _random = random ?? Random();
  final Random _random;
  final Set<String> taught = {};
  final Set<String> forwardCorrect = {};
  final Set<String> reverseCorrect = {};
  final Set<String> revision = {};
  final Set<String> attempted = {};
  final Set<String> assisted = {};
  String _attemptKey(String id, RecallDirection direction) =>
      '$id.${direction.name}';
  static final Set<String> _ids = banyanFixtureRecords.map((r) => r.id).toSet();

  bool get allTaught => taught.containsAll(_ids);
  bool get recapReady => allTaught;
  bool recalledBothWays(String id) =>
      forwardCorrect.contains(id) && reverseCorrect.contains(id);
  @Deprecated('Immediate recall cannot establish mastery.')
  bool mastered(String id) => false;

  void teach(String id) {
    if (_ids.contains(id)) taught.add(id);
  }

  /// Returns null until the requested association has been taught. All choices
  /// are drawn from taught records, including when used for matching.
  LearningQuestion? question(
    String id,
    RecallDirection direction, {
    int choiceCount = 4,
  }) {
    if (!taught.contains(id) || taught.length < 2 || choiceCount < 2) {
      return null;
    }
    final distractors = taught.where((value) => value != id).toList()
      ..shuffle(_random);
    final choices = <String>[id, ...distractors.take(choiceCount - 1)]
      ..shuffle(_random);
    return LearningQuestion(id, direction, List.unmodifiable(choices));
  }

  /// Returns false for invalid or untaught inputs without changing progress.
  bool answer(
    LearningQuestion question,
    String selected, {
    bool assistedAttempt = false,
  }) {
    if (!taught.contains(question.recordId) ||
        question.choices.length < 2 ||
        question.choices.toSet().length != question.choices.length ||
        !question.choices.contains(question.recordId) ||
        !question.choices.contains(selected) ||
        !question.choices.every(taught.contains)) {
      return false;
    }
    final attemptKey = _attemptKey(question.recordId, question.direction);
    attempted.add(attemptKey);
    if (assistedAttempt) assisted.add(attemptKey);
    final correct = selected == question.recordId;
    final recalled = question.direction == RecallDirection.forward
        ? forwardCorrect
        : reverseCorrect;
    if (correct && !assistedAttempt) {
      recalled.add(question.recordId);
      if (recalledBothWays(question.recordId)) {
        revision.remove(question.recordId);
      }
    } else if (correct) {
      // Assistance does not establish independent recall.
    } else {
      recalled.remove(question.recordId);
      revision.add(question.recordId);
    }
    return correct;
  }

  /// A sequence prompt is available only when its next station was taught.
  String? nextInSequence(String id) {
    final index = banyanFixtureRecords.indexWhere((record) => record.id == id);
    if (index < 0 ||
        !taught.contains(id) ||
        index + 1 >= banyanFixtureRecords.length) {
      return null;
    }
    final next = banyanFixtureRecords[index + 1].id;
    return taught.contains(next) ? next : null;
  }

  List<LearningQuestion> recap() {
    if (!recapReady) return const [];
    final questions = <LearningQuestion>[
      for (final record in banyanFixtureRecords)
        for (final direction in RecallDirection.values)
          question(record.id, direction)!,
    ]..shuffle(_random);
    return questions;
  }

  Map<String, Object> toJson() => {
    'version': 1,
    'taught': taught.toList(),
    'forward': forwardCorrect.toList(),
    'reverse': reverseCorrect.toList(),
    'revision': revision.toList(),
    'attempted': attempted.toList(),
    'assisted': assisted.toList(),
  };

  void restore(Object? data) {
    if (data is! Map || data['version'] != 1) return;
    Set<String> valid(Object? value) => value is List
        ? value.whereType<String>().where(_ids.contains).toSet()
        : {};
    final restoredTaught = valid(data['taught']);
    taught
      ..clear()
      ..addAll(restoredTaught);
    forwardCorrect
      ..clear()
      ..addAll(valid(data['forward']).intersection(restoredTaught));
    reverseCorrect
      ..clear()
      ..addAll(valid(data['reverse']).intersection(restoredTaught));
    revision
      ..clear()
      ..addAll(valid(data['revision']).intersection(restoredTaught));
    Set<String> validAttempts(Object? value) {
      final allowed = {
        for (final id in restoredTaught)
          for (final direction in RecallDirection.values)
            _attemptKey(id, direction),
      };
      return value is List
          ? value.whereType<String>().where(allowed.contains).toSet()
          : {};
    }

    attempted
      ..clear()
      ..addAll(validAttempts(data['attempted']));
    assisted
      ..clear()
      ..addAll(validAttempts(data['assisted']).intersection(attempted));
  }
}

/// Local profile and cloud-space scoped checkpoint, never part of cloud sync.
class BanyanLearningStore {
  BanyanLearningStore(this._prefs, String profile, this.isCurrent)
    : _space = _prefs.getString('cloud_sync_active_space_v1'),
      key = ProfileService.scopedKeyFor(
        profile,
        'banyan_learning_fixture_v1_${Uri.encodeComponent(_prefs.getString('cloud_sync_active_space_v1') ?? 'device')}',
      );
  final SharedPreferences _prefs;
  final bool Function() isCurrent;
  final String? _space;
  bool get valid =>
      isCurrent() &&
      _prefs.getString('cloud_sync_active_space_v1') == _space &&
      _prefs.getString('cloud_sync_space_transition_v1') == null;
  final String key;
  static final _pending = <String, Future<bool>>{};

  Future<void> load(BanyanLearning learning) async {
    try {
      await _pending[key];
    } catch (_) {
      /* use last checkpoint */
    }
    if (!valid) return;
    final raw = _prefs.getString(key);
    if (raw == null) return;
    try {
      learning.restore(jsonDecode(raw));
    } on FormatException {
      /* ignore corrupt checkpoint */
    }
  }

  Future<bool> save(BanyanLearning learning) async {
    if (!valid) return false;
    final snapshot = jsonEncode(learning.toJson());
    Future<bool> write() async =>
        valid && await _prefs.setString(key, snapshot);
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
