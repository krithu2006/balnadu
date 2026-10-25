import 'tracked_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_service.dart';

enum ReaderStyle { pageFlip, verticalFlow }

enum ReaderTextSize { small, medium, large }

extension ReaderTextSizeMetrics on ReaderTextSize {
  /// Absolute body font size in the Story Reader. Deliberately absolute
  /// rather than a multiplier — the old 0.85/1.0/1.2 scale produced a
  /// 15→21pt spread that was easy to miss at a glance.
  double get bodySize => switch (this) {
    ReaderTextSize.small => 14,
    ReaderTextSize.medium => 18,
    ReaderTextSize.large => 24,
  };

  /// Body size for the Story Reader specifically, which sets its prose in
  /// rounded Baloo 2 for young readers. Baloo runs optically smaller than
  /// Nunito at the same point size, and the storybook page wants a little
  /// more presence than a settings preview does — so the reader adds two
  /// points on top of [bodySize] rather than moving the shared scale, which
  /// the Comic Reader and the settings preview both continue to use.
  double get storyBodySize => bodySize + 2;

  /// Scene-title size, kept a step above the body at every setting.
  double get titleSize => switch (this) {
    ReaderTextSize.small => 19,
    ReaderTextSize.medium => 24,
    ReaderTextSize.large => 30,
  };
}

/// Line-height multiplier for reader body text, on top of whatever
/// [ReaderTextSize] is chosen. A separate axis from text size — a child who
/// finds the default line spacing cramped may still want the medium font.
enum LineSpacing { compact, normal, relaxed }

enum NarrationVoiceGender { male, female }

/// Device-local reader chrome, independent of profiles and reading progress.
@immutable
class ComicMagnifierDock {
  const ComicMagnifierDock({this.right = true, this.normalizedY = 0});
  final bool right;
  final double normalizedY;
}

extension LineSpacingMetrics on LineSpacing {
  double get heightMultiplier => switch (this) {
    LineSpacing.compact => 1.35,
    LineSpacing.normal => 1.66,
    LineSpacing.relaxed => 2.0,
  };
}

/// App-wide preferences (as opposed to [ProgressService], which tracks
/// earned progress). Backed by SharedPreferences so they survive a restart.
class SettingsService extends GetxService {
  static const appTouchFeedbackPreferenceKey =
      'device_haptic_feedback_enabled_v1';
  static const _keyComicMagnifierDock = 'device_comic_magnifier_dock_v1';
  static const _keyReaderStyle = 'settings_reader_style';
  static const _keyTextSize = 'settings_text_size';
  static const _keyAudioNarration = 'settings_audio_narration';
  static const _keyAutoplay = 'settings_autoplay_narration';
  static const _keyLineSpacing = 'settings_line_spacing';
  static const _keyDyslexiaFont = 'settings_dyslexia_font';
  static const _keyDailyReminder = 'settings_daily_reminder';
  static const _keyDailyReminderHour = 'settings_daily_reminder_hour';
  static const _keyDailyReminderMinute = 'settings_daily_reminder_minute';
  static const _keyStreakRiskWarning = 'settings_streak_risk_warning';
  static const _keyBadgeNotifications = 'settings_badge_notifications';
  static const _keyNewStoryNotifications = 'settings_new_story_notifications';
  static const _keyNarrationVoiceGender = 'settings_narration_voice_gender';
  static const _keyNarrationSpeechRate = 'settings_narration_speech_rate';
  static const _keyNarrationPitch = 'settings_narration_pitch';

  static const defaultNarrationSpeechRate = .50;
  static const defaultNarrationPitch = 1.05;
  static const defaultDailyReminderHour = 19;
  static const defaultDailyReminderMinute = 0;

  late TrackedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  /// Device-only opt-in. Never profile-scoped, tracked, exported or restored.
  final RxBool appTouchFeedbackEnabled = false.obs;

  final Rx<ReaderStyle> readerStyle = ReaderStyle.pageFlip.obs;
  final Rx<ReaderTextSize> textSize = ReaderTextSize.medium.obs;
  final RxBool audioNarrationEnabled = true.obs;
  final RxBool autoplayNarration = false.obs;
  final Rx<NarrationVoiceGender> narrationVoiceGender =
      NarrationVoiceGender.male.obs;
  final RxDouble narrationSpeechRate = defaultNarrationSpeechRate.obs;
  final RxDouble narrationPitch = defaultNarrationPitch.obs;

  /// Reading-preference axes beyond text size.
  final Rx<LineSpacing> lineSpacing = LineSpacing.normal.obs;
  final RxBool dyslexiaFriendlyFont = false.obs;

  /// Per-profile local-notification preferences. Scheduling is owned by
  /// LocalNotificationService so this class remains the single persistence
  /// source shared by Settings and the event hooks.
  final RxBool dailyReminderEnabled = false.obs;
  final RxInt dailyReminderHour = defaultDailyReminderHour.obs;
  final RxInt dailyReminderMinute = defaultDailyReminderMinute.obs;
  final RxBool streakRiskWarningEnabled = false.obs;
  final RxBool badgeNotificationsEnabled = false.obs;
  final RxBool newStoryNotificationsEnabled = false.obs;

  Future<SettingsService> init() async {
    _prefs = TrackedPreferences(await SharedPreferences.getInstance());
    _profiles = Get.find<ProfileService>();
    appTouchFeedbackEnabled.value =
        _prefs.get(appTouchFeedbackPreferenceKey) == true;
    _loadActiveProfile();
    _profileWorker = ever<String>(
      _profiles.activeProfileId,
      (_) => _loadActiveProfile(),
    );
    return this;
  }

  String _key(String key) => _profiles.scopedKey(key);

  /// The session choice applies synchronously, including Off. A failed disk
  /// write is reported to the caller without re-enabling feedback or emitting
  /// a profile/cloud change. No retry or demonstration pulse is scheduled.
  Future<bool> setAppTouchFeedbackEnabled(bool enabled) async {
    appTouchFeedbackEnabled.value = enabled;
    try {
      return await _prefs.preferences.setBool(
        appTouchFeedbackPreferenceKey,
        enabled,
      );
    } catch (_) {
      return false;
    }
  }

  ComicMagnifierDock get comicMagnifierDock {
    final stored = _prefs.getStringList(_keyComicMagnifierDock);
    if (stored == null || stored.length != 2) return const ComicMagnifierDock();
    final y = double.tryParse(stored[1]);
    if (!['left', 'right'].contains(stored[0]) || y == null || !y.isFinite) {
      return const ComicMagnifierDock();
    }
    return ComicMagnifierDock(
      right: stored[0] == 'right',
      normalizedY: y.clamp(0.0, 1.0),
    );
  }

  Future<bool> saveComicMagnifierDock(ComicMagnifierDock dock) {
    // One atomic local preference. Chrome movement must not trigger profile
    // backups/cloud sync or change another reading preference.
    return _prefs.preferences.setStringList(_keyComicMagnifierDock, [
      dock.right ? 'right' : 'left',
      dock.normalizedY.clamp(0.0, 1.0).toString(),
    ]);
  }

  void _loadActiveProfile() {
    readerStyle.value = ReaderStyle.values.firstWhere(
      (style) => style.name == _prefs.getString(_key(_keyReaderStyle)),
      orElse: () => ReaderStyle.pageFlip,
    );
    final storedSize = _prefs.getString(_key(_keyTextSize));
    textSize.value = ReaderTextSize.values.firstWhere(
      (s) => s.name == storedSize,
      orElse: () => ReaderTextSize.medium,
    );
    audioNarrationEnabled.value =
        _prefs.getBool(_key(_keyAudioNarration)) ?? true;
    autoplayNarration.value = _prefs.getBool(_key(_keyAutoplay)) ?? false;
    final storedGender = _prefs.getString(_key(_keyNarrationVoiceGender));
    final normalizedGender = storedGender == 'systemDefault'
        ? 'male'
        : storedGender;
    narrationVoiceGender.value = NarrationVoiceGender.values.firstWhere(
      (gender) => gender.name == normalizedGender,
      orElse: () => NarrationVoiceGender.male,
    );
    // Migrate the former three-way preference so this key only ever contains
    // one of the two supported gender values after the next app start.
    if (storedGender != null &&
        storedGender != narrationVoiceGender.value.name) {
      _prefs.setString(
        _key(_keyNarrationVoiceGender),
        narrationVoiceGender.value.name,
      );
    }
    narrationSpeechRate.value =
        (_prefs.getDouble(_key(_keyNarrationSpeechRate)) ??
                defaultNarrationSpeechRate)
            .clamp(.35, .70)
            .toDouble();
    narrationPitch.value =
        (_prefs.getDouble(_key(_keyNarrationPitch)) ?? defaultNarrationPitch)
            .clamp(.90, 1.20)
            .toDouble();

    final storedSpacing = _prefs.getString(_key(_keyLineSpacing));
    lineSpacing.value = LineSpacing.values.firstWhere(
      (s) => s.name == storedSpacing,
      orElse: () => LineSpacing.normal,
    );
    dyslexiaFriendlyFont.value =
        _prefs.getBool(_key(_keyDyslexiaFont)) ?? false;
    dailyReminderEnabled.value =
        _prefs.getBool(_key(_keyDailyReminder)) ?? false;
    dailyReminderHour.value =
        (_prefs.getInt(_key(_keyDailyReminderHour)) ?? defaultDailyReminderHour)
            .clamp(0, 23);
    dailyReminderMinute.value =
        (_prefs.getInt(_key(_keyDailyReminderMinute)) ??
                defaultDailyReminderMinute)
            .clamp(0, 59);
    streakRiskWarningEnabled.value =
        _prefs.getBool(_key(_keyStreakRiskWarning)) ?? false;
    badgeNotificationsEnabled.value =
        _prefs.getBool(_key(_keyBadgeNotifications)) ?? false;
    newStoryNotificationsEnabled.value =
        _prefs.getBool(_key(_keyNewStoryNotifications)) ?? false;
  }

  void setReaderStyle(ReaderStyle style) {
    readerStyle.value = style;
    _prefs.setString(_key(_keyReaderStyle), style.name);
  }

  void setTextSize(ReaderTextSize size) {
    textSize.value = size;
    _prefs.setString(_key(_keyTextSize), size.name);
  }

  void setAudioNarrationEnabled(bool value) {
    audioNarrationEnabled.value = value;
    _prefs.setBool(_key(_keyAudioNarration), value);
    if (!value && autoplayNarration.value) {
      // Autoplay doesn't make sense with narration off.
      setAutoplayNarration(false);
    }
  }

  void setAutoplayNarration(bool value) {
    autoplayNarration.value = value;
    _prefs.setBool(_key(_keyAutoplay), value);
  }

  void setNarrationVoiceGender(NarrationVoiceGender value) {
    narrationVoiceGender.value = value;
    _prefs.setString(_key(_keyNarrationVoiceGender), value.name);
  }

  void setNarrationSpeechRate(double value) {
    final normalized = value.clamp(.35, .70).toDouble();
    narrationSpeechRate.value = normalized;
    _prefs.setDouble(_key(_keyNarrationSpeechRate), normalized);
  }

  void setNarrationPitch(double value) {
    final normalized = value.clamp(.90, 1.20).toDouble();
    narrationPitch.value = normalized;
    _prefs.setDouble(_key(_keyNarrationPitch), normalized);
  }

  void setLineSpacing(LineSpacing value) {
    lineSpacing.value = value;
    _prefs.setString(_key(_keyLineSpacing), value.name);
  }

  void setDyslexiaFriendlyFont(bool value) {
    dyslexiaFriendlyFont.value = value;
    _prefs.setBool(_key(_keyDyslexiaFont), value);
  }

  void setDailyReminderEnabled(bool value) {
    dailyReminderEnabled.value = value;
    _prefs.setBool(_key(_keyDailyReminder), value);
  }

  void setDailyReminderTime({required int hour, required int minute}) {
    dailyReminderHour.value = hour.clamp(0, 23);
    dailyReminderMinute.value = minute.clamp(0, 59);
    _prefs.setInt(_key(_keyDailyReminderHour), dailyReminderHour.value);
    _prefs.setInt(_key(_keyDailyReminderMinute), dailyReminderMinute.value);
  }

  void setStreakRiskWarningEnabled(bool value) {
    streakRiskWarningEnabled.value = value;
    _prefs.setBool(_key(_keyStreakRiskWarning), value);
  }

  void setBadgeNotificationsEnabled(bool value) {
    badgeNotificationsEnabled.value = value;
    _prefs.setBool(_key(_keyBadgeNotifications), value);
  }

  void setNewStoryNotificationsEnabled(bool value) {
    newStoryNotificationsEnabled.value = value;
    _prefs.setBool(_key(_keyNewStoryNotifications), value);
  }

  Map<String, dynamic> exportBackupData() => {
    'readerStyle': readerStyle.value.name,
    'textSize': textSize.value.name,
    'audioNarrationEnabled': audioNarrationEnabled.value,
    'autoplayNarration': autoplayNarration.value,
    'narrationVoiceGender': narrationVoiceGender.value.name,
    'narrationSpeechRate': narrationSpeechRate.value,
    'narrationPitch': narrationPitch.value,
    'lineSpacing': lineSpacing.value.name,
    'dyslexiaFriendlyFont': dyslexiaFriendlyFont.value,
    'dailyReminderEnabled': dailyReminderEnabled.value,
    'dailyReminderHour': dailyReminderHour.value,
    'dailyReminderMinute': dailyReminderMinute.value,
    'streakRiskWarningEnabled': streakRiskWarningEnabled.value,
    'badgeNotificationsEnabled': badgeNotificationsEnabled.value,
    'newStoryNotificationsEnabled': newStoryNotificationsEnabled.value,
  };

  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    readerStyle.value = ReaderStyle.values.byName(
      data['readerStyle'] as String? ?? 'pageFlip',
    );
    textSize.value = ReaderTextSize.values.byName(data['textSize'] as String);
    audioNarrationEnabled.value = data['audioNarrationEnabled'] as bool;
    autoplayNarration.value = data['autoplayNarration'] as bool;
    narrationVoiceGender.value = NarrationVoiceGender.values.byName(
      data['narrationVoiceGender'] as String,
    );
    narrationSpeechRate.value = data['narrationSpeechRate'] as double;
    narrationPitch.value = data['narrationPitch'] as double;
    lineSpacing.value = LineSpacing.values.byName(
      data['lineSpacing'] as String,
    );
    dyslexiaFriendlyFont.value = data['dyslexiaFriendlyFont'] as bool;
    dailyReminderEnabled.value = data['dailyReminderEnabled'] as bool;
    dailyReminderHour.value = data['dailyReminderHour'] as int;
    dailyReminderMinute.value = data['dailyReminderMinute'] as int;
    streakRiskWarningEnabled.value = data['streakRiskWarningEnabled'] as bool;
    badgeNotificationsEnabled.value = data['badgeNotificationsEnabled'] as bool;
    newStoryNotificationsEnabled.value =
        data['newStoryNotificationsEnabled'] as bool;

    await Future.wait([
      _prefs.setString(_key(_keyReaderStyle), readerStyle.value.name),
      _prefs.setString(_key(_keyTextSize), textSize.value.name),
      _prefs.setBool(_key(_keyAudioNarration), audioNarrationEnabled.value),
      _prefs.setBool(_key(_keyAutoplay), autoplayNarration.value),
      _prefs.setString(
        _key(_keyNarrationVoiceGender),
        narrationVoiceGender.value.name,
      ),
      _prefs.setDouble(
        _key(_keyNarrationSpeechRate),
        narrationSpeechRate.value,
      ),
      _prefs.setDouble(_key(_keyNarrationPitch), narrationPitch.value),
      _prefs.setString(_key(_keyLineSpacing), lineSpacing.value.name),
      _prefs.setBool(_key(_keyDyslexiaFont), dyslexiaFriendlyFont.value),
      _prefs.setBool(_key(_keyDailyReminder), dailyReminderEnabled.value),
      _prefs.setInt(_key(_keyDailyReminderHour), dailyReminderHour.value),
      _prefs.setInt(_key(_keyDailyReminderMinute), dailyReminderMinute.value),
      _prefs.setBool(
        _key(_keyStreakRiskWarning),
        streakRiskWarningEnabled.value,
      ),
      _prefs.setBool(
        _key(_keyBadgeNotifications),
        badgeNotificationsEnabled.value,
      ),
      _prefs.setBool(
        _key(_keyNewStoryNotifications),
        newStoryNotificationsEnabled.value,
      ),
    ]);
  }

  void reloadFromStorage() => _loadActiveProfile();

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }
}
