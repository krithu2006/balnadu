import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/sample_stories.dart';
import 'auth_service.dart';
import 'cloud_sync_service.dart';
import 'language_service.dart';
import 'native_notification_policy.dart';
import 'parent_service.dart';
import 'profile_service.dart';
import 'progress_service.dart';
import 'settings_service.dart';

enum NotificationPermissionResult { granted, denied, unsupported }

/// Owns native delivery. This service has no dependency on in-app history.
class LocalNotificationService extends GetxService with WidgetsBindingObserver {
  static const _readingChannelId = 'balnadu_reading_reminders';
  static const _achievementChannelId = 'balnadu_achievements';
  static const _activeOwnerKey = 'native_notices_active_owner_v1';
  static const _activeTokenKey = 'native_notices_active_token_v1';
  static const _streakHour = 20;
  static const _streakDays = 7;

  LocalNotificationService({
    TargetPlatform? platform,
    Future<String> Function()? resolveZone,
  }) : _platform = platform ?? _nativePlatform,
       _resolveZone = resolveZone ?? _systemZone;

  final _plugin = FlutterLocalNotificationsPlugin();
  final TargetPlatform? _platform;
  final Future<String> Function() _resolveZone;
  final androidPermission = RxnBool();
  final pendingTap = Rxn<NativeNoticeTap>();
  final _workers = <Worker>[];
  late SharedPreferences _prefs;
  late ProfileService _profiles;
  late SettingsService _settings;
  late ProgressService _progress;
  bool _initialized = false;
  bool _bound = false;
  bool _prompting = false;
  bool _declined = false;
  Completer<bool>? _permissionResume;
  bool _permissionLostFocus = false;
  Timer? _permissionResumeTimer;
  DateTime? _tapReceivedAt;
  String? _lastTapPayload;
  bool _tapDeliveryInFlight = false;
  NativeNoticeScope? _observedScope;
  bool _hasObservedOwner = false;
  int _scopeEpoch = 0;
  String? _lastSchedule;
  Future<void> _tail = Future.value();

  static TargetPlatform? get _nativePlatform {
    if (kIsWeb) return null;
    if (Platform.isAndroid) return TargetPlatform.android;
    if (Platform.isIOS) return TargetPlatform.iOS;
    return null;
  }

  bool get _android => _platform == TargetPlatform.android;
  bool get _ios => _platform == TargetPlatform.iOS;
  bool get isSupported => !kIsWeb && (_android || _ios);
  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  ParentService? get _parent =>
      Get.isRegistered<ParentService>() ? Get.find<ParentService>() : null;
  AuthService? get _auth =>
      Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
  CloudSyncService? get _cloud => Get.isRegistered<CloudSyncService>()
      ? Get.find<CloudSyncService>()
      : null;

  NativeNoticeScope? get _scope {
    final auth = _auth;
    if ((auth != null && !auth.canEnter) ||
        _cloud?.contextReady.value == false) {
      return null;
    }
    final account = auth?.account.value;
    final uid = account?.uid;
    final child = _profiles.activeProfileId.value;
    if (child.isEmpty || (account != null && (uid == null || uid.isEmpty))) {
      return null;
    }
    return (uid: uid, child: child);
  }

  bool get schedulesPaused {
    final parent = _parent;
    return parent != null &&
        pauseScheduledNotices(
          parent.quietHoursEnabled.value,
          parent.quietHoursStart.value,
          parent.quietHoursEnd.value,
        );
  }

  bool get _quietNow {
    final parent = _parent;
    return parent != null &&
        (parent.quietHoursActive.value ||
            parent.isInsideQuietHours(DateTime.now()));
  }

  static Future<String> _systemZone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  Future<LocalNotificationService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    _settings = Get.find<SettingsService>();
    _progress = Get.find<ProgressService>();
    if (!isSupported) return this;

    tz_data.initializeTimeZones();
    try {
      _initialized =
          await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('ic_stat_balnadu'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
            onDidReceiveNotificationResponse: _handleNotificationTap,
          ) ??
          true;
      if (_initialized) {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        final response = launch?.notificationResponse;
        if (launch?.didNotificationLaunchApp == true && response != null) {
          _handleNotificationTap(response);
        }
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Native notification initialization incomplete');
      }
    }
    return this;
  }

  /// Called once the existing parent, auth and workspace services are registered.
  void bindContext() {
    if (_bound || !_initialized) return;
    _bound = true;
    WidgetsBinding.instance.addObserver(this);
    final parent = _parent;
    final auth = _auth;
    final cloud = _cloud;
    _observedScope = _scope;
    _hasObservedOwner = _observedScope != null;
    _workers.add(
      everAll(
        [
          _profiles.activeProfileId,
          Get.find<LanguageService>().currentLocale,
          if (parent != null) ...[
            parent.quietHoursEnabled,
            parent.quietHoursStart,
            parent.quietHoursEnd,
            parent.quietHoursActive,
          ],
          if (auth != null) ...[
            auth.account,
            auth.resolved,
            auth.guest,
            auth.signInAgainRequired,
          ],
          if (cloud != null) cloud.contextReady,
        ],
        (_) {
          final owner = _scope;
          if (owner != _observedScope) {
            _observedScope = owner;
            _scopeEpoch++;
            if (owner == null && _hasObservedOwner) {
              unawaited(
                _serialize(() async {
                  try {
                    await _retire();
                  } catch (_) {
                    if (kDebugMode) {
                      debugPrint('Native notification cleanup failed');
                    }
                  }
                }),
              );
            }
          }
          _hasObservedOwner |= owner != null;
          unawaited(syncOnLaunch());
        },
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final prompt = _permissionResume;
    if (state != AppLifecycleState.resumed) {
      _permissionLostFocus = prompt != null;
      _permissionResumeTimer?.cancel();
      return;
    }
    if (prompt != null && _permissionLostFocus && !prompt.isCompleted) {
      _permissionResumeTimer?.cancel();
      _permissionResumeTimer = Timer(
        const Duration(milliseconds: 600),
        () async {
          final allowed = await permissionsGranted();
          if (identical(_permissionResume, prompt) && !prompt.isCompleted) {
            prompt.complete(allowed);
          }
        },
      );
    }
    unawaited(syncOnLaunch());
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final work = _tail.then((_) => action());
    _tail = work.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return work;
  }

  Future<NotificationPermissionResult> requestPermission({
    bool needsScheduling = false,
  }) async {
    if (!isSupported || !_initialized) {
      return NotificationPermissionResult.unsupported;
    }
    if (_parent?.canManage == false || _prompting || _scope == null) {
      return NotificationPermissionResult.denied;
    }
    final owner = _scope;
    final epoch = _scopeEpoch;
    final parent = _parent;
    final authorized = parent?.captureTarget(
      includeSession: parent.pinLockEnabled.value,
    );
    bool current() =>
        owner == _scope &&
        epoch == _scopeEpoch &&
        (authorized?.call() ?? true) &&
        _parent?.canManage != false;
    _prompting = true;
    try {
      if (await permissionsGranted()) {
        return current()
            ? NotificationPermissionResult.granted
            : NotificationPermissionResult.denied;
      }
      if (_declined || !current()) {
        return NotificationPermissionResult.denied;
      }
      final granted = _android
          ? await _requestAndroidPermission()
          : await _plugin
                    .resolvePlatformSpecificImplementation<
                      IOSFlutterLocalNotificationsPlugin
                    >()
                    ?.requestPermissions(
                      alert: true,
                      badge: false,
                      sound: false,
                    ) ??
                false;
      _declined = !granted;
      if (_android) androidPermission.value = granted;
      return granted && current()
          ? NotificationPermissionResult.granted
          : NotificationPermissionResult.denied;
    } catch (_) {
      return NotificationPermissionResult.denied;
    } finally {
      _prompting = false;
    }
  }

  Future<bool> _requestAndroidPermission() async {
    final android = _androidPlugin;
    if (android == null) return false;
    final resumed = _permissionResume = Completer<bool>();
    _permissionLostFocus = false;
    try {
      // The system can dismiss the permission UI without a prompt reply.
      final reply = android.requestNotificationsPermission();
      return await Future.any([
        reply.then((allowed) => allowed ?? false),
        resumed.future,
      ]).timeout(const Duration(minutes: 2), onTimeout: permissionsGranted);
    } finally {
      _permissionResume = null;
      _permissionResumeTimer?.cancel();
    }
  }

  Future<bool> permissionsGranted() async {
    if (!isSupported || !_initialized) return false;
    try {
      if (_android) {
        final allowed =
            await _androidPlugin?.areNotificationsEnabled() ?? false;
        androidPermission.value = allowed;
        if (allowed) _declined = false;
        return allowed;
      }
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openSystemNotificationSettings() async {
    if (!isSupported || !_initialized || _parent?.canManage == false) return;
    if (_android) {
      await _androidPlugin?.openAppNotificationSettings();
    } else {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.openAppNotificationSettings();
    }
  }

  Future<void> syncOnLaunch() async {
    if (!_initialized) return;
    await syncActiveProfileSchedules();
    if (_settings.newStoryNotificationsEnabled.value) {
      await checkForNewStories();
    }
  }

  Future<void> _retire() async {
    _lastSchedule = null;
    await _prefs.remove(_activeTokenKey);
    await _prefs.remove(_activeOwnerKey);
    await _plugin.cancelAll();
  }

  Future<String?> _tokenFor(NativeNoticeScope? owner) async {
    if (owner == null) return null;
    if (owner != _scope) return null;
    final key = nativeNoticeScopeKey(owner);
    final oldToken = _prefs.getString(_activeTokenKey);
    if (_prefs.getString(_activeOwnerKey) == key &&
        NativeNoticeTap.decode('v1:reading:$oldToken') != null) {
      return oldToken;
    }
    // First release migration also removes schedules and shade entries with legacy IDs.
    await _retire();
    if (owner != _scope) return null;
    final random = Random.secure();
    final token = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    if (!await _prefs.setString(_activeOwnerKey, key) ||
        !await _prefs.setString(_activeTokenKey, token)) {
      return null;
    }
    return token;
  }

  Future<void> syncActiveProfileSchedules() async {
    await _schedule();
  }

  Future<bool> scheduleDailyReminder() => _schedule(forceDaily: true);
  Future<bool> scheduleStreakWarnings() => _schedule(forceStreak: true);
  Future<void> cancelDailyReminder() async {
    await _schedule(skipDaily: true);
  }

  Future<void> cancelStreakWarnings() async {
    await _schedule(skipStreak: true);
  }

  Future<bool> _schedule({
    bool forceDaily = false,
    bool forceStreak = false,
    bool skipDaily = false,
    bool skipStreak = false,
  }) {
    if (!_initialized ||
        ((forceDaily || forceStreak) && _parent?.canManage == false)) {
      return Future.value(false);
    }
    final owner = _scope;
    final epoch = _scopeEpoch;
    bool current() => epoch == _scopeEpoch && owner == _scope;
    return _serialize(() async {
      if (!current()) return false;
      try {
        final token = await _tokenFor(owner);
        if (token == null || !current()) return false;
        final allowed = await permissionsGranted();
        final locale =
            Get.find<LanguageService>().currentLocale.value.languageCode;
        await _refreshChannels(locale);
        if (!current()) return false;
        if (!allowed || schedulesPaused) {
          if (_lastSchedule != 'paused') {
            if (allowed) {
              await _plugin.cancelAllPendingNotifications();
            } else {
              await _plugin.cancelAll();
            }
          }
          _lastSchedule = allowed ? 'paused' : null;
          return allowed;
        }
        final zone = tz.getLocation(await _resolveZone());
        if (!current() || schedulesPaused) return false;
        final now = tz.TZDateTime.now(zone);
        final daily =
            !skipDaily && (forceDaily || _settings.dailyReminderEnabled.value);
        final streak =
            !daily &&
            !skipStreak &&
            (forceStreak || _settings.streakRiskWarningEnabled.value);
        final hour = _settings.dailyReminderHour.value;
        final minute = _settings.dailyReminderMinute.value;
        final scheduleKey =
            '$token:$locale:${zone.name}:$daily:$streak:$hour:$minute:'
            '${streak ? _dateKey(now) : ''}';
        if (_lastSchedule == scheduleKey) return true;
        _lastSchedule = null;
        await _plugin.cancelAllPendingNotifications();
        final jobs = <(String, tz.TZDateTime, DateTimeComponents?)>[
          if (daily)
            ('daily', nextReminder(now, hour, minute), DateTimeComponents.time),
          if (streak)
            for (var offset = 0; offset < _streakDays; offset++)
              if (offset != 0 || !_progress.readOnDate(DateTime.now()))
                if (tz.TZDateTime(
                      zone,
                      now.year,
                      now.month,
                      now.day + offset,
                      _streakHour,
                    )
                    case final date when date.isAfter(now))
                  ('streak:${_dateKey(date)}', date, null),
        ];
        for (final (event, date, match) in jobs) {
          if (!current() || schedulesPaused) {
            await _plugin.cancelAllPendingNotifications();
            return false;
          }
          await _plugin.zonedSchedule(
            id: nativeNoticeId(token, event),
            title: 'notification_daily_title'.tr,
            body:
                (event == 'daily'
                        ? 'notification_daily_body'
                        : 'notification_streak_body')
                    .tr,
            scheduledDate: date,
            notificationDetails: _details(NativeNoticeKind.reading),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: NativeNoticeTap(NativeNoticeKind.reading, token).encode(),
            matchDateTimeComponents: match,
          );
        }
        if (!current() || schedulesPaused) {
          await _plugin.cancelAllPendingNotifications();
          return false;
        }
        _lastSchedule = scheduleKey;
        return true;
      } catch (_) {
        _lastSchedule = null;
        try {
          await _plugin.cancelAllPendingNotifications();
        } catch (_) {}
        if (kDebugMode) debugPrint('Native reminder reconciliation failed');
        return false;
      }
    });
  }

  String _dateKey(DateTime day) => '${day.year}-${day.month}-${day.day}';

  Future<void> onReadingActivityRecorded() async {
    if (!_initialized) return;
    final owner = _scope;
    await _serialize(() async {
      if (owner != _scope) return;
      try {
        final token = _prefs.getString(_activeTokenKey);
        if (owner == null ||
            token == null ||
            _prefs.getString(_activeOwnerKey) != nativeNoticeScopeKey(owner)) {
          return;
        }
        await _plugin.cancel(
          id: nativeNoticeId(token, 'streak:${_dateKey(DateTime.now())}'),
        );
      } catch (_) {
        if (kDebugMode) debugPrint('Native reminder cancellation failed');
      }
    });
  }

  Future<void> notifyBadgeUnlocked(String badgeName) =>
      _post(NativeNoticeKind.achievement);

  Future<void> checkForNewStories() => _post(NativeNoticeKind.library);

  Future<void> cancelUpdate(NativeNoticeKind kind) async {
    if (!_initialized || kind == NativeNoticeKind.reading) return;
    final owner = _scope;
    await _serialize(() async {
      if (owner == null ||
          owner != _scope ||
          _enabled(kind) ||
          _prefs.getString(_activeOwnerKey) != nativeNoticeScopeKey(owner)) {
        return;
      }
      final token = _prefs.getString(_activeTokenKey);
      if (token == null) return;
      try {
        await _plugin.cancel(id: nativeNoticeId(token, kind.name));
      } catch (_) {
        if (kDebugMode) debugPrint('Native update cancellation failed');
      }
    });
  }

  Future<void> _post(NativeNoticeKind kind) async {
    if (!_initialized) return;
    final owner = _scope;
    if (owner == null) return;
    final epoch = _scopeEpoch;
    final suppressedAtSource = _quietNow;
    bool current() => epoch == _scopeEpoch && owner == _scope && _enabled(kind);
    await _serialize(() async {
      if (!current()) return;
      try {
        if (kind == NativeNoticeKind.library) {
          final key =
              'native_notice_catalogue_v1.${nativeNoticeScopeKey(owner)}';
          final ids = allStories().map((story) => story.id).toSet();
          final old = _prefs.getStringList(key)?.toSet();
          if (old == null || old.isEmpty) {
            await _prefs.setStringList(key, ids.toList());
            return;
          }
          if (old.containsAll(ids)) return;
          if (!await _prefs.setStringList(key, {...old, ...ids}.toList())) {
            return;
          }
        }
        if (suppressedAtSource ||
            _quietNow ||
            !current() ||
            !await permissionsGranted()) {
          return;
        }
        final token = await _tokenFor(owner);
        if (token == null || _quietNow || !current()) return;
        final badge = kind == NativeNoticeKind.achievement;
        await _plugin.show(
          id: nativeNoticeId(token, kind.name),
          title:
              (badge
                      ? 'notification_badge_title'
                      : 'notification_new_story_title')
                  .tr,
          body:
              (badge
                      ? 'native_achievement_generic'
                      : 'notification_new_story_body')
                  .tr,
          notificationDetails: _details(kind),
          payload: NativeNoticeTap(kind, token).encode(),
        );
      } catch (_) {
        if (kDebugMode) debugPrint('Native notification posting failed');
      }
    });
  }

  bool _enabled(NativeNoticeKind kind) => switch (kind) {
    NativeNoticeKind.reading =>
      !schedulesPaused &&
          (_settings.dailyReminderEnabled.value ||
              _settings.streakRiskWarningEnabled.value),
    NativeNoticeKind.achievement => _settings.badgeNotificationsEnabled.value,
    NativeNoticeKind.library => _settings.newStoryNotificationsEnabled.value,
  };

  void _handleNotificationTap(NotificationResponse response) {
    final tap = NativeNoticeTap.decode(response.payload);
    if (tap == null || _tapDeliveryInFlight) return;
    final now = DateTime.now();
    if (_lastTapPayload == tap.encode() &&
        _tapReceivedAt != null &&
        now.difference(_tapReceivedAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastTapPayload = tap.encode();
    _tapReceivedAt = now;
    pendingTap.value = tap;
  }

  Future<void> deliverTap(Future<void> Function(NativeNoticeKind) open) async {
    final tap = pendingTap.value;
    final owner = _scope;
    if (tap == null || owner == null || _tapDeliveryInFlight) return;
    final received = _tapReceivedAt;
    final epoch = _scopeEpoch;
    _tapDeliveryInFlight = true;
    pendingTap.value = null;
    try {
      bool allowed() =>
          epoch == _scopeEpoch &&
          owner == _scope &&
          !_quietNow &&
          _enabled(tap.kind) &&
          _prefs.getString(_activeOwnerKey) == nativeNoticeScopeKey(owner) &&
          _prefs.getString(_activeTokenKey) == tap.token;
      if (received != null &&
          DateTime.now().difference(received) < const Duration(seconds: 45) &&
          allowed() &&
          await permissionsGranted() &&
          allowed()) {
        await open(tap.kind);
      }
    } finally {
      _tapDeliveryInFlight = false;
    }
  }

  String? _channelLocale;
  Future<void> _refreshChannels(String locale) async {
    if (!_android || _channelLocale == locale) return;
    await _androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        _readingChannelId,
        'native_reading_channel'.tr,
        description: 'native_reading_channel_description'.tr,
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
    await _androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        _achievementChannelId,
        'native_updates_channel'.tr,
        description: 'native_updates_channel_description'.tr,
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
    _channelLocale = locale;
  }

  NotificationDetails _details(NativeNoticeKind kind) {
    final reading = kind == NativeNoticeKind.reading;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        reading ? _readingChannelId : _achievementChannelId,
        (reading ? 'native_reading_channel' : 'native_updates_channel').tr,
        channelDescription:
            (reading
                    ? 'native_reading_channel_description'
                    : 'native_updates_channel_description')
                .tr,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        visibility: NotificationVisibility.private,
        playSound: false,
        enableVibration: false,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: false,
      ),
    );
  }

  @override
  void onClose() {
    if (_bound) WidgetsBinding.instance.removeObserver(this);
    _permissionResumeTimer?.cancel();
    final prompt = _permissionResume;
    if (prompt != null && !prompt.isCompleted) prompt.complete(false);
    for (final worker in _workers) {
      worker.dispose();
    }
    super.onClose();
  }
}
