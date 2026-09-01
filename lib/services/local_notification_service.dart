import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/sample_stories.dart';
import 'language_service.dart';
import 'profile_service.dart';
import 'progress_service.dart';
import 'settings_service.dart';

enum NotificationPermissionResult { granted, denied, unsupported }

/// Owns all Android/iOS local-notification permissions and schedules.
///
/// Nothing here requests permission during app startup. Permission prompts are
/// only triggered by [requestPermission] after the user enables a Settings
/// toggle. Existing authorised schedules are refreshed silently on launch.
class LocalNotificationService extends GetxService {
  static const _readingChannelId = 'balnadu_reading_reminders';
  static const _achievementChannelId = 'balnadu_achievements';
  static const _scheduledProfileKey = 'notifications_scheduled_profile_id';
  static const _notifiedStoriesKey = 'notifications_notified_story_ids';
  static const _scheduledStreakIdsKey = 'notifications_scheduled_streak_ids';
  static const _streakWarningHour = 20;
  static const _streakScheduleDays = 30;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  late SharedPreferences _prefs;
  late ProfileService _profiles;
  late SettingsService _settings;
  late ProgressService _progress;
  Worker? _profileWorker;
  Worker? _localeWorker;
  bool _initialized = false;
  bool _canScheduleExact = false;

  bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<LocalNotificationService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    _settings = Get.find<SettingsService>();
    _progress = Get.find<ProgressService>();

    if (!isSupported) return this;

    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (error) {
      // tz.local remains UTC only if the platform cannot report its zone.
      // Keep startup resilient; scheduling errors are also caught below.
      if (kDebugMode) {
        debugPrint('Could not resolve notification timezone: $error');
      }
    }

    // This must be a drawable, not the adaptive launcher icon in mipmap.
    // Android notification small icons are monochrome silhouettes, so a
    // dedicated drawable avoids both invalid-resource crashes and a coloured
    // launcher bitmap being rendered badly in the status bar.
    const android = AndroidInitializationSettings('ic_stat_balnadu');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    try {
      final initialized = await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: _handleNotificationTap,
      );
      _initialized = initialized ?? true;
      if (!_initialized) return this;

      if (Platform.isAndroid) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _readingChannelId,
            'Reading reminders',
            description: 'Daily story reminders and streak warnings',
            importance: Importance.high,
          ),
        );
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _achievementChannelId,
            'Stories and achievements',
            description: 'Badge unlocks and newly available stories',
            importance: Importance.high,
          ),
        );
        _canScheduleExact =
            await androidPlugin?.canScheduleExactNotifications() ?? false;
      }
    } catch (error, stackTrace) {
      // Notification delivery is optional. A platform/plugin misconfiguration
      // must never prevent the reader from opening.
      _initialized = false;
      if (kDebugMode) {
        debugPrint('Notification initialization unavailable: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      return this;
    }

    _profileWorker = ever<String>(_profiles.activeProfileId, (_) {
      Future<void>.microtask(syncActiveProfileSchedules);
    });
    _localeWorker = ever<Locale>(
      Get.find<LanguageService>().currentLocale,
      (_) => Future<void>.microtask(syncActiveProfileSchedules),
    );
    return this;
  }

  Future<NotificationPermissionResult> requestPermission({
    bool needsScheduling = false,
  }) async {
    if (!isSupported || !_initialized) {
      return NotificationPermissionResult.unsupported;
    }

    bool granted;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      granted = await android?.requestNotificationsPermission() ?? false;
      if (granted && needsScheduling) {
        _canScheduleExact =
            await android?.canScheduleExactNotifications() ?? false;
        if (!_canScheduleExact) {
          _canScheduleExact =
              await android?.requestExactAlarmsPermission() ?? false;
        }
      }
    } else {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      granted =
          await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    return granted
        ? NotificationPermissionResult.granted
        : NotificationPermissionResult.denied;
  }

  Future<bool> permissionsGranted() async {
    if (!isSupported || !_initialized) return false;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    }
    final options = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  Future<void> openSystemNotificationSettings() async {
    if (!isSupported || !_initialized) return;
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    } else {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    }
  }

  /// Called after the first Flutter frame. It never prompts: schedules are
  /// restored only when permission was previously granted.
  Future<void> syncOnLaunch() async {
    try {
      if (!await permissionsGranted()) return;
      await syncActiveProfileSchedules();
      if (_settings.newStoryNotificationsEnabled.value) {
        await checkForNewStories();
      }
    } catch (error) {
      if (kDebugMode) debugPrint('Notification launch sync failed: $error');
    }
  }

  Future<void> syncActiveProfileSchedules() async {
    try {
      if (!await permissionsGranted()) return;
      final activeId = _profiles.activeProfileId.value;
      final previousId = _prefs.getString(_scheduledProfileKey);
      if (previousId != null && previousId != activeId) {
        await _cancelDailyReminderFor(previousId);
        await _cancelStreakWarningsFor(previousId);
      }

      await _cancelDailyReminderFor(activeId);
      await _cancelStreakWarningsFor(activeId);
      if (_settings.dailyReminderEnabled.value) {
        await scheduleDailyReminder();
      }
      if (_settings.streakRiskWarningEnabled.value) {
        await scheduleStreakWarnings();
      }
      await _prefs.setString(_scheduledProfileKey, activeId);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Could not refresh notification schedules: $error');
      }
    }
  }

  Future<bool> scheduleDailyReminder() async {
    if (!await permissionsGranted()) return false;
    try {
      final profileId = _profiles.activeProfileId.value;
      await _cancelDailyReminderFor(profileId);
      final next = _nextTime(
        hour: _settings.dailyReminderHour.value,
        minute: _settings.dailyReminderMinute.value,
      );
      await _zonedSchedule(
        id: _dailyReminderId(profileId),
        title: 'notification_daily_title'.tr,
        body: 'notification_daily_body'.tr,
        scheduledDate: next,
        details: _readingDetails,
        match: DateTimeComponents.time,
      );
      return true;
    } catch (error) {
      if (kDebugMode) debugPrint('Could not schedule daily reminder: $error');
      return false;
    }
  }

  Future<void> cancelDailyReminder() =>
      _cancelDailyReminderFor(_profiles.activeProfileId.value);

  Future<bool> scheduleStreakWarnings() async {
    if (!await permissionsGranted()) return false;
    final profileId = _profiles.activeProfileId.value;
    try {
      await _cancelStreakWarningsFor(profileId);
      final now = tz.TZDateTime.now(tz.local);
      final scheduledIds = <String>[];

      for (var offset = 0; offset < _streakScheduleDays; offset++) {
        final day = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + offset,
        );
        if (offset == 0 && _progress.readOnDate(DateTime.now())) continue;
        final scheduled = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          _streakWarningHour,
        );
        if (!scheduled.isAfter(now)) continue;
        final id = _streakWarningId(profileId, day);
        await _zonedSchedule(
          id: id,
          title: 'notification_streak_title'.tr,
          body: 'notification_streak_body'.tr,
          scheduledDate: scheduled,
          details: _readingDetails,
        );
        scheduledIds.add('$id');
      }
      await _prefs.setStringList(
        _profileKey(profileId, _scheduledStreakIdsKey),
        scheduledIds,
      );
      return true;
    } catch (error) {
      await _cancelStreakWarningsFor(profileId);
      if (kDebugMode) debugPrint('Could not schedule streak warnings: $error');
      return false;
    }
  }

  Future<void> cancelStreakWarnings() =>
      _cancelStreakWarningsFor(_profiles.activeProfileId.value);

  /// The reader-progress service calls this as soon as today's first reading
  /// begins, ensuring the already-scheduled 8pm warning cannot fire that day.
  Future<void> onReadingActivityRecorded() async {
    if (!isSupported || !_initialized) return;
    try {
      final profileId = _profiles.activeProfileId.value;
      final now = tz.TZDateTime.now(tz.local);
      final id = _streakWarningId(profileId, now);
      await _plugin.cancel(id: id);
      final key = _profileKey(profileId, _scheduledStreakIdsKey);
      final ids = _prefs.getStringList(key) ?? <String>[];
      if (ids.remove('$id')) await _prefs.setStringList(key, ids);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not cancel streak warning: $error');
    }
  }

  Future<void> notifyBadgeUnlocked(String badgeName) async {
    if (!_settings.badgeNotificationsEnabled.value ||
        !await permissionsGranted()) {
      return;
    }
    try {
      await _plugin.show(
        id: _badgeNotificationId(badgeName),
        title: 'notification_badge_title'.tr,
        body: 'notification_badge_body'.trParams({'badge': badgeName}),
        notificationDetails: _achievementDetails,
        payload: 'home',
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Could not show badge notification: $error');
    }
  }

  Future<void> checkForNewStories() async {
    if (!_settings.newStoryNotificationsEnabled.value ||
        !await permissionsGranted()) {
      return;
    }
    final key = _profileKey(
      _profiles.activeProfileId.value,
      _notifiedStoriesKey,
    );
    final notified = (_prefs.getStringList(key) ?? <String>[]).toSet();
    final bundled = allStories().map((story) => story.id).toSet();
    if (bundled.difference(notified).isEmpty) return;

    try {
      await _plugin.show(
        id: _newStoryNotificationId(_profiles.activeProfileId.value),
        title: 'notification_new_story_title'.tr,
        body: 'notification_new_story_body'.tr,
        notificationDetails: _achievementDetails,
        payload: 'home',
      );
      await _prefs.setStringList(key, bundled.toList()..sort());
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Could not show new-story notification: $error');
      }
    }
  }

  Future<void> _zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    DateTimeComponents? match,
  }) async {
    final preferredMode = Platform.isAndroid && _canScheduleExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: preferredMode,
        payload: 'home',
        matchDateTimeComponents: match,
      );
    } catch (error) {
      if (preferredMode != AndroidScheduleMode.exactAllowWhileIdle) rethrow;
      _canScheduleExact = false;
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'home',
        matchDateTimeComponents: match,
      );
    }
  }

  Future<void> _cancelDailyReminderFor(String profileId) =>
      _plugin.cancel(id: _dailyReminderId(profileId));

  Future<void> _cancelStreakWarningsFor(String profileId) async {
    final key = _profileKey(profileId, _scheduledStreakIdsKey);
    for (final rawId in _prefs.getStringList(key) ?? const <String>[]) {
      final id = int.tryParse(rawId);
      if (id != null) await _plugin.cancel(id: id);
    }
    await _prefs.remove(key);
  }

  tz.TZDateTime _nextTime({required int hour, required int minute}) {
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }

  void _handleNotificationTap(NotificationResponse response) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.key.currentState != null) {
        Get.until((route) => route.isFirst);
      }
    });
  }

  String _profileKey(String profileId, String key) =>
      ProfileService.scopedKeyFor(profileId, key);

  int _stableBucket(String value, int modulus) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash % modulus;
  }

  int _dailyReminderId(String profileId) =>
      10000 + _stableBucket(profileId, 1000);

  int _newStoryNotificationId(String profileId) =>
      30000 + _stableBucket(profileId, 1000);

  int _badgeNotificationId(String badgeName) =>
      40000 + _stableBucket(badgeName, 10000);

  int _streakWarningId(String profileId, DateTime day) {
    final profilePart = _stableBucket(profileId, 1000) * 100000;
    final datePart = (day.year % 100) * 1000 + day.month * 40 + day.day;
    return 200000000 + profilePart + datePart;
  }

  static const NotificationDetails _readingDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _readingChannelId,
      'Reading reminders',
      channelDescription: 'Daily story reminders and streak warnings',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  static const NotificationDetails _achievementDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _achievementChannelId,
      'Stories and achievements',
      channelDescription: 'Badge unlocks and newly available stories',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  @override
  void onClose() {
    _profileWorker?.dispose();
    _localeWorker?.dispose();
    super.onClose();
  }
}
