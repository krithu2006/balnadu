import 'parent_service.dart';
import 'local_mutation_lock.dart';
import '../data/chanakya_sequence.dart';
import 'dart:async';
import 'tracked_preferences.dart';
import '../models/interactive_quiz.dart';
import '../models/quiz_variant_progress.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/badges.dart';
import '../data/interactive_quiz_repository.dart';
import '../data/retired_story_history.dart';
import '../models/in_app_notice.dart';
import '../models/story_progress.dart';
import '../models/avatar_family.dart';
import 'local_notification_service.dart';
import 'auth_service.dart';
import 'avatar_photo_service.dart';
import 'in_app_notifications.dart';
import 'profile_service.dart';
import '../widgets/badge_unlock_dialog.dart';

enum ReadingTimeKind { story, comic }

/// Tracks everything about a child's progress: quiz history, points,
/// reading streak, badges, and profile identity (name/avatar). Backed by
/// SharedPreferences so it survives an app restart.
class ProgressService extends GetxService {
  String get _keyResults => _profiles.scopedKey('progress_results');
  String get _keyChildName => _profiles.scopedKey('progress_child_name');
  String get _keyAvatarId => _profiles.scopedKey('progress_avatar_id');
  String get _keyEvolutionCelebrated =>
      _profiles.scopedKey('progress_avatar_evolution_celebrated');
  String get _keyEvolutionPendingFrom =>
      _profiles.scopedKey('progress_avatar_evolution_pending_from');
  String get _keyAvatarPhotoPath =>
      _profiles.scopedKey('progress_avatar_photo_path');
  String get _keyCurrentStreak =>
      _profiles.scopedKey('progress_current_streak');
  String get _keyLongestStreak =>
      _profiles.scopedKey('progress_longest_streak');
  String get _keyLastOpenedDate =>
      _profiles.scopedKey('progress_last_opened_date');
  String get _keyEarnedBadges => _profiles.scopedKey('progress_earned_badges');
  String get _keyPinnedBadges => _profiles.scopedKey('progress_pinned_badges');
  String get _keyPerfectScoreCount =>
      _profiles.scopedKey('progress_perfect_score_count');
  String get _keyLanguagesCompleted =>
      _profiles.scopedKey('progress_languages_completed');
  String get _keyComicLanguagesCompleted =>
      _profiles.scopedKey('progress_comic_languages_completed');
  String get _keyComicsCompleted =>
      _profiles.scopedKey('progress_comics_completed');
  String get _keyComicPagesTurned =>
      _profiles.scopedKey('progress_comic_pages_turned');
  String get _keyEarlyBird => _profiles.scopedKey('progress_early_bird');
  String get _keyNightOwl => _profiles.scopedKey('progress_night_owl');
  String get _keyTotalReadingSeconds =>
      _profiles.scopedKey('progress_total_reading_seconds');
  String get _keyDailyReadingSeconds =>
      _profiles.scopedKey('progress_daily_reading_seconds');
  String get _keyDailyReadingDate =>
      _profiles.scopedKey('progress_daily_reading_date');
  String get _keyReadingCapCheckpoint =>
      _profiles.scopedKey('progress_reading_cap_checkpoint_v1');
  String get _keyLanguageReadCounts =>
      _profiles.scopedKey('progress_language_read_counts');
  String get _keyWordsLearned => _profiles.scopedKey('progress_words_learned');
  String get _keyReaderPositions =>
      _profiles.scopedKey('progress_reader_positions');
  String get _keyComicPositions =>
      _profiles.scopedKey('progress_comic_positions');
  String get _keyReadingSecondsByStory =>
      _profiles.scopedKey('progress_reading_seconds_by_story');
  String get _keyStoryReadingSecondsByStory =>
      _profiles.scopedKey('progress_story_reading_seconds_by_story');
  String get _keyComicReadingSecondsByStory =>
      _profiles.scopedKey('progress_comic_reading_seconds_by_story');
  String get _keyOpenedDates => _profiles.scopedKey('progress_opened_dates');
  String get _keyBadgeEarnedAt =>
      _profiles.scopedKey('progress_badge_earned_at');

  /// Added for the Profile tab's "This Week" card. Deliberately a new,
  /// profile-scoped key of its own rather than a change to any existing one.
  String get _keyReadingDates => _profiles.scopedKey('progress_reading_dates');

  late TrackedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  final RxMap<String, StoryProgress> _results = <String, StoryProgress>{}.obs;
  final RxString childName = ''.obs; // empty => use the translated default
  final RxString avatarId = 'cat'.obs;
  final RxInt lastCelebratedAvatarStage = 0.obs;
  final RxInt pendingEvolutionFrom = (-1).obs;

  /// Absolute path to a gallery photo the child chose instead of a preset,
  /// or empty when a preset is in use. The file lives in the app's documents
  /// directory (not the picker's cache, which the OS is free to clear), so
  /// the choice survives a restart.
  final RxString avatarPhotoPath = ''.obs;
  final RxInt currentStreak = 0.obs;
  final RxInt longestStreak = 0.obs;
  final RxSet<String> earnedBadgeIds = <String>{}.obs;
  final RxList<String> pinnedBadgeIds = <String>[].obs;
  static const int maxPinnedBadges = 3;
  final RxInt perfectScoreCount = 0.obs;
  final RxSet<String> languagesCompleted = <String>{}.obs;
  final RxSet<String> comicLanguagesCompleted = <String>{}.obs;

  /// How many times a comic has been read all the way to the end, and how
  /// many comic pages have been turned in total. Both drive comic badges,
  /// and both are cumulative across re-reads — finishing the same comic a
  /// second time counts again, which is the point of Comic Fan.
  final RxInt comicsCompleted = 0.obs;
  final RxInt comicPagesTurned = 0.obs;
  final RxBool earlyBirdAchieved = false.obs;
  final RxBool nightOwlAchieved = false.obs;

  /// Cumulative time spent inside the Story Reader, all-time and for today.
  final RxInt totalReadingSeconds = 0.obs;
  final RxInt todayReadingSeconds = 0.obs;

  /// Read-time totals loaded on a previous calendar day cannot block today's
  /// reader before another session has been recorded.
  int get readingSecondsToday {
    final recorded = todayReadingSeconds.value;
    return _dailyReadingDate == _todayKey() ? recorded : 0;
  }

  ({String day, int excess})? _recoveredReadingCharge;
  ({Object owner, bool Function() current})? _liveReadingCheckpoint;

  /// An interrupted reader can only consume the slice it had reserved. Keep
  /// the unconfirmed part for enforcing the cap without inflating statistics.
  int get readingSecondsForLimit {
    final recovery = _recoveredReadingCharge;
    return readingSecondsToday +
        (recovery?.day == _todayKey() ? recovery!.excess : 0);
  }

  void reserveReadingSeconds(
    Object owner,
    int seconds,
    bool Function() current,
  ) {
    _liveReadingCheckpoint = (owner: owner, current: current);
    _writeReadingCheckpoint(seconds);
  }

  void settleReadingSeconds(Object owner) {
    final reservation = _liveReadingCheckpoint;
    if (!identical(owner, reservation?.owner)) return;
    _liveReadingCheckpoint = null;
    if (reservation!.current()) _writeReadingCheckpoint(0);
  }

  void _writeReadingCheckpoint(int extra) {
    final key = _keyReadingCapCheckpoint;
    final value = '${_todayKey()}:${readingSecondsForLimit + extra}';
    if (_prefs.get(key) == value) return;
    unawaited(_prefs.preferences.setString(key, value));
  }

  void _loadReadingCheckpoint() {
    if (_liveReadingCheckpoint?.current() == true) return;
    _liveReadingCheckpoint = null;
    _recoveredReadingCharge = null;
    final day = _todayKey();
    final stored = _prefs.get(_keyReadingCapCheckpoint);
    if (stored is! String || !stored.startsWith('$day:')) return;
    final seconds = int.tryParse(stored.substring(day.length + 1));
    if (seconds == null || seconds < 0 || seconds > 86400) return;
    final extra = seconds - readingSecondsToday;
    if (extra > 0) _recoveredReadingCharge = (day: day, excess: extra);
  }

  /// Locale code -> number of reader sessions, for "reads most in".
  final RxMap<String, int> languageReadCounts = <String, int>{}.obs;

  /// Glossary term ids the child has tapped, newest last.
  final RxList<String> wordsLearned = <String>[].obs;

  /// Story id -> 0-based index of the furthest scene opened, so the reader
  /// can resume where the child stopped instead of restarting a 17-scene
  /// story from the beginning. A story only appears here while it is
  /// part-read; finishing it removes the entry.
  final RxMap<String, int> readerPositions = <String, int>{}.obs;

  /// Same idea as [readerPositions] but for the Comic Reader. Kept as a
  /// separate map (and separate storage key) so a child can be mid-way
  /// through the prose Story Reader and the Comic Reader at the same time,
  /// each remembering its own place.
  final RxMap<String, int> comicPositions = <String, int>{}.obs;

  /// Cumulative reading seconds per story id ('bahubali',
  /// 'shravanabelagola'), so the Family Dashboard can break "total reading"
  /// down by story instead of only showing the combined figure.
  final RxMap<String, int> readingSecondsByStory = <String, int>{}.obs;
  final RxMap<String, int> storyReadingSecondsByStory = <String, int>{}.obs;
  final RxMap<String, int> comicReadingSecondsByStory = <String, int>{}.obs;

  /// Calendar days (as 'yyyy-mm-dd') the app has been opened on, for the
  /// Family Dashboard's weekly activity view. Trimmed to a rolling window so
  /// it can't grow forever.
  final RxSet<String> openedDates = <String>{}.obs;

  /// When each badge id was earned (ISO-8601), for the Family Dashboard's
  /// badge list. Badges earned before this field existed have no entry here
  /// — callers should treat a missing date as "earned, date unknown" rather
  /// than backfilling one, since that would just be a guess.
  final RxMap<String, String> badgeEarnedAt = <String, String>{}.obs;

  /// Calendar days (as 'yyyy-mm-dd') a reader was actually opened on, which
  /// is a stricter signal than [openedDates] (merely launching the app). Only
  /// the Profile tab's weekly card reads it. Trimmed to the same rolling
  /// window as [openedDates] so it cannot grow without bound.
  final RxSet<String> readingDates = <String>{}.obs;

  String? _dailyReadingDate;

  /// Set to true by [recordAppOpened] the moment a *new* streak day lands;
  /// the Home tab shows a toast for it, then consumes (resets) the flag.
  final RxBool justHitNewStreakDay = false.obs;

  DateTime? _lastOpenedDate;

  Future<ProgressService> init() async {
    _prefs = TrackedPreferences(await SharedPreferences.getInstance());
    _device = _prefs.preferences;
    _profiles = Get.find<ProfileService>();
    _load();
    await _chanakyaMigration;
    _profileWorker = ever<String>(_profiles.activeProfileId, (_) {
      _load();
      unawaited(_chanakyaMigration);
    });
    return this;
  }

  List<StoryProgress> get all =>
      _results.values
          .where((result) => !isRetiredStory(result.storyId))
          .toList()
        ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

  int get totalPoints => _results.values.fold(0, (sum, r) => sum + r.score);
  int get storiesCompleted => _results.length;
  AvatarFamily get avatarFamily => AvatarFamily.fromId(avatarId.value);
  AvatarMode get avatarMode =>
      avatarPhotoPath.value.isEmpty ? AvatarMode.family : AvatarMode.custom;
  AvatarStage get avatarStage => AvatarResolver.stageForPoints(totalPoints);
  AvatarProgressSnapshot get avatarProgress => AvatarProgressSnapshot(
    points: totalPoints,
    storiesCompleted: storiesCompleted,
    longestStreak: longestStreak.value,
    earnedBadges: earnedBadgeIds.length,
    comicsCompleted: comicsCompleted.value,
    wordsLearned: wordsLearned.length,
    readingSeconds: totalReadingSeconds.value,
    strongQuiz: _results.values.any((r) => r.meetsQuizPercent(80)),
  );
  bool isAvatarUnlocked(AvatarFamily family) => avatarProgress.unlocks(family);

  /// Consume only after My Avatar is shown; pending survives app restarts.
  Future<AvatarStage?> consumeAvatarEvolution() async {
    final from = pendingEvolutionFrom.value;
    if (from < 0 ||
        avatarStage.index <= from ||
        avatarStage.index <= lastCelebratedAvatarStage.value) {
      return null;
    }
    pendingEvolutionFrom.value = -1;
    lastCelebratedAvatarStage.value = avatarStage.index;
    await Future.wait([
      _prefs.setInt(_keyEvolutionCelebrated, avatarStage.index),
      _prefs.remove(_keyEvolutionPendingFrom),
    ]);
    return AvatarStage.values[from];
  }

  DateTime? get lastOpenedDate => _lastOpenedDate;

  /// Pins or unpins an earned badge for the Profile's featured shelf.
  /// Returns false only when the badge is locked or all three slots are full.
  bool togglePinnedBadge(String badgeId) {
    if (!earnedBadgeIds.contains(badgeId)) return false;
    if (pinnedBadgeIds.remove(badgeId)) {
      _prefs.setStringList(_keyPinnedBadges, pinnedBadgeIds.toList());
      return true;
    }
    if (pinnedBadgeIds.length >= maxPinnedBadges) return false;
    pinnedBadgeIds.add(badgeId);
    _prefs.setStringList(_keyPinnedBadges, pinnedBadgeIds.toList());
    return true;
  }

  /// Beginner Seeker → Story Explorer → Wisdom Keeper, by stories completed.
  String get levelTitleKey {
    if (storiesCompleted >= 3) {
      return 'level_wisdom_keeper';
    }
    if (storiesCompleted >= 1) {
      return 'level_story_explorer';
    }
    return 'level_beginner_seeker';
  }

  /// Points-to-level mapping for the Profile tab. There is no separate XP
  /// currency in the app: a level is simply [totalPoints] (the sum of quiz
  /// scores) divided into [pointsPerLevel]-point bands, so "20 / 100 XP" is a
  /// direct reading of points already earned rather than a parallel system.
  static const int pointsPerLevel = 100;

  int get level => totalPoints ~/ pointsPerLevel + 1;

  /// Points earned inside the current level band, out of [pointsPerLevel].
  int get pointsIntoLevel => totalPoints % pointsPerLevel;

  /// True once the end-of-story quiz has been taken. Finishing that quiz is
  /// what records a completed story, so the two are the same event.
  bool get hasTakenAnyQuiz => storiesCompleted >= 1;

  /// Reading days the Profile tab's weekly card aims for.
  static const int weeklyReadingGoal = 3;

  /// Monday-to-Sunday of the current week, each paired with whether a reader
  /// was opened that day. Separate from [weeklyActivity], which is a rolling
  /// 7 days of app opens for the Family Dashboard.
  List<MapEntry<DateTime, bool>> weeklyReadingDays() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        MapEntry(
          monday.add(Duration(days: i)),
          readingDates.contains(_dateKey(monday.add(Duration(days: i)))),
        ),
    ];
  }

  int get readingDaysThisWeek =>
      weeklyReadingDays().where((e) => e.value).length;

  String get displayName => childName.value.trim().isEmpty
      ? 'default_child_name'.tr
      : childName.value;

  void setChildName(String name) {
    childName.value = name.trim();
    _prefs.setString(_keyChildName, childName.value);
    _profiles.updateActiveProfile(name: childName.value);
  }

  /// Picks an evolving family. Choosing one clears any uploaded photo — the two are
  /// alternatives, and leaving a stale file behind would resurrect it the
  /// next time the child switched back.
  bool setAvatar(String id) {
    final family = AvatarFamily.fromId(id);
    if (family.name != id || !isAvatarUnlocked(family)) return false;
    id = family.name;
    avatarId.value = id;
    _prefs.setString(_keyAvatarId, id);
    _profiles.updateActiveProfile(avatarId: id, avatarPhotoPath: '');
    if (avatarPhotoPath.value.isNotEmpty) _clearAvatarPhoto();
    return true;
  }

  /// Points the profile at a photo already copied into permanent storage.
  Future<void> setAvatarPhoto(String path) async {
    final owner = _profiles.activeProfileId.value;
    final photo = File(path);
    if (path.isEmpty || !await photo.exists() || await photo.length() == 0) {
      throw const FileSystemException('Avatar photo does not exist');
    }
    await LocalMutationLock.run(() async {
      if (_profiles.activeProfileId.value != owner) return;
      final previous = avatarPhotoPath.value;
      await _prefs.setString(_keyAvatarPhotoPath, path);
      await _profiles.updateActiveProfile(avatarPhotoPath: path);
      avatarPhotoPath.value = path;
      if (previous.isNotEmpty && previous != path) _deleteQuietly(previous);
    });
  }

  void _clearAvatarPhoto() {
    final previous = avatarPhotoPath.value;
    avatarPhotoPath.value = '';
    _prefs.remove(_keyAvatarPhotoPath);
    _profiles.updateActiveProfile(avatarPhotoPath: '');
    if (previous.isNotEmpty) _deleteQuietly(previous);
  }

  /// Best-effort cleanup: a leftover avatar file is not worth an error path.
  void _deleteQuietly(String path) {
    unawaited(
      AvatarPhotoService.deleteOwnedPhoto(path).catchError((Object _) {}),
    );
  }

  /// Call once per cold start, after the first frame (badge unlocks show a
  /// dialog, which needs a live navigator). Updates the reading streak.
  void recordAppOpened() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = _lastOpenedDate;

    if (last == null) {
      currentStreak.value = 1;
    } else {
      final diff = today.difference(last).inDays;
      if (diff == 0) {
        // Opened again today — unchanged.
      } else if (diff == 1) {
        currentStreak.value += 1;
        justHitNewStreakDay.value = true;
      } else {
        currentStreak.value = 1;
      }
    }
    if (currentStreak.value > longestStreak.value) {
      longestStreak.value = currentStreak.value;
    }
    _lastOpenedDate = today;

    _prefs.setInt(_keyCurrentStreak, currentStreak.value);
    _prefs.setInt(_keyLongestStreak, longestStreak.value);
    _prefs.setString(_keyLastOpenedDate, today.toIso8601String());

    if (openedDates.add(_dateKey(today))) {
      _trimOpenedDates();
      _prefs.setStringList(_keyOpenedDates, openedDates.toList());
    }

    _evaluateBadges();
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Keeps [openedDates] from growing forever — only a rolling window is
  /// ever shown (the dashboard only needs the last 7 days), so anything
  /// older is dropped once the set gets large.
  void _trimOpenedDates() {
    if (openedDates.length <= 60) return;
    final sorted = openedDates.toList()..sort();
    for (final old in sorted.take(sorted.length - 60)) {
      openedDates.remove(old);
    }
  }

  /// Marks today as a reading day. Called from [recordStoryOpened], so both
  /// the Story Reader and the Comic Reader feed it without either screen
  /// needing to know this exists.
  void _recordReadingDay() {
    final now = DateTime.now();
    if (!readingDates.add(_dateKey(DateTime(now.year, now.month, now.day)))) {
      return;
    }
    if (readingDates.length > 60) {
      final sorted = readingDates.toList()..sort();
      for (final old in sorted.take(sorted.length - 60)) {
        readingDates.remove(old);
      }
    }
    _prefs.setStringList(_keyReadingDates, readingDates.toList());
    if (Get.isRegistered<LocalNotificationService>()) {
      Get.find<LocalNotificationService>().onReadingActivityRecorded();
    }
  }

  /// True when either reader recorded activity on [day]. Notification
  /// scheduling uses this to omit today's 8pm streak warning.
  bool readOnDate(DateTime day) => readingDates.contains(_dateKey(day));

  /// True if the app was opened on [day] (time of day ignored).
  bool openedOnDate(DateTime day) => openedDates.contains(_dateKey(day));

  /// The last 7 calendar days, oldest first, ending today — each paired
  /// with whether the app was opened that day. Drives the Family
  /// Dashboard's weekly activity view.
  List<MapEntry<DateTime, bool>> weeklyActivity() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = 6; i >= 0; i--)
        MapEntry(
          today.subtract(Duration(days: i)),
          openedOnDate(today.subtract(Duration(days: i))),
        ),
    ];
  }

  // Device-local evidence only. Resume, scoring and cloud payloads are unchanged.
  // Retain the distinction between an opened first page and no saved index.
  SharedPreferences? _device;
  final _readingRevision = 0.obs;

  String? get _activityKey {
    final profile = Get.find<ProfileService>().activeProfileId.value;
    final inbox = InAppNotifications.maybe;
    final scope = inbox?.scope;
    if (profile.isEmpty || (inbox != null && scope == null)) return null;
    return ProfileService.scopedKeyFor(
      profile,
      'reading_evidence_v1_${InAppNotifications.storageKey((profileId: profile, accountId: scope?.accountId))}',
    );
  }

  void _markReading(String id, bool comic, bool finished) {
    final prefs = _device;
    if (prefs == null) return;
    final key = _activityKey;
    if (key == null) return;
    final marks = prefs.getStringList(key) ?? <String>[];
    final mark = '${comic ? "c" : "s"}:$id';
    if (marks.contains('done:$mark')) return;
    if (finished) {
      marks.remove(mark);
      marks.add('done:$mark');
    } else if (!marks.contains(mark)) {
      marks.add(mark);
    } else {
      return;
    }
    unawaited(prefs.setStringList(key, marks));
    _readingRevision.value++;
  }

  Set<String> get readingEvidence {
    _readingRevision.value;
    if (_device == null) return const {};
    final key = _activityKey;
    if (key == null) return const {};
    final marks = {...?_device?.getStringList(key)};
    if (!marks.contains('reset')) {
      // Legacy completion notices were emitted only by the two finish paths.
      for (final n
          in InAppNotifications.maybe?.entries ?? const <InAppNotice>[]) {
        if (n.kind == NoticeKind.story) marks.add('done:s:${n.subject}');
        if (n.kind == NoticeKind.comic) marks.add('done:c:${n.subject}');
      }
    }
    return marks;
  }

  /// Call when the Story Reader opens: time-of-day badges, plus a tally of
  /// which language the child actually reads in.
  void recordStoryOpened({String? storyId, bool comic = false}) {
    if (storyId != null) _markReading(storyId, comic, false);
    _recordReadingDay();

    final code = Get.locale?.languageCode;
    if (code != null) {
      languageReadCounts[code] = (languageReadCounts[code] ?? 0) + 1;
      _prefs.setString(_keyLanguageReadCounts, jsonEncode(languageReadCounts));
    }

    final hour = DateTime.now().hour;
    var changed = false;
    if (hour < 9 && !earlyBirdAchieved.value) {
      earlyBirdAchieved.value = true;
      changed = true;
    }
    if (hour >= 20 && !nightOwlAchieved.value) {
      nightOwlAchieved.value = true;
      changed = true;
    }
    if (changed) {
      _prefs.setBool(_keyEarlyBird, earlyBirdAchieved.value);
      _prefs.setBool(_keyNightOwl, nightOwlAchieved.value);
      _evaluateBadges();
    }
  }

  /// Adds a completed reader session to the all-time and today totals, and
  /// — when [storyId] is given — to that story's own running total, so the
  /// Family Dashboard can show reading time per story rather than only
  /// combined.
  void addReadingTime(
    Duration elapsed, {
    String? storyId,
    ReadingTimeKind? kind,
    bool countTowardToday = true,
  }) {
    final seconds = elapsed.inSeconds;
    // Guard against a bogus session (clock change, instant close).
    if (seconds <= 0 || seconds > 6 * 60 * 60) return;

    _rollDailyReadingIfNeeded();
    totalReadingSeconds.value += seconds;
    _prefs.setInt(_keyTotalReadingSeconds, totalReadingSeconds.value);
    if (countTowardToday) {
      todayReadingSeconds.value += seconds;
      _prefs.setInt(_keyDailyReadingSeconds, todayReadingSeconds.value);
      _prefs.setString(_keyDailyReadingDate, _todayKey());
    }

    if (storyId != null) {
      readingSecondsByStory[storyId] =
          (readingSecondsByStory[storyId] ?? 0) + seconds;
      _prefs.setString(
        _keyReadingSecondsByStory,
        jsonEncode(readingSecondsByStory),
      );
      final destination = kind == ReadingTimeKind.comic
          ? comicReadingSecondsByStory
          : storyReadingSecondsByStory;
      final destinationKey = kind == ReadingTimeKind.comic
          ? _keyComicReadingSecondsByStory
          : _keyStoryReadingSecondsByStory;
      destination[storyId] = (destination[storyId] ?? 0) + seconds;
      _prefs.setString(destinationKey, jsonEncode(destination));
    }
  }

  /// Cumulative reading seconds spent on [storyId] across the Story and
  /// Comic readers.
  int readingSecondsFor(String storyId) => readingSecondsByStory[storyId] ?? 0;

  int storyReadingSecondsFor(String storyId) =>
      storyReadingSecondsByStory[storyId] ?? 0;

  int comicReadingSecondsFor(String storyId) =>
      comicReadingSecondsByStory[storyId] ?? 0;

  /// 0-based scene to resume [storyId] at, or 0 if it isn't part-read.
  int readerPosition(String storyId) => readerPositions[storyId] ?? 0;

  /// The Shivagupta insertion expands old page 11 and inserts page 12.
  /// Keep each local profile's existing Vidyucchora resume at the same event.
  void _migrateVidyucchoraPositions() {
    final key = _profiles.scopedKey('progress_vidyucchora_sequence_v2');
    if (_prefs.getBool(key) == true) return;
    for (final positions in [readerPositions, comicPositions]) {
      final old = positions['vidyucchora'];
      if (old == null) continue;
      positions['vidyucchora'] = (old >= 11 ? old + 1 : old).clamp(0, 19);
    }
    if (readerPositions.containsKey('vidyucchora')) _persistReaderPositions();
    if (comicPositions.containsKey('vidyucchora')) _persistComicPositions();
    _prefs.setBool(key, true);
  }

  String get _keyChanakyaVersion =>
      _profiles.scopedKey('progress_chanakya_content_version');
  String get _keyChanakyaJournal =>
      _profiles.scopedKey('progress_chanakya_migration_v2');
  Future<void> _chanakyaMigration = Future<void>.value();

  /// A durable journal is saved before canonical positions are replaced.
  /// Replaying it after an interruption is idempotent. Scope and snapshots
  /// are captured so a profile switch cannot write into another child's keys.
  Future<void> _migrateChanakyaPositions() async {
    final versionKey = _keyChanakyaVersion;
    final journalKey = _keyChanakyaJournal;
    final readerKey = _keyReaderPositions;
    final comicKey = _keyComicPositions;
    if ((_prefs.getInt(versionKey) ?? 1) >= chanakyaContentVersion) return;
    final rawJournal = _prefs.getString(journalKey);
    final journal = rawJournal == null
        ? <String, dynamic>{
            'reader': Map<String, int>.from(readerPositions),
            'comic': Map<String, int>.from(comicPositions),
          }
        : jsonDecode(rawJournal) as Map<String, dynamic>;
    if (rawJournal == null) {
      for (final kind in ['reader', 'comic']) {
        final positions = journal[kind] as Map<String, int>;
        final old = positions['chanakya_muni'];
        if (old != null) {
          positions['chanakya_muni'] = chanakyaResumeIndex(
            old,
            comic: kind == 'comic',
          );
        }
      }
    }
    readerPositions.assignAll(Map<String, int>.from(journal['reader'] as Map));
    comicPositions.assignAll(Map<String, int>.from(journal['comic'] as Map));
    await TrackedPreferences.batch(() async {
      if (!await _prefs.setString(journalKey, jsonEncode(journal))) {
        throw StateError('Could not save Chanakya migration journal');
      }
      final writes = await Future.wait([
        _prefs.setString(readerKey, jsonEncode(journal['reader'])),
        _prefs.setString(comicKey, jsonEncode(journal['comic'])),
      ]);
      if (writes.any((ok) => !ok)) {
        throw StateError('Could not persist Chanakya resume positions');
      }
      if (!await _prefs.setInt(versionKey, chanakyaContentVersion)) {
        throw StateError('Could not persist Chanakya content version');
      }
      await _prefs.remove(journalKey);
    });
  }

  /// True when the child has started this story but not reached the end.
  bool hasResumePoint(String storyId) => readerPosition(storyId) > 0;

  /// Remembers the furthest scene reached. Only ever moves forward: flipping
  /// back to re-read an earlier scene shouldn't lose the child's place.
  void saveReaderPosition(String storyId, int pageIndex) {
    if (pageIndex <= 0) return;
    if (pageIndex <= readerPosition(storyId)) return;
    readerPositions[storyId] = pageIndex;
    _persistReaderPositions();
  }

  /// Called when the story is read through to the end, so the Home card goes
  /// back to offering a fresh read rather than a resume.
  Future<bool>? clearReaderPosition(String storyId) {
    if (readerPositions.remove(storyId) == null) return null;
    return _persistReaderPositions();
  }

  void finishStoryReading(String storyId) {
    _markReading(storyId, false, true);
    final commit = clearReaderPosition(storyId);
    _publishNotice(NoticeKind.story, storyId, commit ?? Future.value(true));
  }

  Future<bool> _persistReaderPositions() =>
      _prefs.setString(_keyReaderPositions, jsonEncode(readerPositions));

  /// 0-based panel to resume [storyId]'s Comic Reader at, or 0 if unstarted.
  int comicPosition(String storyId) => comicPositions[storyId] ?? 0;

  /// True when the child has started the comic but not reached the end.
  bool hasComicResumePoint(String storyId) => comicPosition(storyId) > 0;

  /// Remembers the furthest panel reached. Only ever moves forward, same as
  /// [saveReaderPosition].
  void saveComicPosition(String storyId, int panelIndex) {
    if (panelIndex <= 0) return;
    if (panelIndex <= comicPosition(storyId)) return;
    comicPositions[storyId] = panelIndex;
    _persistComicPositions();
  }

  /// Called when the comic is read through to the end, so the Home card goes
  /// back to offering a fresh read again rather than a stale resume.
  void clearComicPosition(String storyId) {
    if (comicPositions.remove(storyId) == null) return;
    _persistComicPositions();
  }

  /// Records a comic being read to the end: the running completion tally
  /// (First Comic, Comic Fan) and the language it was finished in (Comic
  /// Explorer, earned once a comic is done in English, Hindi and Kannada).
  Future<void>? recordComicCompleted({String? storyId}) {
    if (storyId != null) _markReading(storyId, true, true);
    comicsCompleted.value += 1;
    final commit = _prefs.setInt(_keyComicsCompleted, comicsCompleted.value);
    if (storyId != null) _publishNotice(NoticeKind.comic, storyId, commit);

    final code = Get.locale?.languageCode;
    if (code != null && comicLanguagesCompleted.add(code)) {
      _prefs.setStringList(
        _keyComicLanguagesCompleted,
        comicLanguagesCompleted.toList(),
      );
    }
    return _evaluateBadges() ?? _badgePresentation;
  }

  /// One comic page turned. Called on every page change in the Comic Reader,
  /// including backwards flips and re-reads — Page Turner rewards time spent
  /// in the comic, not how far through it the child got.
  void recordComicPageTurned() {
    comicPagesTurned.value += 1;
    _prefs.setInt(_keyComicPagesTurned, comicPagesTurned.value);
    _evaluateBadges();
  }

  void _persistComicPositions() =>
      _prefs.setString(_keyComicPositions, jsonEncode(comicPositions));

  /// The child tapped a glossary term. Ids are kept unique and in tap order.
  void recordWordLearned(String termId) {
    if (wordsLearned.contains(termId)) return;
    wordsLearned.add(termId);
    _prefs.setStringList(_keyWordsLearned, wordsLearned.toList());
  }

  /// Export the complete, explicitly whitelisted progress state used by
  /// Balnadu's backup format. Local avatar-photo paths are deliberately
  /// omitted because they are device-specific files.
  Map<String, dynamic> exportBackupData() => {
    'childName': childName.value,
    'avatarId': avatarId.value,
    'avatarMode': avatarMode.name,
    'lastCelebratedAvatarStage': lastCelebratedAvatarStage.value,
    'quizResults': _results.values.map((result) => result.toJson()).toList(),
    'currentStreak': currentStreak.value,
    'longestStreak': longestStreak.value,
    'lastOpenedAt': _lastOpenedDate?.toIso8601String(),
    'earnedBadges': earnedBadgeIds.toList()..sort(),
    'badgeEarnedAt': Map<String, String>.from(badgeEarnedAt),
    'pinnedBadges': pinnedBadgeIds.toList(),
    'perfectScoreCount': perfectScoreCount.value,
    'languagesCompleted': languagesCompleted.toList()..sort(),
    'comicLanguagesCompleted': comicLanguagesCompleted.toList()..sort(),
    'comicsCompleted': comicsCompleted.value,
    'comicPagesTurned': comicPagesTurned.value,
    'earlyBirdAchieved': earlyBirdAchieved.value,
    'nightOwlAchieved': nightOwlAchieved.value,
    'totalReadingSeconds': totalReadingSeconds.value,
    'todayReadingSeconds': todayReadingSeconds.value,
    'dailyReadingDate': _dailyReadingDate,
    'languageReadCounts': Map<String, int>.from(languageReadCounts),
    'wordsLearned': wordsLearned.toList(),
    'chanakyaContentVersion': chanakyaContentVersion,
    'readerPositions': Map<String, int>.from(readerPositions),
    'comicPositions': Map<String, int>.from(comicPositions),
    'readingSecondsByStory': Map<String, int>.from(readingSecondsByStory),
    'storyReadingSecondsByStory': Map<String, int>.from(
      storyReadingSecondsByStory,
    ),
    'comicReadingSecondsByStory': Map<String, int>.from(
      comicReadingSecondsByStory,
    ),
    'openedDates': openedDates.toList()..sort(),
    'readingDates': readingDates.toList()..sort(),
  };

  /// Replaces progress with an already validated backup snapshot.
  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    final results = (data['quizResults'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(StoryProgress.fromJson)
        .toList();
    final name = data['childName'] as String;
    final restoredAvatar = AvatarFamily.fromId(data['avatarId'] as String).name;
    final restoredMode = data['avatarMode'] as String? ?? 'family';
    childName.value = name;
    avatarId.value = restoredAvatar;
    pendingEvolutionFrom.value = -1;
    _prefs.remove(_keyEvolutionPendingFrom);
    if (restoredMode == 'family' && avatarPhotoPath.value.isNotEmpty) {
      _clearAvatarPhoto();
    }
    _results.assignAll({for (final result in results) result.storyId: result});
    currentStreak.value = data['currentStreak'] as int;
    longestStreak.value = data['longestStreak'] as int;
    _lastOpenedDate = (data['lastOpenedAt'] as String?) == null
        ? null
        : DateTime.parse(data['lastOpenedAt'] as String);
    earnedBadgeIds.assignAll((data['earnedBadges'] as List).cast<String>());
    badgeEarnedAt.assignAll(
      (data['badgeEarnedAt'] as Map<String, dynamic>).cast<String, String>(),
    );
    pinnedBadgeIds.assignAll((data['pinnedBadges'] as List).cast<String>());
    perfectScoreCount.value = data['perfectScoreCount'] as int;
    languagesCompleted.assignAll(
      (data['languagesCompleted'] as List).cast<String>(),
    );
    comicLanguagesCompleted.assignAll(
      (data['comicLanguagesCompleted'] as List).cast<String>(),
    );
    comicsCompleted.value = data['comicsCompleted'] as int;
    comicPagesTurned.value = data['comicPagesTurned'] as int;
    earlyBirdAchieved.value = data['earlyBirdAchieved'] as bool;
    nightOwlAchieved.value = data['nightOwlAchieved'] as bool;
    totalReadingSeconds.value = data['totalReadingSeconds'] as int;
    todayReadingSeconds.value = data['todayReadingSeconds'] as int;
    _dailyReadingDate = data['dailyReadingDate'] as String?;
    languageReadCounts.assignAll(
      (data['languageReadCounts'] as Map<String, dynamic>).cast<String, int>(),
    );
    wordsLearned.assignAll((data['wordsLearned'] as List).cast<String>());
    readerPositions.assignAll(
      (data['readerPositions'] as Map<String, dynamic>).cast<String, int>(),
    );
    comicPositions.assignAll(
      (data['comicPositions'] as Map<String, dynamic>).cast<String, int>(),
    );
    await _prefs.remove(_keyChanakyaJournal);
    await _prefs.setInt(
      _keyChanakyaVersion,
      data['chanakyaContentVersion'] as int? ?? 1,
    );
    _chanakyaMigration = _migrateChanakyaPositions();
    await _chanakyaMigration;
    readingSecondsByStory.assignAll(
      (data['readingSecondsByStory'] as Map<String, dynamic>)
          .cast<String, int>(),
    );
    storyReadingSecondsByStory.assignAll(
      (data['storyReadingSecondsByStory'] as Map<String, dynamic>)
          .cast<String, int>(),
    );
    comicReadingSecondsByStory.assignAll(
      (data['comicReadingSecondsByStory'] as Map<String, dynamic>)
          .cast<String, int>(),
    );
    openedDates.assignAll((data['openedDates'] as List).cast<String>());
    readingDates.assignAll((data['readingDates'] as List).cast<String>());
    justHitNewStreakDay.value = false;
    lastCelebratedAvatarStage.value =
        (data['lastCelebratedAvatarStage'] as int? ?? avatarStage.index).clamp(
          0,
          avatarStage.index,
        );

    await Future.wait([
      _prefs.setString(_keyChildName, name),
      _prefs.setString(_keyAvatarId, restoredAvatar),
      _prefs.setInt(_keyEvolutionCelebrated, lastCelebratedAvatarStage.value),
      _prefs.setString(
        _keyResults,
        jsonEncode(results.map((result) => result.toJson()).toList()),
      ),
      _prefs.setInt(_keyCurrentStreak, currentStreak.value),
      _prefs.setInt(_keyLongestStreak, longestStreak.value),
      _persistNullableString(
        _keyLastOpenedDate,
        _lastOpenedDate?.toIso8601String(),
      ),
      _prefs.setStringList(_keyEarnedBadges, earnedBadgeIds.toList()),
      _prefs.setString(_keyBadgeEarnedAt, jsonEncode(badgeEarnedAt)),
      _prefs.setStringList(_keyPinnedBadges, pinnedBadgeIds.toList()),
      _prefs.setInt(_keyPerfectScoreCount, perfectScoreCount.value),
      _prefs.setStringList(_keyLanguagesCompleted, languagesCompleted.toList()),
      _prefs.setStringList(
        _keyComicLanguagesCompleted,
        comicLanguagesCompleted.toList(),
      ),
      _prefs.setInt(_keyComicsCompleted, comicsCompleted.value),
      _prefs.setInt(_keyComicPagesTurned, comicPagesTurned.value),
      _prefs.setBool(_keyEarlyBird, earlyBirdAchieved.value),
      _prefs.setBool(_keyNightOwl, nightOwlAchieved.value),
      _prefs.setInt(_keyTotalReadingSeconds, totalReadingSeconds.value),
      _prefs.setInt(_keyDailyReadingSeconds, todayReadingSeconds.value),
      _persistNullableString(_keyDailyReadingDate, _dailyReadingDate),
      _prefs.setString(_keyLanguageReadCounts, jsonEncode(languageReadCounts)),
      _prefs.setStringList(_keyWordsLearned, wordsLearned.toList()),
      _prefs.setString(_keyReaderPositions, jsonEncode(readerPositions)),
      _prefs.setString(_keyComicPositions, jsonEncode(comicPositions)),
      _prefs.setString(
        _keyReadingSecondsByStory,
        jsonEncode(readingSecondsByStory),
      ),
      _prefs.setString(
        _keyStoryReadingSecondsByStory,
        jsonEncode(storyReadingSecondsByStory),
      ),
      _prefs.setString(
        _keyComicReadingSecondsByStory,
        jsonEncode(comicReadingSecondsByStory),
      ),
      _prefs.setStringList(_keyOpenedDates, openedDates.toList()),
      _prefs.setStringList(_keyReadingDates, readingDates.toList()),
    ]);
    await _profiles.updateActiveProfile(name: name, avatarId: restoredAvatar);
  }

  Future<void> _persistNullableString(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);

  /// Reloads observables after another data-management operation changes the
  /// active profile's persisted progress.
  Future<void> reloadFromStorage() async {
    _load();
    await _chanakyaMigration;
  }

  /// Locale code the child has opened the reader in most, or null if never.
  String? get mostReadLanguage {
    if (languageReadCounts.isEmpty) return null;
    return languageReadCounts.entries
        .reduce((a, b) => b.value > a.value ? b : a)
        .key;
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// Today's reading total resets when the calendar day turns over.
  void _rollDailyReadingIfNeeded() {
    final today = _todayKey();
    if (_dailyReadingDate != today) {
      _dailyReadingDate = today;
      todayReadingSeconds.value = 0;
    }
  }

  // An imported history can already fill the legacy backup format. Offer
  // practice instead of writing an eleventh entry or discarding a record.
  bool canSaveQuiz(String storyId, String key) {
    final variants = _results[storyId]?.quizVariants;
    return variants == null ||
        variants.length < maxQuizHistories ||
        variants.containsKey(key);
  }

  void recordQuizResult({
    required String storyId,
    required String storyTitle,
    required int score,
    required int total,
    String? quizId,
    Map<String, QuizAnswer> answers = const {},
  }) {
    final previousStage = avatarStage;
    final previous = _results[storyId];
    final variants = {...?previous?.quizVariants};
    final attemptIsPerfect = score == total;
    final hadPerfect =
        previous != null &&
        (previous.score == previous.total ||
            variants.values.any((result) => result.bestScore == result.total));
    var notify = previous == null;
    if (quizId != null || variants.isNotEmpty) {
      if (previous != null && variants.isEmpty) {
        variants[classicQuizHistoryKey] = QuizVariantProgress(
          latestScore: previous.score,
          bestScore: previous.score,
          total: previous.total,
          answers: const {},
        );
      }
      final key = quizId ?? classicQuizHistoryKey;
      var old = variants[key];
      if (quizId == null && old != null && old.total != total) {
        variants['${classicQuizHistoryKey}_${old.total}'] = old;
        old = variants.remove('${classicQuizHistoryKey}_$total');
      }
      if (old != null && old.total != total) {
        throw StateError(
          'A changed quiz total requires a distinct history key',
        );
      }
      final oldBest = old?.bestScore ?? 0;
      variants[key] = QuizVariantProgress(
        latestScore: score,
        bestScore: score > oldBest ? score : oldBest,
        total: total,
        answers: answers,
      );
      final best = bestQuizContribution(variants.values)!;
      score = best.bestScore;
      total = best.total;
      final mode = quizHistoryKeys(storyId, QuizVariant.comic).contains(quizId)
          ? QuizVariant.comic
          : QuizVariant.story;
      final previousKeys = previous?.quizVariants.keys ?? const <String>[];
      notify =
          old == null &&
          !quizHistoryKeys(storyId, mode).any(previousKeys.contains) &&
          (mode == QuizVariant.comic ||
              !variants.containsKey(classicQuizHistoryKey));
    }
    _results[storyId] = StoryProgress(
      storyId: storyId,
      storyTitle: storyTitle,
      quizVariants: variants,
      score: score,
      total: total,
      stars: starsForScore(score, total),
      completedAt: DateTime.now(),
    );
    if (attemptIsPerfect && (variants.isEmpty || !hadPerfect)) {
      perfectScoreCount.value++;
    }
    final code = Get.locale?.languageCode;
    if (code != null) languagesCompleted.add(code);

    final commit = _prefs.setString(
      _keyResults,
      jsonEncode(_results.values.map((r) => r.toJson()).toList()),
    );
    _prefs.setInt(_keyPerfectScoreCount, perfectScoreCount.value);
    _prefs.setStringList(_keyLanguagesCompleted, languagesCompleted.toList());
    if (notify) {
      final kind = quizHistoryKeys(storyId, QuizVariant.comic).contains(quizId)
          ? NoticeKind.quizComic
          : NoticeKind.quizStory;
      _publishNotice(kind, storyId, commit);
    }

    _evaluateBadges();
    final nextStage = avatarStage;
    if (nextStage.index > previousStage.index &&
        nextStage.index > lastCelebratedAvatarStage.value) {
      pendingEvolutionFrom.value = previousStage.index;
      final pending = _prefs.setInt(
        _keyEvolutionPendingFrom,
        previousStage.index,
      );
      _publishNotice(
        NoticeKind.avatar,
        nextStage.name,
        Future.wait([
          commit,
          pending,
        ]).then((saved) => saved.every((value) => value)),
      );
    }
  }

  void _publishNotice(NoticeKind kind, String subject, Future<bool> commit) {
    final inbox = InAppNotifications.maybe;
    if (inbox != null) {
      unawaited(inbox.publishAfter(inbox.prepare(kind, subject), commit));
    }
  }

  Future<void> resetProgress() {
    final parent = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>()
        : null;
    final current = parent?.captureTarget();
    return LocalMutationLock.run(() async {
      parent?.requireAuthorization(destructive: true);
      if (current != null && !current()) {
        throw StateError('Reset target changed');
      }
      await TrackedPreferences.batch(_resetProgress);
    });
  }

  Future<void> _resetProgress() async {
    final key = _activityKey;
    if (key != null) {
      unawaited(_device?.setStringList(key, ['reset']));
      _readingRevision.value++;
    }
    _results.clear();
    currentStreak.value = 0;
    longestStreak.value = 0;
    _lastOpenedDate = null;
    earnedBadgeIds.clear();
    pinnedBadgeIds.clear();
    perfectScoreCount.value = 0;
    languagesCompleted.clear();
    comicLanguagesCompleted.clear();
    comicsCompleted.value = 0;
    comicPagesTurned.value = 0;
    earlyBirdAchieved.value = false;
    nightOwlAchieved.value = false;
    // A reset clears a child's learning history, not the local profile used
    // to recognise them in the family switcher.
    totalReadingSeconds.value = 0;
    todayReadingSeconds.value = 0;
    _dailyReadingDate = null;
    languageReadCounts.clear();
    wordsLearned.clear();
    readerPositions.clear();
    comicPositions.clear();
    readingSecondsByStory.clear();
    storyReadingSecondsByStory.clear();
    comicReadingSecondsByStory.clear();
    openedDates.clear();
    badgeEarnedAt.clear();
    readingDates.clear();
    justHitNewStreakDay.value = false;
    lastCelebratedAvatarStage.value = 0;
    pendingEvolutionFrom.value = -1;
    if (avatarMode == AvatarMode.family && !isAvatarUnlocked(avatarFamily)) {
      avatarId.value = AvatarFamily.cat.name;
      await _prefs.setString(_keyAvatarId, avatarId.value);
      await _profiles.updateActiveProfile(avatarId: avatarId.value);
    }

    await Future.wait([
      _prefs.remove(_keyResults),
      _prefs.remove(_keyCurrentStreak),
      _prefs.remove(_keyLongestStreak),
      _prefs.remove(_keyLastOpenedDate),
      _prefs.remove(_keyEarnedBadges),
      _prefs.remove(_keyPinnedBadges),
      _prefs.remove(_keyPerfectScoreCount),
      _prefs.remove(_keyLanguagesCompleted),
      _prefs.remove(_keyComicLanguagesCompleted),
      _prefs.remove(_keyComicsCompleted),
      _prefs.remove(_keyComicPagesTurned),
      _prefs.remove(_keyEarlyBird),
      _prefs.remove(_keyNightOwl),
      _prefs.remove(_keyTotalReadingSeconds),
      _prefs.remove(_keyDailyReadingSeconds),
      _prefs.remove(_keyDailyReadingDate),
      _prefs.remove(_keyLanguageReadCounts),
      _prefs.remove(_keyWordsLearned),
      _prefs.remove(_keyReaderPositions),
      _prefs.remove(_keyComicPositions),
      _prefs.remove(_keyReadingSecondsByStory),
      _prefs.remove(_keyStoryReadingSecondsByStory),
      _prefs.remove(_keyComicReadingSecondsByStory),
      _prefs.remove(_keyOpenedDates),
      _prefs.remove(_keyBadgeEarnedAt),
      _prefs.remove(_keyReadingDates),
      _prefs.remove(_keyEvolutionCelebrated),
      _prefs.remove(_keyEvolutionPendingFrom),
    ]);
  }

  void _load() {
    _results.clear();
    childName.value = '';
    avatarId.value = 'cat';
    avatarPhotoPath.value = '';
    pendingEvolutionFrom.value = -1;
    currentStreak.value = 0;
    longestStreak.value = 0;
    _lastOpenedDate = null;
    earnedBadgeIds.clear();
    pinnedBadgeIds.clear();
    perfectScoreCount.value = 0;
    languagesCompleted.clear();
    comicLanguagesCompleted.clear();
    comicsCompleted.value = 0;
    comicPagesTurned.value = 0;
    earlyBirdAchieved.value = false;
    nightOwlAchieved.value = false;
    totalReadingSeconds.value = 0;
    todayReadingSeconds.value = 0;
    _dailyReadingDate = null;
    languageReadCounts.clear();
    wordsLearned.clear();
    readerPositions.clear();
    comicPositions.clear();
    readingSecondsByStory.clear();
    storyReadingSecondsByStory.clear();
    comicReadingSecondsByStory.clear();
    openedDates.clear();
    badgeEarnedAt.clear();
    readingDates.clear();

    final rawResults = _prefs.getString(_keyResults);
    if (rawResults != null) {
      final list = (jsonDecode(rawResults) as List).map(
        (e) => StoryProgress.fromJson(e as Map<String, dynamic>),
      );
      for (final r in list) {
        _results[r.storyId] = r;
      }
    }
    childName.value =
        _prefs.getString(_keyChildName) ?? _profiles.activeProfile.name;
    final savedAvatar =
        _prefs.getString(_keyAvatarId) ?? _profiles.activeProfile.avatarId;
    // A raw generic preset can collide with a new family ID (e.g. lotus).
    // Trust the already-migrated profile registry in that case.
    final legacyCollision = const {
      'lotus',
      'tree',
      'sun',
      'moon',
      'book',
      'lamp',
      'mountain',
      'star',
    };
    avatarId.value = AvatarFamily.fromId(
      legacyCollision.contains(savedAvatar) &&
              _profiles.activeProfile.avatarId != savedAvatar
          ? _profiles.activeProfile.avatarId
          : savedAvatar,
    ).name;
    _prefs.setString(_keyAvatarId, avatarId.value);
    final savedCelebration = _prefs.getInt(_keyEvolutionCelebrated);
    lastCelebratedAvatarStage.value = savedCelebration ?? avatarStage.index;
    if (savedCelebration == null) {
      _prefs.setInt(_keyEvolutionCelebrated, lastCelebratedAvatarStage.value);
    }
    pendingEvolutionFrom.value = _prefs.getInt(_keyEvolutionPendingFrom) ?? -1;
    // Only trust the stored photo if the file is still there; app data can be
    // cleared underneath us, and a dangling path would show a broken avatar.
    final storedPhoto =
        _prefs.getString(_keyAvatarPhotoPath) ??
        _profiles.activeProfile.avatarPhotoPath;
    if (storedPhoto.isNotEmpty && File(storedPhoto).existsSync()) {
      avatarPhotoPath.value = storedPhoto;
    } else if (storedPhoto.isNotEmpty) {
      _prefs.remove(_keyAvatarPhotoPath);
    }
    currentStreak.value = _prefs.getInt(_keyCurrentStreak) ?? 0;
    longestStreak.value = _prefs.getInt(_keyLongestStreak) ?? 0;
    final lastOpened = _prefs.getString(_keyLastOpenedDate);
    if (lastOpened != null) _lastOpenedDate = DateTime.parse(lastOpened);
    earnedBadgeIds.addAll(_prefs.getStringList(_keyEarnedBadges) ?? []);
    final knownBadgeIds = allBadges.map((badge) => badge.id).toSet();
    for (final id
        in _prefs.getStringList(_keyPinnedBadges) ?? const <String>[]) {
      if (pinnedBadgeIds.length >= maxPinnedBadges) break;
      if (knownBadgeIds.contains(id) &&
          earnedBadgeIds.contains(id) &&
          !pinnedBadgeIds.contains(id)) {
        pinnedBadgeIds.add(id);
      }
    }
    perfectScoreCount.value = _prefs.getInt(_keyPerfectScoreCount) ?? 0;
    languagesCompleted.addAll(
      _prefs.getStringList(_keyLanguagesCompleted) ?? [],
    );
    comicLanguagesCompleted.addAll(
      _prefs.getStringList(_keyComicLanguagesCompleted) ?? [],
    );
    comicsCompleted.value = _prefs.getInt(_keyComicsCompleted) ?? 0;
    comicPagesTurned.value = _prefs.getInt(_keyComicPagesTurned) ?? 0;
    earlyBirdAchieved.value = _prefs.getBool(_keyEarlyBird) ?? false;
    nightOwlAchieved.value = _prefs.getBool(_keyNightOwl) ?? false;

    totalReadingSeconds.value = _prefs.getInt(_keyTotalReadingSeconds) ?? 0;
    _dailyReadingDate = _prefs.getString(_keyDailyReadingDate);
    // Only carry today's total forward if it *is* still today.
    todayReadingSeconds.value = _dailyReadingDate == _todayKey()
        ? (_prefs.getInt(_keyDailyReadingSeconds) ?? 0)
        : 0;
    _loadReadingCheckpoint();
    final rawCounts = _prefs.getString(_keyLanguageReadCounts);
    if (rawCounts != null) {
      languageReadCounts.addAll(
        (jsonDecode(rawCounts) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    wordsLearned.addAll(_prefs.getStringList(_keyWordsLearned) ?? []);
    final rawPositions = _prefs.getString(_keyReaderPositions);
    if (rawPositions != null) {
      readerPositions.addAll(
        (jsonDecode(rawPositions) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    final rawComicPositions = _prefs.getString(_keyComicPositions);
    if (rawComicPositions != null) {
      comicPositions.addAll(
        (jsonDecode(rawComicPositions) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    final rawReadingByStory = _prefs.getString(_keyReadingSecondsByStory);
    _migrateVidyucchoraPositions();
    _chanakyaMigration = _migrateChanakyaPositions();
    if (rawReadingByStory != null) {
      readingSecondsByStory.addAll(
        (jsonDecode(rawReadingByStory) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    final rawStoryReadingByStory = _prefs.getString(
      _keyStoryReadingSecondsByStory,
    );
    if (rawStoryReadingByStory != null) {
      storyReadingSecondsByStory.addAll(
        (jsonDecode(rawStoryReadingByStory) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    final rawComicReadingByStory = _prefs.getString(
      _keyComicReadingSecondsByStory,
    );
    if (rawComicReadingByStory != null) {
      comicReadingSecondsByStory.addAll(
        (jsonDecode(rawComicReadingByStory) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
    }
    openedDates.addAll(_prefs.getStringList(_keyOpenedDates) ?? []);
    readingDates.addAll(_prefs.getStringList(_keyReadingDates) ?? []);
    final rawBadgeEarnedAt = _prefs.getString(_keyBadgeEarnedAt);
    if (rawBadgeEarnedAt != null) {
      badgeEarnedAt.addAll(
        (jsonDecode(rawBadgeEarnedAt) as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as String),
        ),
      );
    }

    // Safety net: recompute silently in case criteria differ from what was
    // last persisted (e.g. after an app update) — never celebrates on load.
    _evaluateBadges(celebrate: false);
  }

  bool _isEarned(String id) => switch (id) {
    'first_story' => _results.isNotEmpty,
    'perfect_score' => _results.values.any((r) => r.meetsQuizPercent(100)),
    'streak_3' => longestStreak.value >= 3,
    'streak_7' => longestStreak.value >= 7,
    'quiz_master' => perfectScoreCount.value >= 3,
    'polyglot' => languagesCompleted.length >= 3,
    'first_comic' => comicsCompleted.value >= 1,
    'page_turner' => comicPagesTurned.value >= 25,
    'comic_fan' => comicsCompleted.value >= 3,
    'comic_explorer' => comicLanguagesCompleted.length >= 3,
    'early_bird' => earlyBirdAchieved.value,
    'night_owl' => nightOwlAchieved.value,
    _ => false,
  };

  Future<void>? _badgePresentation;

  Future<void>? _evaluateBadges({bool celebrate = true}) {
    final newlyEarned = <String>[];
    final nowIso = DateTime.now().toIso8601String();
    for (final def in allBadges) {
      if (!earnedBadgeIds.contains(def.id) && _isEarned(def.id)) {
        earnedBadgeIds.add(def.id);
        badgeEarnedAt[def.id] = nowIso;
        newlyEarned.add(def.id);
      }
    }
    if (newlyEarned.isEmpty) return null;

    final earned = _prefs.setStringList(
      _keyEarnedBadges,
      earnedBadgeIds.toList(),
    );
    final times = _prefs.setString(
      _keyBadgeEarnedAt,
      jsonEncode(badgeEarnedAt),
    );
    final inbox = celebrate ? InAppNotifications.maybe : null;
    PreparedNotice? banner;
    Future<void>? savedBanner;
    if (inbox != null) {
      final commit = Future.wait([
        earned,
        times,
      ]).then((saved) => saved.every((value) => value));
      for (final id in newlyEarned) {
        final item = inbox.prepare(NoticeKind.badge, id);
        final saving = inbox.publishAfter(item, commit);
        if (newlyEarned.length == 1 && item != null) {
          banner = item;
          savedBanner = saving;
        }
      }
    }

    if (!celebrate || Get.context == null) return null;
    final owner = (
      profileId: _profiles.activeProfileId.value,
      accountId: Get.isRegistered<AuthService>()
          ? Get.find<AuthService>().account.value?.uid
          : null,
    );
    final pending = _badgePresentation;
    late final Future<void> presentation;
    presentation = _presentBadgesAfter(pending, owner, newlyEarned)
        .whenComplete(() {
          if (identical(_badgePresentation, presentation)) {
            _badgePresentation = null;
          }
        });
    _badgePresentation = presentation;
    final reminder = banner;
    final history = savedBanner;
    if (inbox != null && reminder != null && history != null) {
      final origin = inbox.contextStamp;
      unawaited(
        presentation.then((_) async {
          await history;
          if (inbox.contextStamp == origin) inbox.offerBanner(reminder);
        }),
      );
    }
    return presentation;
  }

  /// Different commits can earn rewards while an earlier dialog is still open.
  Future<void> _presentBadgesAfter(
    Future<void>? pending,
    ({String profileId, String? accountId}) owner,
    List<String> ids,
  ) async {
    // Start after the current synchronous progress transaction has finished.
    await pending;
    bool isCurrent() =>
        !isClosed &&
        _profiles.activeProfileId.value == owner.profileId &&
        (Get.isRegistered<AuthService>()
                ? Get.find<AuthService>().account.value?.uid
                : null) ==
            owner.accountId;
    for (final id in ids) {
      if (!isCurrent()) return;
      final def = allBadges.firstWhere((b) => b.id == id);
      try {
        if (Get.isRegistered<LocalNotificationService>()) {
          await Get.find<LocalNotificationService>().notifyBadgeUnlocked(
            def.titleKey.tr,
          );
        }
      } catch (error) {
        if (kDebugMode) debugPrint('Could not deliver badge alert: $error');
      }
      if (!isCurrent()) return;
      await showBadgeUnlockedDialog(def);
    }
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }
}
