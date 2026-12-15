import '../data/chanakya_sequence.dart';
import '../models/quiz_variant_progress.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:get/get.dart';

import '../app_info.dart';
import '../data/avatars.dart';
import '../data/badges.dart';
import '../data/sample_stories.dart';
import '../data/retired_story_history.dart';
import '../models/story.dart';
import '../models/story_progress.dart';
import '../theme/app_theme.dart';
import 'language_service.dart';
import 'local_notification_service.dart';
import 'progress_service.dart';
import 'settings_service.dart';
import 'theme_service.dart';
import 'tracked_preferences.dart';
import 'parent_service.dart';
import 'local_mutation_lock.dart';

/// Remove abandoned app share staging files after the share sheet's lifetime.
Future<void> cleanAbandonedBackupShares({
  Directory? temporaryDirectory,
  DateTime? now,
}) async {
  if (kIsWeb) return;
  final root = temporaryDirectory ?? await getTemporaryDirectory();
  final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 1));
  await for (final staging in root.list(followLinks: false)) {
    if (staging is! Directory ||
        !staging.uri.pathSegments
            .where((part) => part.isNotEmpty)
            .last
            .startsWith('balnadu_share_') ||
        !(await staging.stat()).modified.isBefore(cutoff)) {
      continue;
    }
    final entries = await staging.list(followLinks: false).toList();
    if (entries.any(
      (file) =>
          file is! File ||
          !RegExp(
            r'^Balnadu_Backup_\d{4}-\d{2}-\d{2}\.json$',
          ).hasMatch(file.uri.pathSegments.last),
    )) {
      continue;
    }
    for (final file in entries) {
      await file.delete();
    }
    await staging.delete();
  }
}

class ValidatedBalnaduBackup {
  final String appVersion;
  final DateTime exportedAt;
  final Map<String, dynamic> progress;
  final Map<String, dynamic> preferences;
  final Map<String, dynamic> theme;
  final String language;

  const ValidatedBalnaduBackup({
    required this.appVersion,
    required this.exportedAt,
    required this.progress,
    required this.preferences,
    required this.theme,
    required this.language,
  });
}

/// Builds/restores the app's versioned backup whitelist. Credentials, parent
/// controls, profile registry, local image paths and transient state are out.
class BackupService {
  static const backupVersion = 1;
  static final Set<String> supportedLanguages = {'en', 'hi', 'kn'};

  ProgressService get _progress => Get.find<ProgressService>();
  SettingsService get _settings => Get.find<SettingsService>();
  AppThemeService get _theme => Get.find<AppThemeService>();
  LanguageService get _language => Get.find<LanguageService>();

  Map<String, dynamic> createBackup() => {
    'app': 'Balnadu',
    'backupVersion': backupVersion,
    'appVersion': appVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'data': {
      'progress': _progress.exportBackupData(),
      'preferences': _settings.exportBackupData(),
      'theme': _theme.exportBackupData(),
      'language': _language.currentLocale.value.languageCode,
    },
  };

  Future<void> shareActiveBackup({
    required Future<Directory> Function() temporaryDirectory,
    required bool Function() callerIsCurrent,
    required Future<void> Function(File) share,
  }) async {
    final parent = Get.find<ParentService>();
    final target = parent.captureTarget();
    bool current() => target() && callerIsCurrent();

    // A workspace switch waits only for the synchronous snapshot. Native
    // sharing can stay open indefinitely and must not hold that switch.
    final source = await LocalMutationLock.run(() async {
      if (!current()) return null;
      parent.requireAuthorization(destructive: true);
      return const JsonEncoder.withIndent('  ').convert(createBackup());
    });
    if (source == null || !current()) return;
    final directory = await temporaryDirectory();
    if (!current()) return;
    final staging = await directory.createTemp('balnadu_share_');
    final file = _backupFile(staging, DateTime.now());
    try {
      if (!current()) return;
      await file.writeAsString(source, flush: true);
      if (!current()) return;
      await share(file);
    } finally {
      if (await file.exists()) await file.delete();
      await staging.delete();
    }
  }

  Future<File> writeTemporaryBackup(
    Directory directory, {
    DateTime? timestamp,
  }) async {
    final source = const JsonEncoder.withIndent('  ').convert(createBackup());
    await directory.create(recursive: true);
    for (final entity in directory.listSync()) {
      if (entity is File &&
          (entity.uri.pathSegments.last.startsWith('Balnadu_Backup_') ||
              entity.uri.pathSegments.last.startsWith('balnadu_export_'))) {
        await entity.delete();
      }
    }
    final file = _backupFile(directory, timestamp ?? DateTime.now());
    await file.writeAsString(source, flush: true);
    return file;
  }

  File _backupFile(Directory directory, DateTime timestamp) {
    final date = timestamp.toIso8601String().substring(0, 10);
    return File.fromUri(directory.uri.resolve('Balnadu_Backup_$date.json'));
  }

  static ValidatedBalnaduBackup decodeAndValidate(String source) {
    if (source.length > 5 * 1024 * 1024) {
      throw const FormatException('Invalid backup');
    }
    final root = _object(jsonDecode(source), const {
      'app',
      'backupVersion',
      'appVersion',
      'exportedAt',
      'data',
    });
    if (root['app'] != 'Balnadu' ||
        root['backupVersion'] is! int ||
        root['backupVersion'] != backupVersion) {
      throw const FormatException('Invalid backup');
    }
    final appVersion = _string(root['appVersion'], 40);
    final exportedAt = _dateTime(root['exportedAt']);
    final data = _object(root['data'], const {
      'progress',
      'preferences',
      'theme',
      'language',
    });
    return ValidatedBalnaduBackup(
      appVersion: appVersion,
      exportedAt: exportedAt,
      progress: _validateProgress(data['progress']),
      preferences: _validatePreferences(data['preferences']),
      theme: _validateTheme(data['theme']),
      language: _enumName(data['language'], supportedLanguages),
    );
  }

  Future<void> restore(
    ValidatedBalnaduBackup backup, {
    bool Function()? targetIsCurrent,
  }) {
    final parent = Get.find<ParentService>();
    final current = parent.captureTarget();
    return LocalMutationLock.run(() async {
      parent.requireAuthorization(destructive: true);
      if (!current() || (targetIsCurrent != null && !targetIsCurrent())) {
        throw StateError('Restore target changed');
      }
      // Revalidate even a programmatically constructed object before writes.
      final portableProgress = Map<String, dynamic>.from(backup.progress);
      if (portableProgress['lastCelebratedAvatarStage'] == null) {
        portableProgress.remove('lastCelebratedAvatarStage');
      }
      final validated = decodeAndValidate(
        jsonEncode({
          'app': 'Balnadu',
          'backupVersion': backupVersion,
          'appVersion': backup.appVersion,
          'exportedAt': backup.exportedAt.toIso8601String(),
          'data': {
            'progress': portableProgress,
            'preferences': backup.preferences,
            'theme': backup.theme,
            'language': backup.language,
          },
        }),
      );
      await TrackedPreferences.batch(() => _restore(validated));
    });
  }

  Future<void> _restore(ValidatedBalnaduBackup backup) async {
    final previous = createBackup()['data'] as Map<String, dynamic>;
    try {
      await _apply(
        backup.progress,
        backup.preferences,
        backup.theme,
        backup.language,
      );
    } catch (_) {
      try {
        await _apply(
          previous['progress'] as Map<String, dynamic>,
          previous['preferences'] as Map<String, dynamic>,
          previous['theme'] as Map<String, dynamic>,
          previous['language'] as String,
        );
      } catch (_) {
        // Preserve the original failure for the friendly UI message.
      }
      rethrow;
    }
  }

  Future<void> _apply(
    Map<String, dynamic> progress,
    Map<String, dynamic> preferences,
    Map<String, dynamic> theme,
    String language,
  ) async {
    await _progress.restoreBackupData(progress);
    await _settings.restoreBackupData(preferences);
    await _theme.restoreBackupData(theme);
    await _language.restoreBackupLanguage(language);
    if (Get.isRegistered<LocalNotificationService>()) {
      await Get.find<LocalNotificationService>().syncActiveProfileSchedules();
    }
  }

  static Map<String, dynamic> _validateProgress(Object? value) {
    final data = _object(value, null);
    const requiredKeys = <String>{
      'childName',
      'avatarId',
      'quizResults',
      'currentStreak',
      'longestStreak',
      'lastOpenedAt',
      'earnedBadges',
      'badgeEarnedAt',
      'pinnedBadges',
      'perfectScoreCount',
      'languagesCompleted',
      'comicLanguagesCompleted',
      'comicsCompleted',
      'comicPagesTurned',
      'earlyBirdAchieved',
      'nightOwlAchieved',
      'totalReadingSeconds',
      'todayReadingSeconds',
      'dailyReadingDate',
      'languageReadCounts',
      'wordsLearned',
      'readerPositions',
      'comicPositions',
      'readingSecondsByStory',
      'storyReadingSecondsByStory',
      'comicReadingSecondsByStory',
      'openedDates',
      'readingDates',
    };
    if (!data.keys.toSet().containsAll(requiredKeys) ||
        data.keys.any(
          (key) =>
              !requiredKeys.contains(key) &&
              key != 'avatarMode' &&
              key != 'lastCelebratedAvatarStage' &&
              key != 'chanakyaContentVersion',
        )) {
      throw const FormatException('Invalid backup');
    }
    final stories = <String, Story>{
      for (final story in allStories()) story.id: story,
    };
    final badgeIds = allBadges.map((badge) => badge.id).toSet();
    final earned = _stringList(data['earnedBadges'], allowed: badgeIds);
    final pinned = _stringList(data['pinnedBadges'], allowed: badgeIds);
    if (!earned.toSet().containsAll(pinned) || pinned.length > 3) {
      throw const FormatException('Invalid backup');
    }

    final resultValue = data['quizResults'];
    if (resultValue is! List) throw const FormatException('Invalid backup');
    final results = <Map<String, dynamic>>[];
    final resultIds = <String>{};
    for (final item in resultValue) {
      final result = _object(item, {
        'storyId',
        'storyTitle',
        'score',
        'total',
        'stars',
        'completedAt',
        if (item is Map && item.containsKey('quizVariants')) 'quizVariants',
      });
      final id = _string(result['storyId'], 80);
      final score = _integer(result['score'], maximum: 100000);
      final total = _integer(result['total'], minimum: 1, maximum: 100000);
      final stars = _integer(result['stars'], minimum: 1, maximum: 3);
      if ((!stories.containsKey(id) && !isRetiredStory(id)) ||
          score > total ||
          stars != starsForScore(score, total) ||
          !resultIds.add(id)) {
        throw const FormatException('Invalid backup');
      }
      final variants = quizVariantsFromJson(result['quizVariants']);
      final best = bestQuizContribution(variants.values);
      if (best != null && (total != best.total || score != best.bestScore)) {
        throw const FormatException('Invalid quiz contribution');
      }
      results.add({
        if (variants.isNotEmpty)
          'quizVariants': variants.map(
            (key, value) => MapEntry(key, value.toJson()),
          ),
        'storyId': id,
        'storyTitle': _string(result['storyTitle'], 200),
        'score': score,
        'total': total,
        'stars': stars,
        'completedAt': _dateTime(result['completedAt']).toIso8601String(),
      });
    }

    final earnedAt = <String, String>{};
    for (final entry in _object(data['badgeEarnedAt'], null).entries) {
      if (!badgeIds.contains(entry.key) || !earned.contains(entry.key)) {
        throw const FormatException('Invalid backup');
      }
      earnedAt[entry.key] = _dateTime(entry.value).toIso8601String();
    }
    final current = _integer(data['currentStreak'], maximum: 100000);
    final longest = _integer(data['longestStreak'], maximum: 100000);
    if (current > longest) throw const FormatException('Invalid backup');
    final dailySeconds = _integer(data['todayReadingSeconds'], maximum: 86400);
    final dailyDate = _dateOnly(data['dailyReadingDate']);
    if (dailySeconds > 0 && dailyDate == null) {
      throw const FormatException('Invalid backup');
    }

    return {
      'chanakyaContentVersion': data.containsKey('chanakyaContentVersion')
          ? _integer(
              data['chanakyaContentVersion'],
              minimum: 1,
              maximum: chanakyaContentVersion,
            )
          : 1,
      'childName': _string(data['childName'], 80),
      // Backups before avatarMode used generic preset IDs that now overlap
      // new collection families. Only the five animal IDs existed then.
      'avatarId':
          !data.containsKey('avatarMode') &&
              !const {
                'cat',
                'rabbit',
                'deer',
                'elephant',
                'peacock',
              }.contains(_avatarId(data['avatarId']))
          ? 'cat'
          : _avatarId(data['avatarId']),
      'avatarMode': data.containsKey('avatarMode')
          ? _enumName(data['avatarMode'], {'family', 'custom'})
          : 'family',
      'lastCelebratedAvatarStage': data.containsKey('lastCelebratedAvatarStage')
          ? _integer(data['lastCelebratedAvatarStage'], maximum: 2)
          : null,
      'quizResults': results,
      'currentStreak': current,
      'longestStreak': longest,
      'lastOpenedAt': _optionalDateTime(data['lastOpenedAt']),
      'earnedBadges': earned,
      'badgeEarnedAt': earnedAt,
      'pinnedBadges': pinned,
      'perfectScoreCount': _integer(data['perfectScoreCount'], maximum: 100000),
      'languagesCompleted': _stringList(
        data['languagesCompleted'],
        allowed: supportedLanguages,
      ),
      'comicLanguagesCompleted': _stringList(
        data['comicLanguagesCompleted'],
        allowed: supportedLanguages,
      ),
      'comicsCompleted': _integer(data['comicsCompleted'], maximum: 100000),
      'comicPagesTurned': _integer(data['comicPagesTurned'], maximum: 10000000),
      'earlyBirdAchieved': _boolean(data['earlyBirdAchieved']),
      'nightOwlAchieved': _boolean(data['nightOwlAchieved']),
      'totalReadingSeconds': _integer(
        data['totalReadingSeconds'],
        maximum: 1 << 50,
      ),
      'todayReadingSeconds': dailySeconds,
      'dailyReadingDate': dailyDate,
      'languageReadCounts': _countMap(
        data['languageReadCounts'],
        supportedLanguages,
      ),
      'wordsLearned': _stringList(data['wordsLearned'], maxLength: 100),
      'readerPositions': _positionMap(
        data['readerPositions'],
        stories,
        comic: false,
      ),
      'comicPositions': _positionMap(
        data['comicPositions'],
        stories,
        comic: true,
      ),
      'readingSecondsByStory': _durationMap(
        data['readingSecondsByStory'],
        stories,
      ),
      'storyReadingSecondsByStory': _durationMap(
        data['storyReadingSecondsByStory'],
        stories,
      ),
      'comicReadingSecondsByStory': _durationMap(
        data['comicReadingSecondsByStory'],
        stories,
      ),
      'openedDates': _dateList(data['openedDates']),
      'readingDates': _dateList(data['readingDates']),
    };
  }

  static Map<String, dynamic> _validatePreferences(Object? value) {
    // Older version-1 backups did not include this optional preference.
    final migrated = _object(value, null);
    migrated.putIfAbsent('readerStyle', () => 'pageFlip');
    final data = _object(migrated, const {
      'readerStyle',
      'textSize',
      'lineSpacing',
      'dyslexiaFriendlyFont',
      'dailyReminderEnabled',
      'dailyReminderHour',
      'dailyReminderMinute',
      'streakRiskWarningEnabled',
      'badgeNotificationsEnabled',
      'newStoryNotificationsEnabled',
    });
    return {
      'readerStyle': _enumName(data['readerStyle'], {
        'pageFlip',
        'verticalFlow',
      }),
      'textSize': _enumName(data['textSize'], {'small', 'medium', 'large'}),
      'lineSpacing': _enumName(data['lineSpacing'], {
        'compact',
        'normal',
        'relaxed',
      }),
      'dyslexiaFriendlyFont': _boolean(data['dyslexiaFriendlyFont']),
      'dailyReminderEnabled': _boolean(data['dailyReminderEnabled']),
      'dailyReminderHour': _integer(data['dailyReminderHour'], maximum: 23),
      'dailyReminderMinute': _integer(data['dailyReminderMinute'], maximum: 59),
      'streakRiskWarningEnabled': _boolean(data['streakRiskWarningEnabled']),
      'badgeNotificationsEnabled': _boolean(data['badgeNotificationsEnabled']),
      'newStoryNotificationsEnabled': _boolean(
        data['newStoryNotificationsEnabled'],
      ),
    };
  }

  static Map<String, dynamic> _validateTheme(Object? value) {
    final data = _object(value, const {'mode', 'colorTheme'});
    return {
      'mode': _enumName(data['mode'], {'light', 'dark', 'system'}),
      'colorTheme': _enumName(
        data['colorTheme'],
        AppColorTheme.values.map((theme) => theme.name).toSet(),
      ),
    };
  }

  static Map<String, int> _positionMap(
    Object? value,
    Map<String, Story> stories, {
    required bool comic,
  }) {
    final result = <String, int>{};
    for (final entry in _object(value, null).entries) {
      final story = stories[entry.key];
      final historical = retiredStoryPageCounts[entry.key];
      final pageCount = story == null
          ? (comic ? historical?.comic : historical?.story)
          : (comic ? story.comicPageCount : story.pages.length);
      if (pageCount == null) throw const FormatException('Invalid backup');
      result[entry.key] = _integer(
        entry.value,
        minimum: 1,
        maximum: pageCount - 1,
      );
    }
    return result;
  }

  static Map<String, int> _durationMap(
    Object? value,
    Map<String, Story> stories,
  ) {
    final result = <String, int>{};
    for (final entry in _object(value, null).entries) {
      if (!stories.containsKey(entry.key) && !isRetiredStory(entry.key)) {
        throw const FormatException('Invalid backup');
      }
      result[entry.key] = _integer(entry.value, maximum: 1 << 50);
    }
    return result;
  }

  static Map<String, int> _countMap(Object? value, Set<String> allowed) {
    final result = <String, int>{};
    for (final entry in _object(value, null).entries) {
      if (!allowed.contains(entry.key)) {
        throw const FormatException('Invalid backup');
      }
      result[entry.key] = _integer(entry.value, maximum: 10000000);
    }
    return result;
  }

  static Map<String, dynamic> _object(Object? value, Set<String>? exactKeys) {
    if (value is! Map) throw const FormatException('Invalid backup');
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key is! String) throw const FormatException('Invalid backup');
      result[entry.key as String] = entry.value;
    }
    if (exactKeys != null &&
        (result.length != exactKeys.length ||
            !result.keys.toSet().containsAll(exactKeys))) {
      throw const FormatException('Invalid backup');
    }
    return result;
  }

  static String _string(Object? value, int maxLength) {
    if (value is! String || value.length > maxLength) {
      throw const FormatException('Invalid backup');
    }
    return value;
  }

  static String _enumName(Object? value, Set<String> allowed) {
    final name = _string(value, 50);
    if (!allowed.contains(name)) throw const FormatException('Invalid backup');
    return name;
  }

  static String _avatarId(Object? value) {
    final id = _string(value, 50);
    if (!avatarOptions.any((avatar) => avatar.id == id) &&
        !legacyAvatarIds.contains(id)) {
      throw const FormatException('Invalid backup');
    }
    return id;
  }

  static bool _boolean(Object? value) {
    if (value is! bool) throw const FormatException('Invalid backup');
    return value;
  }

  static int _integer(Object? value, {int minimum = 0, required int maximum}) {
    if (value is! int || value < minimum || value > maximum) {
      throw const FormatException('Invalid backup');
    }
    return value;
  }

  static List<String> _stringList(
    Object? value, {
    Set<String>? allowed,
    int maxLength = 100,
  }) {
    if (value is! List) throw const FormatException('Invalid backup');
    final result = <String>[];
    for (final item in value) {
      final string = _string(item, maxLength);
      if ((allowed != null && !allowed.contains(string)) ||
          result.contains(string)) {
        throw const FormatException('Invalid backup');
      }
      result.add(string);
    }
    return result;
  }

  static String? _dateOnly(Object? value) {
    if (value == null) return null;
    if (value is! String ||
        !RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(value)) {
      throw const FormatException('Invalid backup');
    }
    final parts = value.split('-').map(int.tryParse).toList();
    final year = parts[0];
    final month = parts[1];
    final day = parts[2];
    final parsed = year == null || month == null || day == null
        ? null
        : DateTime(year, month, day);
    if (parsed == null ||
        parsed.year != year ||
        parsed.month != month ||
        parsed.day != day) {
      throw const FormatException('Invalid backup');
    }
    return value;
  }

  static List<String> _dateList(Object? value) {
    final dates = _stringList(value);
    if (dates.length > 60) throw const FormatException('Invalid backup');
    for (final date in dates) {
      _dateOnly(date);
    }
    return dates;
  }

  static String? _optionalDateTime(Object? value) =>
      value == null ? null : _dateTime(value).toIso8601String();

  static DateTime _dateTime(Object? value) {
    if (value is! String || value.length > 50) {
      throw const FormatException('Invalid backup');
    }
    final date = DateTime.tryParse(value);
    if (date == null) throw const FormatException('Invalid backup');
    return date;
  }
}
