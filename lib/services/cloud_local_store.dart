import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cloud_account_snapshot.dart';
import '../models/local_profile.dart';
import '../theme/app_theme.dart';
import 'avatar_photo_service.dart';
import 'language_service.dart';
import 'local_notification_service.dart';
import 'profile_service.dart';
import 'parent_service.dart';
import 'progress_service.dart';
import 'settings_service.dart';
import 'theme_service.dart';
import 'tracked_preferences.dart';
import 'local_mutation_lock.dart';

abstract class LocalAccountStore {
  String? get owner;
  String? get activeChildId;
  int get baseRevision;
  bool get dirty;
  Future<CloudAccountSnapshot> capture();
  Future<void> restore(
    CloudAccountSnapshot snapshot,
    String uid,
    bool Function() stillCurrent,
  );
  Future<void> associate(String uid, int revision, {required bool dirty});
  Future<void> markDirty();
  bool tracks(String key);
  Future<void> switchSpace(String? uid);
}

class _Field {
  const _Field(this.name, this.key, this.fallback, {this.json = false});
  final String name;
  final String key;
  final Object? fallback;
  final bool json;
}

/// Maps ONLY the backup whitelist to its existing per-profile storage keys.
/// Restore validates every child before touching storage, then refreshes the
/// existing services. It never switches through profiles to serialize them.
class PreferencesAccountStore implements LocalAccountStore {
  PreferencesAccountStore(this.prefs);
  final SharedPreferences prefs;
  static const ownerKey = 'cloud_sync_local_owner';
  static const revisionKey = 'cloud_sync_base_revision';
  static const dirtyKey = 'cloud_sync_dirty';
  static const recoveryKey = 'cloud_sync_before_restore';
  static const profilesKey = 'local_child_profiles_v1';
  static const activeKey = 'local_active_child_profile_v1';
  static const spaceKey = 'cloud_sync_active_space_v1';
  static const transitionKey = 'cloud_sync_space_transition_v1';
  static String cacheKey(String? uid) => uid == null
      ? 'cloud_sync_space_guest_v1'
      : 'cloud_sync_space_uid_${base64Url.encode(utf8.encode(uid))}_v1';

  bool _spaceValue(String key) =>
      key.startsWith('profile_') ||
      ProfileService.legacyScopedKeys.contains(key) ||
      {
        profilesKey,
        activeKey,
        'local_recent_child_profiles_v1',
        ownerKey,
        revisionKey,
        dirtyKey,
        recoveryKey,
      }.contains(key);

  Map<String, Object?> _spaceValues() => {
    for (final key in prefs.getKeys().where(_spaceValue)) key: prefs.get(key),
  };

  /// Existing services continue using their working keys. Durable device-only
  /// snapshots preserve every child key (including photos/parent controls),
  /// separately for guest and each Firebase UID; none enters the cloud schema.
  static const _deletionCleanupKey = 'account_deletion_local_cleanup_v1';

  List<String> get _deletionCleanup =>
      prefs.getStringList(_deletionCleanupKey) ?? const [];

  /// Record the accepted request before signing out. A later workspace switch
  /// can finish cleanup if the process closes before returning to guest.
  Future<void> recordAcceptedDeletion(String uid) => LocalMutationLock.run(
    () => _put(_deletionCleanupKey, {..._deletionCleanup, uid}.toList()),
  );

  bool deletionCleanupPending(String uid) => _deletionCleanup.contains(uid);

  Set<String> _photoPaths(Map<String, Object?> values) {
    final paths = <String>{
      for (final entry in values.entries)
        if (entry.key.endsWith('avatar_photo_path') && entry.value is String)
          entry.value as String,
    };
    final profiles = values[profilesKey];
    if (profiles is String) {
      for (final profile in jsonDecode(profiles) as List) {
        final path = (profile as Map)['avatarPhotoPath'];
        if (path is String && path.isNotEmpty) paths.add(path);
      }
    }
    final recovery = values[recoveryKey];
    if (recovery is String) {
      final data = (jsonDecode(recovery) as Map)['values'];
      if (data is Map) {
        paths.addAll(
          _photoPaths(Map<String, Object?>.from(data)..remove(recoveryKey)),
        );
      }
    }
    return paths;
  }

  Iterable<String> get _cachedWorkspaceKeys => prefs.getKeys().where(
    (key) =>
        key.startsWith('cloud_sync_space_guest_') ||
        key.startsWith('cloud_sync_space_uid_'),
  );

  Future<void> cleanOrphanedPhotos() => LocalMutationLock.run(() async {
    final retained = _photoPaths(_spaceValues());
    for (final key in _cachedWorkspaceKeys) {
      retained.addAll(_photoPaths(_cachedValues(key)));
    }
    await AvatarPhotoService.cleanOrphanedPhotos(retained);
  });

  Map<String, Object?> _cachedValues(String key) {
    final raw = prefs.getString(key);
    return raw == null ? {} : Map<String, Object?>.from(jsonDecode(raw) as Map);
  }

  Future<void> finishInactiveDeletionCleanup() =>
      LocalMutationLock.run(_finishInactiveDeletionCleanup);

  Future<void> _finishInactiveDeletionCleanup() async {
    for (final uid in _deletionCleanup) {
      final key = cacheKey(uid);
      if (uid == owner || prefs.getString(spaceKey) == key) continue;
      try {
        final keep = _photoPaths(_spaceValues());
        for (final other in _cachedWorkspaceKeys.where(
          (other) => other != key,
        )) {
          keep.addAll(_photoPaths(_cachedValues(other)));
        }
        for (final path in _photoPaths(_cachedValues(key)).difference(keep)) {
          await AvatarPhotoService.deleteOwnedPhoto(path);
        }
        if (Get.isRegistered<ParentService>()) {
          await Get.find<ParentService>().discardDeletedAccountRecovery(uid);
        }
        await _put(key, null);
        final remaining = _deletionCleanup
            .where((value) => value != uid)
            .toList();
        await _put(_deletionCleanupKey, remaining.isEmpty ? null : remaining);
      } on Exception {
        // Retain the cleanup entry for retry without blocking other workspaces.
      } on StateError {
        // A failed preference write or concurrent credential edit is retryable.
      }
    }
  }

  @override
  Future<void> switchSpace(String? uid) => LocalMutationLock.run(() async {
    final pending = _deletionCleanup;
    if (uid != null && pending.contains(uid)) {
      throw StateError('Account deletion is pending');
    }
    await _switchSpace(uid);
    await _finishInactiveDeletionCleanup();
  });

  Future<void> _switchSpace(String? uid) async {
    if (Get.isRegistered<ParentService>()) {
      Get.find<ParentService>().invalidateTarget();
    }
    final pending = prefs.getString(transitionKey);
    if (pending != null) {
      final journal = jsonDecode(pending) as Map;
      if (prefs.getString(spaceKey) != journal['target']) {
        final saved = Map<String, dynamic>.from(
          jsonDecode(prefs.getString(journal['previous'] as String)!) as Map,
        );
        for (final key in {..._spaceValues().keys, ...saved.keys}) {
          await _put(key, saved[key]);
        }
        await _refresh();
      }
      await _put(transitionKey, null);
    }
    final target = cacheKey(uid);
    final previous = prefs.getString(spaceKey) ?? cacheKey(owner);
    final before = _spaceValues();
    await _put(previous, jsonEncode(before));
    if (previous == target) {
      await _put(spaceKey, target);
      return;
    }
    final raw = prefs.getString(target);
    final values = raw == null
        ? <String, dynamic>{
            profilesKey: jsonEncode(
              emptySnapshot().profiles.map((p) => p.toJson()).toList(),
            ),
            activeKey: 'profile_1',
            ownerKey: ?uid,
            revisionKey: 0,
            dirtyKey: false,
          }
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (values.keys.any((key) => !_spaceValue(key)) ||
        values[ownerKey] != uid) {
      throw const FormatException('Invalid local progression cache');
    }
    try {
      await _put(
        transitionKey,
        jsonEncode({'previous': previous, 'target': target}),
      );
      await TrackedPreferences.batch(() async {
        for (final key in {...before.keys, ...values.keys}) {
          await _put(key, values[key]);
        }
        await _refresh();
        // Commit the active marker last. On interruption the outgoing cache
        // remains intact and startup can recover it before showing the app.
        await _put(spaceKey, target);
      });
    } catch (_) {
      for (final key in {...values.keys, ...before.keys}) {
        await _put(key, before[key]);
      }
      await _refresh();
      await _put(transitionKey, null);
      rethrow;
    }
    // Cleanup follows the commit. A failed cleanup leaves a recoverable
    // journal, rather than rolling back values under the new active marker.
    await _put(transitionKey, null);
  }

  static const progressFields = [
    _Field('chanakyaContentVersion', 'progress_chanakya_content_version', 1),
    _Field('childName', 'progress_child_name', ''),
    _Field('avatarId', 'progress_avatar_id', 'cat'),
    _Field(
      'lastCelebratedAvatarStage',
      'progress_avatar_evolution_celebrated',
      0,
    ),
    _Field('quizResults', 'progress_results', [], json: true),
    _Field('currentStreak', 'progress_current_streak', 0),
    _Field('longestStreak', 'progress_longest_streak', 0),
    _Field('lastOpenedAt', 'progress_last_opened_date', null),
    _Field('earnedBadges', 'progress_earned_badges', []),
    _Field('badgeEarnedAt', 'progress_badge_earned_at', {}, json: true),
    _Field('pinnedBadges', 'progress_pinned_badges', []),
    _Field('perfectScoreCount', 'progress_perfect_score_count', 0),
    _Field('languagesCompleted', 'progress_languages_completed', []),
    _Field('comicLanguagesCompleted', 'progress_comic_languages_completed', []),
    _Field('comicsCompleted', 'progress_comics_completed', 0),
    _Field('comicPagesTurned', 'progress_comic_pages_turned', 0),
    _Field('earlyBirdAchieved', 'progress_early_bird', false),
    _Field('nightOwlAchieved', 'progress_night_owl', false),
    _Field('totalReadingSeconds', 'progress_total_reading_seconds', 0),
    _Field('todayReadingSeconds', 'progress_daily_reading_seconds', 0),
    _Field('dailyReadingDate', 'progress_daily_reading_date', null),
    _Field(
      'languageReadCounts',
      'progress_language_read_counts',
      {},
      json: true,
    ),
    _Field('wordsLearned', 'progress_words_learned', []),
    _Field('readerPositions', 'progress_reader_positions', {}, json: true),
    _Field('comicPositions', 'progress_comic_positions', {}, json: true),
    _Field(
      'readingSecondsByStory',
      'progress_reading_seconds_by_story',
      {},
      json: true,
    ),
    _Field(
      'storyReadingSecondsByStory',
      'progress_story_reading_seconds_by_story',
      {},
      json: true,
    ),
    _Field(
      'comicReadingSecondsByStory',
      'progress_comic_reading_seconds_by_story',
      {},
      json: true,
    ),
    _Field('openedDates', 'progress_opened_dates', []),
    _Field('readingDates', 'progress_reading_dates', []),
  ];
  static const preferenceFields = [
    _Field('readerStyle', 'settings_reader_style', 'pageFlip'),
    _Field('textSize', 'settings_text_size', 'medium'),
    _Field('lineSpacing', 'settings_line_spacing', 'normal'),
    _Field('dyslexiaFriendlyFont', 'settings_dyslexia_font', false),
    _Field('dailyReminderEnabled', 'settings_daily_reminder', false),
    _Field('dailyReminderHour', 'settings_daily_reminder_hour', 19),
    _Field('dailyReminderMinute', 'settings_daily_reminder_minute', 0),
    _Field('streakRiskWarningEnabled', 'settings_streak_risk_warning', false),
    _Field('badgeNotificationsEnabled', 'settings_badge_notifications', false),
    _Field(
      'newStoryNotificationsEnabled',
      'settings_new_story_notifications',
      false,
    ),
  ];

  @override
  String? get owner => prefs.getString(ownerKey);
  @override
  String? get activeChildId => prefs.getString(activeKey);
  @override
  int get baseRevision => prefs.getInt(revisionKey) ?? 0;
  @override
  bool get dirty => prefs.getBool(dirtyKey) ?? false;

  String _key(String id, String key) => ProfileService.scopedKeyFor(id, key);

  Map<String, dynamic> _read(String id, List<_Field> fields) => {
    for (final field in fields)
      field.name: field.json && prefs.getString(_key(id, field.key)) != null
          ? jsonDecode(prefs.getString(_key(id, field.key))!)
          : prefs.get(_key(id, field.key)) ?? field.fallback,
  };

  @override
  Future<CloudAccountSnapshot> capture() async {
    final profiles = Get.find<ProfileService>().profiles;
    final children = <Map<String, dynamic>>[];
    for (final profile in profiles) {
      final progress = _read(profile.id, progressFields);
      progress['childName'] =
          prefs.getString(_key(profile.id, 'progress_child_name')) ??
          profile.name;
      progress['avatarId'] =
          prefs.getString(_key(profile.id, 'progress_avatar_id')) ??
          profile.avatarId;
      progress['avatarMode'] = profile.avatarMode.name;
      final preferences = _read(profile.id, preferenceFields);
      final portableProfile = {
        'id': profile.id,
        'name': progress['childName'],
        'avatarId': progress['avatarId'],
        'avatarMode': profile.avatarMode.name,
        'createdAt': profile.createdAt,
      };
      children.add({
        'profile': portableProfile,
        'backup': CloudAccountSnapshot.backupEnvelope(progress, preferences, {
          'mode':
              prefs.getString(_key(profile.id, 'settings_theme_mode')) ??
              'system',
          'colorTheme': AppColorTheme.fromStored(
            prefs.getString(_key(profile.id, 'settings_color_theme')),
          ).name,
        }, prefs.getString(_key(profile.id, 'settings_locale_code')) ?? 'en'),
      });
    }
    return CloudAccountSnapshot.validate({
      'schemaVersion': 1,
      'activeProfileId': Get.find<ProfileService>().activeProfileId.value,
      'children': children,
    });
  }

  static CloudAccountSnapshot emptySnapshot() => CloudAccountSnapshot.validate({
    'schemaVersion': 1,
    'activeProfileId': 'profile_1',
    'children': [
      {
        'profile': {
          'id': 'profile_1',
          'name': '',
          'avatarId': 'cat',
          'avatarMode': 'family',
          'createdAt': DateTime.now().toIso8601String(),
        },
        'backup': CloudAccountSnapshot.backupEnvelope(
          {
            for (final field in progressFields) field.name: field.fallback,
            'avatarMode': 'family',
          },
          {for (final field in preferenceFields) field.name: field.fallback},
          {'mode': 'system', 'colorTheme': 'signature'},
          'en',
        ),
      },
    ],
  });

  @override
  bool tracks(String key) =>
      key == profilesKey ||
      key == activeKey ||
      [
        ...progressFields,
        ...preferenceFields,
      ].any((field) => key.endsWith('_${field.key}')) ||
      key.endsWith('_settings_theme_mode') ||
      key.endsWith('_settings_color_theme') ||
      key.endsWith('_settings_locale_code');

  Future<void> _put(String key, Object? value) async {
    final success = switch (value) {
      null => await prefs.remove(key),
      String value => await prefs.setString(key, value),
      bool value => await prefs.setBool(key, value),
      int value => await prefs.setInt(key, value),
      double value => await prefs.setDouble(key, value),
      List value => await prefs.setStringList(key, value.cast<String>()),
      _ => throw const FormatException('Unsupported local value'),
    };
    if (!success) throw StateError('Could not persist local state');
  }

  @override
  Future<void> restore(
    CloudAccountSnapshot snapshot,
    String uid,
    bool Function() stillCurrent,
  ) async {
    snapshot = CloudAccountSnapshot.validate(snapshot.toJson());
    if (!stillCurrent()) throw StateError('Cloud session changed');
    final writes = <String, Object?>{};
    final profiles = <Map<String, dynamic>>[];
    for (final child in snapshot.children) {
      final profile = Map<String, dynamic>.from(child['profile']);
      final id = profile['id'] as String;
      // A path is preserved only on the owning device, and never leaves it.
      final photo = owner == uid
          ? prefs.getString(_key(id, 'progress_avatar_photo_path')) ?? ''
          : '';
      profile['avatarPhotoPath'] = photo;
      profile['avatarMode'] = photo.isEmpty ? 'family' : 'custom';
      profiles.add(LocalProfile.fromJson(profile).toJson());
      writes[_key(id, 'progress_avatar_photo_path')] = photo;
      writes[_key(id, 'progress_avatar_evolution_pending_from')] = null;
      final data = (child['backup'] as Map)['data'] as Map;
      for (final (fields, source) in [
        (progressFields, data['progress'] as Map),
        (preferenceFields, data['preferences'] as Map),
      ]) {
        for (final field in fields) {
          final value = source[field.name];
          writes[_key(id, field.key)] = field.json ? jsonEncode(value) : value;
        }
      }
      writes[_key(id, 'settings_locale_code')] = data['language'];
      writes[_key(id, 'settings_theme_mode')] = (data['theme'] as Map)['mode'];
      writes[_key(id, 'settings_color_theme')] =
          (data['theme'] as Map)['colorTheme'];
    }
    writes[profilesKey] = jsonEncode(profiles);
    writes[activeKey] = snapshot.activeProfileId;
    writes['local_recent_child_profiles_v1'] = <String>[];
    final retainedPrefixes = profiles.map(
      (profile) => _key(profile['id'] as String, ''),
    );
    final removedPrefixes = Get.find<ProfileService>().profiles
        .where(
          (profile) =>
              !snapshot.profiles.any((child) => child.id == profile.id),
        )
        .map((profile) => _key(profile.id, ''));
    final removesChild = removedPrefixes.isNotEmpty;
    final removedKeys = prefs
        .getKeys()
        .where(
          (key) =>
              removedPrefixes.any(key.startsWith) &&
              !retainedPrefixes.any(key.startsWith),
        )
        .toSet();
    for (final key in removedKeys) {
      writes[key] = null;
    }
    final before = {for (final key in writes.keys) key: prefs.get(key)};
    // Device-only recovery checkpoint, not part of cloud or exported backup.
    if (!removesChild) {
      await _put(recoveryKey, jsonEncode({'owner': owner, 'values': before}));
    }
    if (!stillCurrent()) throw StateError('Cloud session changed');
    try {
      await Future.wait(
        writes.entries.map((entry) => _put(entry.key, entry.value)),
      );
      if (!stillCurrent()) throw StateError('Cloud session changed');
      await _refresh();
      if (!stillCurrent()) throw StateError('Cloud session changed');
      if (removesChild) await _put(recoveryKey, null);
    } catch (_) {
      await Future.wait(
        before.entries.map((entry) => _put(entry.key, entry.value)),
      );
      await _refresh();
      rethrow;
    }
  }

  Future<void> _refresh() async {
    await Get.find<ProfileService>().reloadFromStorage();
    await Get.find<ProgressService>().reloadFromStorage();
    Get.find<SettingsService>().reloadFromStorage();
    Get.find<AppThemeService>().reloadFromStorage();
    Get.find<LanguageService>().reloadFromStorage();
    if (Get.isRegistered<ParentService>()) {
      Get.find<ParentService>().reloadFromStorage();
    }
    if (Get.isRegistered<LocalNotificationService>()) {
      await Get.find<LocalNotificationService>().syncActiveProfileSchedules();
    }
  }

  @override
  Future<void> markDirty() => _put(dirtyKey, true);
  @override
  Future<void> associate(
    String uid,
    int revision, {
    required bool dirty,
  }) async {
    await _put(ownerKey, uid);
    await _put(revisionKey, revision);
    await _put(dirtyKey, dirty);
  }
}
