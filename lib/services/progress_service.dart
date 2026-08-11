import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/badges.dart';
import '../models/story_progress.dart';
import '../widgets/badge_unlock_dialog.dart';

/// Tracks everything about a child's progress: quiz history, points,
/// reading streak, badges, and profile identity (name/avatar). Backed by
/// SharedPreferences so it survives an app restart.
class ProgressService extends GetxService {
  static const _keyResults = 'progress_results';
  static const _keyChildName = 'progress_child_name';
  static const _keyAvatarId = 'progress_avatar_id';
  static const _keyCurrentStreak = 'progress_current_streak';
  static const _keyLongestStreak = 'progress_longest_streak';
  static const _keyLastOpenedDate = 'progress_last_opened_date';
  static const _keyEarnedBadges = 'progress_earned_badges';
  static const _keyPerfectScoreCount = 'progress_perfect_score_count';
  static const _keyLanguagesCompleted = 'progress_languages_completed';
  static const _keyEarlyBird = 'progress_early_bird';
  static const _keyNightOwl = 'progress_night_owl';
  static const _keyTotalReadingSeconds = 'progress_total_reading_seconds';
  static const _keyDailyReadingSeconds = 'progress_daily_reading_seconds';
  static const _keyDailyReadingDate = 'progress_daily_reading_date';
  static const _keyLanguageReadCounts = 'progress_language_read_counts';
  static const _keyWordsLearned = 'progress_words_learned';
  static const _keyReaderPositions = 'progress_reader_positions';
  static const _keyComicsCompleted = 'progress_comics_completed';
  static const _keyComicLanguages = 'progress_comic_languages';
  static const _keyBestComicSession = 'progress_best_comic_session';
  static const _keyAvatarPhotoPath = 'progress_avatar_photo_path';
  static const _keyComicPositions = 'progress_comic_positions';

  late SharedPreferences _prefs;

  final RxMap<String, StoryProgress> _results = <String, StoryProgress>{}.obs;
  final RxString childName = ''.obs; // empty => use the translated default
  final RxString avatarId = 'lion'.obs;
  final RxInt currentStreak = 0.obs;
  final RxInt longestStreak = 0.obs;
  final RxSet<String> earnedBadgeIds = <String>{}.obs;
  final RxInt perfectScoreCount = 0.obs;
  final RxSet<String> languagesCompleted = <String>{}.obs;
  final RxBool earlyBirdAchieved = false.obs;
  final RxBool nightOwlAchieved = false.obs;

  /// Cumulative time spent inside the Story Reader, all-time and for today.
  final RxInt totalReadingSeconds = 0.obs;
  final RxInt todayReadingSeconds = 0.obs;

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

  /// Story ids whose comic has been read all the way through. A set, not a
  /// counter, so re-reading the same comic doesn't inflate "comics finished".
  final RxSet<String> comicsCompleted = <String>{}.obs;

  /// Locale codes a comic has been *finished* in. Comics ship English-only
  /// today, so this only ever holds 'en' for now; it fills out on its own
  /// once Hindi and Kannada comic text lands, without any change here.
  final RxSet<String> comicLanguagesCompleted = <String>{}.obs;

  /// Most comic pages read in one sitting, all-time. Drives Page Turner.
  final RxInt bestComicPagesInSession = 0.obs;

  /// Distinct pages seen since the Comic Reader was last opened. Held in
  /// memory only — a "session" ends when the reader closes.
  final Set<int> _comicSessionPages = {};

  /// Absolute path to a photo the child picked from their gallery, or empty
  /// when they're using one of the preset avatars. Takes precedence over
  /// [avatarId] wherever the avatar is drawn.
  final RxString avatarPhotoPath = ''.obs;

  String? _dailyReadingDate;

  /// Set to true by [recordAppOpened] the moment a *new* streak day lands;
  /// the Home tab shows a toast for it, then consumes (resets) the flag.
  final RxBool justHitNewStreakDay = false.obs;

  DateTime? _lastOpenedDate;

  Future<ProgressService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _load();
    return this;
  }

  List<StoryProgress> get all =>
      _results.values.toList()
        ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

  int get totalPoints => _results.values.fold(0, (sum, r) => sum + r.score);
  int get storiesCompleted => _results.length;

  /// Beginner Seeker → Story Explorer → Wisdom Keeper, by stories completed.
  String get levelTitleKey {
    if (storiesCompleted >= 3) return 'level_wisdom_keeper';
    if (storiesCompleted >= 1) return 'level_story_explorer';
    return 'level_beginner_seeker';
  }

  String get displayName => childName.value.trim().isEmpty
      ? 'default_child_name'.tr
      : childName.value;

  void setChildName(String name) {
    childName.value = name.trim();
    _prefs.setString(_keyChildName, childName.value);
  }

  /// Picks one of the preset avatars, clearing any uploaded photo — the two
  /// are alternatives, and leaving a stale photo behind would keep
  /// overriding the preset the child just chose.
  void setAvatar(String id) {
    avatarId.value = id;
    _prefs.setString(_keyAvatarId, id);
    if (avatarPhotoPath.value.isNotEmpty) clearAvatarPhoto();
  }

  /// Uses a photo from the gallery as the profile picture. [path] must point
  /// at a file the app owns (copied into its own documents directory), not
  /// the picker's temporary cache, which the OS is free to purge.
  void setAvatarPhoto(String path) {
    avatarPhotoPath.value = path;
    _prefs.setString(_keyAvatarPhotoPath, path);
  }

  /// Drops back to the preset avatar, deleting the stored copy so a discarded
  /// photo doesn't sit in app storage forever.
  void clearAvatarPhoto() {
    final old = avatarPhotoPath.value;
    avatarPhotoPath.value = '';
    _prefs.remove(_keyAvatarPhotoPath);
    if (old.isEmpty) return;
    try {
      final file = File(old);
      if (file.existsSync()) file.deleteSync();
    } catch (e) {
      // Losing the old file is not worth failing the avatar change over.
      debugPrint('Could not delete previous avatar photo: $e');
    }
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

    _evaluateBadges();
  }

  /// Call when the Story Reader opens: time-of-day badges, plus a tally of
  /// which language the child actually reads in.
  void recordStoryOpened() {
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

  /// Adds a completed reader session to the all-time and today totals.
  void addReadingTime(Duration elapsed) {
    final seconds = elapsed.inSeconds;
    // Guard against a bogus session (clock change, instant close).
    if (seconds <= 0 || seconds > 6 * 60 * 60) return;

    _rollDailyReadingIfNeeded();
    totalReadingSeconds.value += seconds;
    todayReadingSeconds.value += seconds;

    _prefs.setInt(_keyTotalReadingSeconds, totalReadingSeconds.value);
    _prefs.setInt(_keyDailyReadingSeconds, todayReadingSeconds.value);
    _prefs.setString(_keyDailyReadingDate, _todayKey());
  }

  /// 0-based scene to resume [storyId] at, or 0 if it isn't part-read.
  int readerPosition(String storyId) => readerPositions[storyId] ?? 0;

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
  void clearReaderPosition(String storyId) {
    if (readerPositions.remove(storyId) == null) return;
    _persistReaderPositions();
  }

  void _persistReaderPositions() =>
      _prefs.setString(_keyReaderPositions, jsonEncode(readerPositions));

  /// 0-based page to resume [storyId]'s Comic Reader at, or 0 if unstarted.
  int comicPosition(String storyId) => comicPositions[storyId] ?? 0;

  /// True when the child has started the comic but not reached the end.
  bool hasComicResumePoint(String storyId) => comicPosition(storyId) > 0;

  /// Remembers the furthest page reached. Only ever moves forward, same as
  /// [saveReaderPosition].
  void saveComicPosition(String storyId, int pageIndex) {
    if (pageIndex <= 0) return;
    if (pageIndex <= comicPosition(storyId)) return;
    comicPositions[storyId] = pageIndex;
    _persistComicPositions();
  }

  /// Called when the comic is read through to the end, so the Home card goes
  /// back to offering a fresh read again rather than a stale resume.
  void clearComicPosition(String storyId) {
    if (comicPositions.remove(storyId) == null) return;
    _persistComicPositions();
  }

  void _persistComicPositions() =>
      _prefs.setString(_keyComicPositions, jsonEncode(comicPositions));

  /// How many comics have been read all the way through.
  int get comicsCompletedCount => comicsCompleted.length;

  /// Call when the Comic Reader opens. Starts a fresh page tally — Page
  /// Turner is about one sitting, so the count must not carry over between
  /// visits.
  void beginComicSession() => _comicSessionPages.clear();

  /// Call for each page the child lands on. Counts *distinct* pages, so
  /// flipping back and forth over the same two pages doesn't earn Page
  /// Turner.
  void recordComicPageRead(int pageIndex) {
    if (!_comicSessionPages.add(pageIndex)) return;
    if (_comicSessionPages.length <= bestComicPagesInSession.value) return;
    bestComicPagesInSession.value = _comicSessionPages.length;
    _prefs.setInt(_keyBestComicSession, bestComicPagesInSession.value);
    _evaluateBadges();
  }

  /// Call when a comic is read through to its last page. Records the comic
  /// and the language it was finished in.
  void recordComicCompleted(String storyId) {
    var changed = comicsCompleted.add(storyId);
    final code = Get.locale?.languageCode;
    if (code != null && comicLanguagesCompleted.add(code)) changed = true;
    if (!changed) return;

    _prefs.setStringList(_keyComicsCompleted, comicsCompleted.toList());
    _prefs.setStringList(_keyComicLanguages, comicLanguagesCompleted.toList());
    _evaluateBadges();
  }

  /// The child tapped a glossary term. Ids are kept unique and in tap order.
  void recordWordLearned(String termId) {
    if (wordsLearned.contains(termId)) return;
    wordsLearned.add(termId);
    _prefs.setStringList(_keyWordsLearned, wordsLearned.toList());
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

  void recordQuizResult({
    required String storyId,
    required String storyTitle,
    required int score,
    required int total,
  }) {
    _results[storyId] = StoryProgress(
      storyId: storyId,
      storyTitle: storyTitle,
      score: score,
      total: total,
      stars: starsForScore(score, total),
      completedAt: DateTime.now(),
    );
    if (score == total) perfectScoreCount.value++;
    final code = Get.locale?.languageCode;
    if (code != null) languagesCompleted.add(code);

    _prefs.setString(
      _keyResults,
      jsonEncode(_results.values.map((r) => r.toJson()).toList()),
    );
    _prefs.setInt(_keyPerfectScoreCount, perfectScoreCount.value);
    _prefs.setStringList(_keyLanguagesCompleted, languagesCompleted.toList());

    _evaluateBadges();
  }

  Future<void> resetProgress() async {
    _results.clear();
    currentStreak.value = 0;
    longestStreak.value = 0;
    _lastOpenedDate = null;
    earnedBadgeIds.clear();
    perfectScoreCount.value = 0;
    languagesCompleted.clear();
    earlyBirdAchieved.value = false;
    nightOwlAchieved.value = false;
    childName.value = '';
    avatarId.value = 'lion';
    totalReadingSeconds.value = 0;
    todayReadingSeconds.value = 0;
    _dailyReadingDate = null;
    languageReadCounts.clear();
    wordsLearned.clear();
    readerPositions.clear();
    comicPositions.clear();
    comicsCompleted.clear();
    comicLanguagesCompleted.clear();
    bestComicPagesInSession.value = 0;
    _comicSessionPages.clear();
    // Deletes the stored file too, not just the pointer to it.
    clearAvatarPhoto();

    await Future.wait([
      _prefs.remove(_keyResults),
      _prefs.remove(_keyChildName),
      _prefs.remove(_keyAvatarId),
      _prefs.remove(_keyCurrentStreak),
      _prefs.remove(_keyLongestStreak),
      _prefs.remove(_keyLastOpenedDate),
      _prefs.remove(_keyEarnedBadges),
      _prefs.remove(_keyPerfectScoreCount),
      _prefs.remove(_keyLanguagesCompleted),
      _prefs.remove(_keyEarlyBird),
      _prefs.remove(_keyNightOwl),
      _prefs.remove(_keyTotalReadingSeconds),
      _prefs.remove(_keyDailyReadingSeconds),
      _prefs.remove(_keyDailyReadingDate),
      _prefs.remove(_keyLanguageReadCounts),
      _prefs.remove(_keyWordsLearned),
      _prefs.remove(_keyReaderPositions),
      _prefs.remove(_keyComicPositions),
      _prefs.remove(_keyComicsCompleted),
      _prefs.remove(_keyComicLanguages),
      _prefs.remove(_keyBestComicSession),
      _prefs.remove(_keyAvatarPhotoPath),
    ]);
  }

  void _load() {
    final rawResults = _prefs.getString(_keyResults);
    if (rawResults != null) {
      final list = (jsonDecode(rawResults) as List).map(
        (e) => StoryProgress.fromJson(e as Map<String, dynamic>),
      );
      for (final r in list) {
        _results[r.storyId] = r;
      }
    }
    childName.value = _prefs.getString(_keyChildName) ?? '';
    avatarId.value = _prefs.getString(_keyAvatarId) ?? 'lion';
    currentStreak.value = _prefs.getInt(_keyCurrentStreak) ?? 0;
    longestStreak.value = _prefs.getInt(_keyLongestStreak) ?? 0;
    final lastOpened = _prefs.getString(_keyLastOpenedDate);
    if (lastOpened != null) _lastOpenedDate = DateTime.parse(lastOpened);
    earnedBadgeIds.addAll(_prefs.getStringList(_keyEarnedBadges) ?? []);
    perfectScoreCount.value = _prefs.getInt(_keyPerfectScoreCount) ?? 0;
    languagesCompleted.addAll(
      _prefs.getStringList(_keyLanguagesCompleted) ?? [],
    );
    earlyBirdAchieved.value = _prefs.getBool(_keyEarlyBird) ?? false;
    nightOwlAchieved.value = _prefs.getBool(_keyNightOwl) ?? false;

    totalReadingSeconds.value = _prefs.getInt(_keyTotalReadingSeconds) ?? 0;
    _dailyReadingDate = _prefs.getString(_keyDailyReadingDate);
    // Only carry today's total forward if it *is* still today.
    todayReadingSeconds.value = _dailyReadingDate == _todayKey()
        ? (_prefs.getInt(_keyDailyReadingSeconds) ?? 0)
        : 0;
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
    comicsCompleted.addAll(_prefs.getStringList(_keyComicsCompleted) ?? []);
    comicLanguagesCompleted.addAll(
      _prefs.getStringList(_keyComicLanguages) ?? [],
    );
    bestComicPagesInSession.value = _prefs.getInt(_keyBestComicSession) ?? 0;

    // Only trust a stored photo path if the file is still there — the OS can
    // reclaim app storage, and a dangling path would render a broken avatar.
    final photo = _prefs.getString(_keyAvatarPhotoPath) ?? '';
    avatarPhotoPath.value = photo.isNotEmpty && File(photo).existsSync()
        ? photo
        : '';
    if (photo.isNotEmpty && avatarPhotoPath.value.isEmpty) {
      _prefs.remove(_keyAvatarPhotoPath);
    }

    // Safety net: recompute silently in case criteria differ from what was
    // last persisted (e.g. after an app update) — never celebrates on load.
    _evaluateBadges(celebrate: false);
  }

  bool _isEarned(String id) => switch (id) {
    'first_story' => _results.isNotEmpty,
    'perfect_score' => _results.values.any((r) => r.score == r.total),
    'streak_3' => longestStreak.value >= 3,
    'streak_7' => longestStreak.value >= 7,
    'quiz_master' => perfectScoreCount.value >= 3,
    'polyglot' => languagesCompleted.length >= 3,
    'early_bird' => earlyBirdAchieved.value,
    'night_owl' => nightOwlAchieved.value,
    'first_comic' => comicsCompleted.isNotEmpty,
    'comic_fan' => comicsCompleted.length >= 3,
    'page_turner' => bestComicPagesInSession.value >= 10,
    // Real criterion, but unreachable today: the comic ships English-only, so
    // there is only one language to finish it in. It starts unlocking on its
    // own once Hindi and Kannada comic text lands — no change needed here.
    'comic_explorer' => comicLanguagesCompleted.length >= 3,
    _ => false,
  };

  void _evaluateBadges({bool celebrate = true}) {
    final newlyEarned = <String>[];
    for (final def in allBadges) {
      if (!earnedBadgeIds.contains(def.id) && _isEarned(def.id)) {
        earnedBadgeIds.add(def.id);
        newlyEarned.add(def.id);
      }
    }
    if (newlyEarned.isEmpty) return;

    _prefs.setStringList(_keyEarnedBadges, earnedBadgeIds.toList());

    if (!celebrate) return;
    _celebrateBadges(newlyEarned);
  }

  /// Shows unlock dialogs one at a time (awaited) so simultaneous unlocks
  /// (e.g. first-ever quiz also being a perfect score) don't stack. The
  /// pause between them lets the previous dialog's exit transition actually
  /// finish before the next one pushes — back-to-back with no gap looks like
  /// a glitch and briefly overlaps two routes' hit-testing.
  Future<void> _celebrateBadges(List<String> ids) async {
    for (final id in ids) {
      final def = allBadges.firstWhere((b) => b.id == id);
      await showBadgeUnlockedDialog(def);
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }
}
