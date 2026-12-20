import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/profile_service.dart';
import 'access.dart';
import 'grove_content.dart';

enum GroveRecallDirection { forward, reverse }

class GroveQuestion {
  const GroveQuestion(this.recordId, this.direction, this.choices);

  final String recordId;
  final GroveRecallDirection direction;
  final List<String> choices;
}

/// Profile-scoped progress separating exploration, guided practice, sequence
/// trail, and independent assessment recall. Visiting a station never grants
/// recall or mastery.
class BanyanGroveProgress {
  BanyanGroveProgress({Random? random, List<BanyanGroveRecord>? records})
    : _random = random ?? Random(),
      _records = records ?? activeBanyanGroveRecords;

  final Random _random;
  final List<BanyanGroveRecord> _records;

  final Set<String> explored = <String>{};
  final Set<String> guidedCorrect = <String>{};
  final Set<String> forwardCorrect = <String>{};
  final Set<String> reverseCorrect = <String>{};
  final Set<String> revision = <String>{};
  final Set<String> attempted = <String>{};
  final Set<String> assisted = <String>{};
  bool sequenceCompleted = false;
  bool assessmentSubmitted = false;

  Set<String> get _ids => _records.map((r) => r.id).toSet();

  bool get allExplored => _ids.isNotEmpty && explored.containsAll(_ids);

  bool get canPractice => explored.length >= 2;
  bool get canMatch => explored.length >= 2;
  bool get canTrail => allExplored;
  bool get canAssess => allExplored;

  bool recalledBothWays(String id) =>
      forwardCorrect.contains(id) && reverseCorrect.contains(id);

  int get recalledCount => _ids.where(recalledBothWays).length;

  /// Next recommended unvisited station for butterfly guidance.
  BanyanGroveRecord? get nextToExplore {
    for (final record in _records) {
      if (!explored.contains(record.id)) return record;
    }
    return null;
  }

  String _attemptKey(String id, GroveRecallDirection dir) => '$id.${dir.name}';

  void markExplored(String id) {
    if (_ids.contains(id)) explored.add(id);
  }

  void recordGuided(String id, bool correct, {bool usedHint = false}) {
    if (!explored.contains(id)) return;
    if (correct && !usedHint) {
      guidedCorrect.add(id);
    } else if (!correct) {
      revision.add(id);
    }
  }

  void recordMatchAttempt(String nameId, String pictureId, bool correct) {
    if (!explored.contains(nameId) || !explored.contains(pictureId)) return;
    if (correct) {
      guidedCorrect.add(nameId);
    } else {
      revision.add(nameId);
    }
  }

  void markSequenceCompleted() {
    if (allExplored) sequenceCompleted = true;
  }

  final Map<(String, GroveRecallDirection), int> _lastAnswerPositions = {};

  GroveQuestion? buildQuestion(
    String id,
    GroveRecallDirection direction, {
    int maxChoices = 4,
  }) {
    if (!explored.contains(id) || explored.length < 2) return null;
    final distractors = explored.where((value) => value != id).toList()
      ..shuffle(_random);
    final choices = distractors.take(maxChoices - 1).toList();
    final key = (id, direction);
    final oldPosition = _lastAnswerPositions[key];
    final available = [
      for (var i = 0; i <= choices.length; i++)
        if (i != oldPosition || choices.isEmpty) i,
    ];
    final position = available[_random.nextInt(available.length)];
    choices.insert(position, id);
    _lastAnswerPositions[key] = position;
    return GroveQuestion(id, direction, List<String>.unmodifiable(choices));
  }

  /// Builds the neutral-until-submit final assessment covering all four
  /// records in both forward and reverse directions.
  List<GroveQuestion> buildAssessment() {
    if (!allExplored) return const <GroveQuestion>[];
    final items = <GroveQuestion>[
      for (final record in _records)
        buildQuestion(record.id, GroveRecallDirection.forward)!,
      for (final record in _records)
        buildQuestion(record.id, GroveRecallDirection.reverse)!,
    ]..shuffle(_random);
    return items;
  }

  /// Evaluates a submitted assessment answer without letting exploration or
  /// guided hints inflate independent recall.
  bool submitAssessmentAnswer(
    GroveQuestion q,
    String selectedId, {
    bool usedHint = false,
  }) {
    if (!explored.contains(q.recordId) ||
        !q.choices.contains(q.recordId) ||
        !q.choices.contains(selectedId) ||
        !q.choices.every(explored.contains)) {
      return false;
    }
    final key = _attemptKey(q.recordId, q.direction);
    attempted.add(key);
    if (usedHint) assisted.add(key);
    final correct = selectedId == q.recordId;
    final target = q.direction == GroveRecallDirection.forward
        ? forwardCorrect
        : reverseCorrect;
    if (correct && !usedHint) {
      target.add(q.recordId);
      if (recalledBothWays(q.recordId)) revision.remove(q.recordId);
    } else if (!correct) {
      target.remove(q.recordId);
      revision.add(q.recordId);
    }
    return correct;
  }

  void finalizeAssessment() {
    if (allExplored) assessmentSubmitted = true;
  }

  void resetPracticeFlags() {
    assessmentSubmitted = false;
  }

  Map<String, Object> toJson() => <String, Object>{
    'version': 1,
    'explored': explored.toList(),
    'guided': guidedCorrect.toList(),
    'forward': forwardCorrect.toList(),
    'reverse': reverseCorrect.toList(),
    'revision': revision.toList(),
    'attempted': attempted.toList(),
    'assisted': assisted.toList(),
    'sequenceCompleted': sequenceCompleted,
    'assessmentSubmitted': assessmentSubmitted,
  };

  void restore(Object? data) {
    if (data is! Map || data['version'] != 1) return;
    final validIds = _ids;
    Set<String> pick(Object? value) => value is List
        ? value.whereType<String>().where(validIds.contains).toSet()
        : <String>{};
    final restoredExplored = pick(data['explored']);
    explored
      ..clear()
      ..addAll(restoredExplored);
    guidedCorrect
      ..clear()
      ..addAll(pick(data['guided']).intersection(restoredExplored));
    forwardCorrect
      ..clear()
      ..addAll(pick(data['forward']).intersection(restoredExplored));
    reverseCorrect
      ..clear()
      ..addAll(pick(data['reverse']).intersection(restoredExplored));
    revision
      ..clear()
      ..addAll(pick(data['revision']).intersection(restoredExplored));
    final allowedAttemptKeys = <String>{
      for (final id in restoredExplored)
        for (final dir in GroveRecallDirection.values) _attemptKey(id, dir),
    };
    Set<String> pickAttempts(Object? value) => value is List
        ? value.whereType<String>().where(allowedAttemptKeys.contains).toSet()
        : <String>{};
    attempted
      ..clear()
      ..addAll(pickAttempts(data['attempted']));
    assisted
      ..clear()
      ..addAll(pickAttempts(data['assisted']).intersection(attempted));
    sequenceCompleted = data['sequenceCompleted'] == true && allExplored;
    assessmentSubmitted = data['assessmentSubmitted'] == true && allExplored;
  }
}

/// Local profile- and cloud-space-scoped storage (never synced to cloud or
/// reading progress).
class BanyanGroveStore {
  BanyanGroveStore(
    this._prefs,
    String profileId,
    this.isCurrent, {
    String regionId = banyanFirstRegionId,
  }) : _space = _prefs.getString('cloud_sync_active_space_v1'),
       key = ProfileService.scopedKeyFor(
         profileId,
         'banyan_grove_review_v1_${Uri.encodeComponent(_prefs.getString('cloud_sync_active_space_v1') ?? 'device')}${regionId == banyanFirstRegionId ? '' : ':region:${Uri.encodeComponent(regionId)}'}',
       );

  final SharedPreferences _prefs;
  final bool Function() isCurrent;
  final String? _space;
  final String key;

  static final Map<String, Future<bool>> _pending = <String, Future<bool>>{};

  bool get valid =>
      (banyanPrivateReview || banyanReligiousContentApproved) &&
      isCurrent() &&
      _prefs.getString('cloud_sync_active_space_v1') == _space &&
      _prefs.getString('cloud_sync_space_transition_v1') == null;

  Future<void> load(BanyanGroveProgress progress) async {
    try {
      await _pending[key];
    } catch (_) {
      // Keep last known checkpoint.
    }
    if (!valid) return;
    final raw = _prefs.getString(key);
    if (raw == null) return;
    try {
      progress.restore(jsonDecode(raw));
    } on FormatException {
      // Ignore corrupt checkpoint.
    }
  }

  Future<bool> save(BanyanGroveProgress progress) async {
    if (!valid) return false;
    final snapshot = jsonEncode(progress.toJson());
    Future<bool> write() async =>
        valid && await _prefs.setString(key, snapshot);
    final previous = _pending[key];
    final next = previous == null
        ? write()
        : previous.then((_) => write(), onError: (Object _) => write());
    _pending[key] = next;
    try {
      return await next;
    } finally {
      if (identical(_pending[key], next)) _pending.remove(key);
    }
  }

  /// Reads persisted discovery & two-way recall sets across every region for
  /// live synchronization in the Region Selector and 24-entry Discovery Album.
  static Future<
    ({
      Set<String> explored,
      Set<String> recalled,
      Map<String, (int done, int total)> regionCounts,
    })
  >
  loadAllRegions(
    SharedPreferences prefs,
    String profileId,
    bool Function() isCurrent,
    List<BanyanGroveRecord> allRecords,
  ) async {
    final exploredAll = <String>{};
    final recalledAll = <String>{};
    final counts = <String, (int, int)>{};
    final byRegion = <String, List<BanyanGroveRecord>>{};
    for (final rec in allRecords) {
      byRegion.putIfAbsent(rec.regionId, () => <BanyanGroveRecord>[]).add(rec);
    }
    for (final entry in byRegion.entries) {
      final prog = BanyanGroveProgress(records: entry.value);
      final store = BanyanGroveStore(
        prefs,
        profileId,
        isCurrent,
        regionId: entry.key,
      );
      await store.load(prog);
      exploredAll.addAll(prog.explored);
      for (final rec in entry.value) {
        if (prog.recalledBothWays(rec.id)) recalledAll.add(rec.id);
      }
      counts[entry.key] = (prog.explored.length, entry.value.length);
    }
    return (
      explored: exploredAll,
      recalled: recalledAll,
      regionCounts: counts,
    );
  }
}
