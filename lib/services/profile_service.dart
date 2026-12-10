import 'auth_service.dart';
import 'tracked_preferences.dart';
import 'local_mutation_lock.dart';
import 'dart:convert';
import 'dart:math';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_profile.dart';
import '../models/avatar_family.dart';

/// Owns the local profile registry and which child is active.
///
/// Every child-owned SharedPreferences value is saved through
/// [scopedKey], while the parent PIN remains a single device-wide value.
class ProfileService extends GetxService {
  static const maxProfiles = 5;

  static const _profilesKey = 'local_child_profiles_v1';
  static const _activeProfileKey = 'local_active_child_profile_v1';
  static const _recentProfilesKey = 'local_recent_child_profiles_v1';
  static final _profileIdRandom = Random.secure();

  /// Values from the original single-profile app. On the first run after this
  /// feature ships, they are copied into Profile 1 before any child service
  /// reads them. Keeping the legacy keys untouched makes this migration safe
  /// even if the app is closed during its first launch.
  static const legacyScopedKeys = <String>{
    'progress_results',
    'progress_child_name',
    'progress_avatar_id',
    'progress_avatar_photo_path',
    'progress_current_streak',
    'progress_longest_streak',
    'progress_last_opened_date',
    'progress_earned_badges',
    'progress_pinned_badges',
    'progress_perfect_score_count',
    'progress_languages_completed',
    'progress_comic_languages_completed',
    'progress_comics_completed',
    'progress_comic_pages_turned',
    'progress_early_bird',
    'progress_night_owl',
    'progress_total_reading_seconds',
    'progress_daily_reading_seconds',
    'progress_daily_reading_date',
    'progress_language_read_counts',
    'progress_words_learned',
    'progress_reader_positions',
    'progress_comic_positions',
    'progress_reading_seconds_by_story',
    'progress_opened_dates',
    'progress_badge_earned_at',
    'settings_text_size',
    'settings_line_spacing',
    'settings_dyslexia_font',
    'settings_daily_reminder',
    'settings_daily_reminder_hour',
    'settings_daily_reminder_minute',
    'settings_streak_risk_warning',
    'settings_badge_notifications',
    'settings_new_story_notifications',
    'notifications_notified_story_ids',
    'notifications_scheduled_streak_ids',
    'settings_locale_code',
    'settings_theme_mode',
    'settings_color_theme',
    'parent_daily_limit_minutes',
    'parent_language_locked',
  };

  late TrackedPreferences _prefs;

  final RxList<LocalProfile> profiles = <LocalProfile>[].obs;
  final RxString activeProfileId = ''.obs;
  final RxList<String> recentProfileIds = <String>[].obs;

  LocalProfile get activeProfile => profiles.firstWhere(
    (profile) => profile.id == activeProfileId.value,
    orElse: () => profiles.first,
  );

  bool get canAddProfile => profiles.length < maxProfiles;

  /// A small, read-only summary for the switcher. Progress itself stays in
  /// [ProgressService]; this simply lets the family list show each child's
  /// familiar level without instantiating a service for every profile.
  String levelKeyFor(String profileId) {
    final raw = _prefs.getString(scopedKeyFor(profileId, 'progress_results'));
    if (raw == null) return 'level_beginner_seeker';
    try {
      final completed = (jsonDecode(raw) as List).length;
      if (completed >= 3) {
        return 'level_wisdom_keeper';
      }
      if (completed >= 1) {
        return 'level_story_explorer';
      }
    } on FormatException {
      // A malformed old value should never prevent profile switching.
    }
    return 'level_beginner_seeker';
  }

  AvatarStage avatarStageFor(String profileId) {
    final raw = _prefs.getString(scopedKeyFor(profileId, 'progress_results'));
    if (raw == null) return AvatarStage.curious;
    try {
      final points = (jsonDecode(raw) as List).fold<int>(
        0,
        (sum, item) => sum + ((item as Map<String, dynamic>)['score'] as int),
      );
      return AvatarResolver.stageForPoints(points);
    } catch (_) {
      return AvatarStage.curious;
    }
  }

  int storiesReadCountFor(String profileId) {
    final raw = _prefs.getString(scopedKeyFor(profileId, 'progress_results'));
    if (raw == null) return 0;
    try {
      return (jsonDecode(raw) as List).length;
    } on FormatException {
      return 0;
    }
  }

  String scopedKey(String key) => scopedKeyFor(activeProfileId.value, key);

  static String scopedKeyFor(String profileId, String key) =>
      'profile_${profileId}_$key';

  Future<ProfileService> init() async {
    _prefs = TrackedPreferences(await SharedPreferences.getInstance());
    await _loadOrMigrate();
    return this;
  }

  Future<void> _loadOrMigrate() async {
    final rawProfiles = _prefs.getString(_profilesKey);
    if (rawProfiles == null) {
      const firstProfileId = 'profile_1';
      final legacyName = _prefs.getString('progress_child_name') ?? '';
      final legacyAvatar = _prefs.getString('progress_avatar_id') ?? 'cat';
      final legacyPhoto = _prefs.getString('progress_avatar_photo_path') ?? '';
      final first = LocalProfile(
        id: firstProfileId,
        name: legacyName,
        avatarId:
            const {
              'cat',
              'rabbit',
              'deer',
              'elephant',
              'peacock',
            }.contains(legacyAvatar)
            ? legacyAvatar
            : AvatarFamily.cat.name,
        avatarPhotoPath: legacyPhoto,
        createdAt: DateTime.now().toIso8601String(),
      );

      // Migrate child data before making the registry visible to readers.
      for (final key in legacyScopedKeys) {
        if (!_prefs.containsKey(key)) continue;
        await _copyValue(key, scopedKeyFor(firstProfileId, key));
      }
      await _prefs.setString(_profilesKey, jsonEncode([first.toJson()]));
      await _prefs.setString(_activeProfileKey, firstProfileId);
    }

    final decoded = jsonDecode(_prefs.getString(_profilesKey)!) as List;
    final restored = decoded.map((entry) {
      final json = entry as Map<String, dynamic>;
      // Records before the five-family release have no avatarMode marker.
      // Their nature/object IDs were generic icons, not this collection.
      final id = json['avatarId'] as String?;
      if (!json.containsKey('avatarMode') &&
          !const {
            'cat',
            'rabbit',
            'deer',
            'elephant',
            'peacock',
          }.contains(id)) {
        return LocalProfile.fromJson({...json, 'avatarId': 'cat'});
      }
      return LocalProfile.fromJson(json);
    }).toList();
    if (restored.isEmpty) {
      // Defensive recovery for a malformed/empty registry.
      restored.add(
        LocalProfile(
          id: 'profile_1',
          name: '',
          avatarId: 'cat',
          avatarPhotoPath: '',
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      await _prefs.setString(_profilesKey, jsonEncode(restored));
    }
    profiles.assignAll(restored);
    await _persistProfiles();

    final storedActive = _prefs.getString(_activeProfileKey);
    final activeExists = profiles.any((profile) => profile.id == storedActive);
    activeProfileId.value = activeExists ? storedActive! : profiles.first.id;
    final validIds = profiles.map((profile) => profile.id).toSet();
    recentProfileIds.assignAll(
      (_prefs.getStringList(_recentProfilesKey) ?? [])
          .where(validIds.contains)
          .where((id) => id != activeProfileId.value),
    );
    if (!activeExists) {
      await _prefs.setString(_activeProfileKey, activeProfileId.value);
    }
  }

  Future<void> _copyValue(String from, String to) async {
    final value = _prefs.get(from);
    switch (value) {
      case String value:
        await _prefs.setString(to, value);
      case int value:
        await _prefs.setInt(to, value);
      case double value:
        await _prefs.setDouble(to, value);
      case bool value:
        await _prefs.setBool(to, value);
      case List<String> value:
        await _prefs.setStringList(to, value);
    }
  }

  /// Retains the workspace that owned an action before it queued for disk.
  bool Function() captureWorkspace() {
    final auth = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>()
        : null;
    final owner = auth?.account.value;
    final guest = auth?.guest.value;
    final revision = auth?.workspaceSessionRevision;
    final space = _prefs.getString('cloud_sync_active_space_v1');
    return () =>
        auth?.signInAgainRequired.value != true &&
        identical(owner, auth?.account.value) &&
        guest == auth?.guest.value &&
        revision == auth?.workspaceSessionRevision &&
        space == _prefs.getString('cloud_sync_active_space_v1') &&
        _prefs.getString('cloud_sync_space_transition_v1') == null;
  }

  Future<void> switchProfile(String id) {
    final current = captureWorkspace();
    return LocalMutationLock.run(() => _switchProfile(id, current));
  }

  Future<void> _switchProfile(String id, bool Function() current) async {
    final previousId = activeProfileId.value;
    if (!current() ||
        id == previousId ||
        !profiles.any((profile) => profile.id == id)) {
      return;
    }
    final recent = recentProfileIds.toList()
      ..remove(id)
      ..remove(previousId);
    if (profiles.any((profile) => profile.id == previousId)) {
      recent.insert(0, previousId);
    }
    if (!await _prefs.setStringList(_recentProfilesKey, recent) ||
        !current() ||
        !await _prefs.setString(_activeProfileKey, id) ||
        !current()) {
      return;
    }
    recentProfileIds.assignAll(recent);
    activeProfileId.value = id;
  }

  Future<void> reloadFromStorage() => _loadOrMigrate();

  Future<void> deleteProfile(String id) {
    final current = captureWorkspace();
    return LocalMutationLock.run(() async {
      if (!current() ||
          profiles.length <= 1 ||
          !profiles.any((profile) => profile.id == id)) {
        return;
      }
      if (activeProfileId.value == id) {
        await _switchProfile(
          profiles.firstWhere((profile) => profile.id != id).id,
          current,
        );
        if (!current() || activeProfileId.value == id) return;
      }
      final retained = profiles.where((profile) => profile.id != id).toList();
      await TrackedPreferences.batch(() async {
        if (!await _prefs.setString(
          _profilesKey,
          jsonEncode(retained.map((profile) => profile.toJson()).toList()),
        )) {
          throw StateError('Could not remove child profile');
        }
        profiles.assignAll(retained);
        recentProfileIds.remove(id);
        await _prefs.setStringList(
          _recentProfilesKey,
          recentProfileIds.toList(),
        );
        final prefix = scopedKeyFor(id, '');
        final otherPrefixes = retained.map(
          (child) => scopedKeyFor(child.id, ''),
        );
        for (final key in _prefs.preferences.getKeys().where(
          (key) =>
              key.startsWith(prefix) &&
              !otherPrefixes.any(
                (other) =>
                    other.length > prefix.length && key.startsWith(other),
              ),
        )) {
          if (!await _prefs.remove(key)) {
            throw StateError('Could not clear removed child data');
          }
        }
      });
    });
  }

  /// Selects the most recently used other profile, falling back to another
  /// profile in list order only when no switch history exists yet.
  Future<LocalProfile?> quickSwitchProfile() async {
    if (profiles.length < 2) return null;
    final current = captureWorkspace();

    String? targetId;
    for (final id in recentProfileIds) {
      if (id != activeProfileId.value &&
          profiles.any((profile) => profile.id == id)) {
        targetId = id;
        break;
      }
    }
    targetId ??= profiles
        .firstWhere((profile) => profile.id != activeProfileId.value)
        .id;

    await switchProfile(targetId);
    return current() && activeProfileId.value == targetId
        ? activeProfile
        : null;
  }

  Future<LocalProfile?> createProfile({
    required String name,
    required String avatarId,
  }) {
    final current = captureWorkspace();
    return LocalMutationLock.run(() async {
      if (!current() || !canAddProfile || name.trim().isEmpty) return null;
      final now = DateTime.now();
      final discriminator = base64Url.encode(
        List<int>.generate(12, (_) => _profileIdRandom.nextInt(256)),
      );
      final profile = LocalProfile(
        id: 'profile_$discriminator',
        name: name.trim(),
        avatarId: AvatarFamily.fromId(avatarId).name,
        avatarPhotoPath: '',
        createdAt: now.toIso8601String(),
      );
      final updated = [...profiles, profile];
      if (!await _prefs.setString(
            _profilesKey,
            jsonEncode(updated.map((item) => item.toJson()).toList()),
          ) ||
          !current()) {
        return null;
      }
      profiles.assignAll(updated);
      await _switchProfile(profile.id, current);
      return current() ? profile : null;
    });
  }

  Future<void> updateActiveProfile({
    String? name,
    String? avatarId,
    String? avatarPhotoPath,
  }) async {
    final index = profiles.indexWhere(
      (profile) => profile.id == activeProfileId.value,
    );
    if (index < 0) return;
    profiles[index] = profiles[index].copyWith(
      name: name,
      avatarId: avatarId,
      avatarPhotoPath: avatarPhotoPath,
    );
    profiles.refresh();
    await _persistProfiles();
  }

  Future<void> _persistProfiles() => _prefs.setString(
    _profilesKey,
    jsonEncode(profiles.map((p) => p.toJson()).toList()),
  );
}
