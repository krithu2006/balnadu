import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/in_app_notifications.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/native_notification_policy.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/fake_auth_backend.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger = binding.defaultBinaryMessenger;
  final scheduled = <int, Map<Object?, Object?>>{};
  final posted = <int, Map<Object?, Object?>>{};
  final channels = <String, Map<Object?, Object?>>{};
  late LocalNotificationService service;
  late SettingsService settings;
  late ParentService parent;
  late ProfileService profiles;
  late AuthService auth;
  late bool allowed;
  late bool grant;
  late int prompts;
  late int scheduleCalls;
  Completer<bool>? pendingPermission;
  late String zone;
  String? launchPayload;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    SharedPreferences.setMockInitialValues({});
    scheduled.clear();
    posted.clear();
    channels.clear();
    allowed = true;
    grant = false;
    prompts = 0;
    scheduleCalls = 0;
    pendingPermission = null;
    zone = 'Asia/Kolkata';
    launchPayload = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'getNotificationAppLaunchDetails':
          return {
            'notificationLaunchedApp': launchPayload != null,
            if (launchPayload != null)
              'notificationResponse': {
                'notificationResponseType': 0,
                'payload': launchPayload,
              },
          };
        case 'areNotificationsEnabled':
          return allowed;
        case 'requestNotificationsPermission':
          prompts++;
          if (pendingPermission case final pending?) return pending.future;
          return allowed = grant;
        case 'createNotificationChannel':
          final args = call.arguments as Map<Object?, Object?>;
          channels[args['id']! as String] = args;
        case 'zonedSchedule':
          scheduleCalls++;
          final args = call.arguments as Map<Object?, Object?>;
          scheduled[args['id']! as int] = args;
        case 'cancel':
          scheduled.remove(call.arguments);
          posted.remove(call.arguments);
        case 'cancelAll':
          scheduled.clear();
          posted.clear();
        case 'cancelAllPendingNotifications':
          scheduled.clear();
        case 'show':
          final args = call.arguments as Map<Object?, Object?>;
          posted[args['id']! as int] = args;
        default:
          throw StateError('Unexpected native call ${call.method}');
      }
      return null;
    });
    profiles = await Get.putAsync(() => ProfileService().init());
    Get.addTranslations(AppTranslations().keys);
    await Get.putAsync(() => LanguageService().init());
    settings = await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    parent = await Get.putAsync(() => ParentService().init());
    auth = Get.put(AuthService(backend: FakeAuthBackend()));
    auth.resolved.value = true;
    auth.guest.value = true;
    service = await Get.putAsync(
      () => LocalNotificationService(
        platform: TargetPlatform.android,
        resolveZone: () async => zone,
      ).init(),
    );
    service.bindContext();
  });

  tearDown(() {
    Get.reset();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'explicit permission prompt, dismissal, OS grant and revocation',
    () async {
      allowed = false;
      await service.syncOnLaunch();
      expect(service.androidPermission.value, isFalse);
      expect(prompts, 0);
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.denied,
      );
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.denied,
      );
      expect(prompts, 1);
      allowed = true;
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.granted,
      );
      settings.setDailyReminderEnabled(true);
      await service.syncOnLaunch();
      expect(scheduled, hasLength(1));
      allowed = false;
      await service.syncOnLaunch();
      expect(scheduled, isEmpty);
      expect(service.androidPermission.value, isFalse);
      expect(prompts, 1);
    },
  );

  test(
    'a locked parent gate prevents even an explicit native prompt',
    () async {
      allowed = false;
      grant = true;
      await parent.setPin('8475');
      await parent.setPinLockEnabled(true);
      parent.endDashboardSession();
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.denied,
      );
      expect(prompts, 0);
      expect(await parent.verifyPin('8475'), isTrue);
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.granted,
      );
      expect(prompts, 1);
    },
  );

  test(
    'resuming without a native permission reply releases the prompt',
    () async {
      allowed = false;
      final native = pendingPermission = Completer<bool>();
      final request = service.requestPermission();
      await Future<void>.delayed(Duration.zero);
      expect(prompts, 1);
      service.didChangeAppLifecycleState(AppLifecycleState.inactive);
      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(await request, NotificationPermissionResult.denied);
      native.complete(false);
      allowed = true;
      expect(
        await service.requestPermission(),
        NotificationPermissionResult.granted,
      );
    },
  );

  test(
    'one inexact reminder, stable ID, locale and timezone reconciliation',
    () async {
      settings.setDailyReminderTime(hour: 9, minute: 17);
      settings.setDailyReminderEnabled(true);
      settings.setStreakRiskWarningEnabled(true);
      await service.syncOnLaunch();
      final original = scheduled.values.single;
      final id = scheduled.keys.single;
      expect(original['scheduledDateTime'], contains('09:17'));
      expect(
        (original['platformSpecifics'] as Map)['scheduleMode'],
        'inexactAllowWhileIdle',
      );
      expect(scheduleCalls, 1);
      await service.syncOnLaunch();
      expect(scheduleCalls, 1);
      zone = 'America/New_York';
      Get.find<LanguageService>().setLanguage(LanguageService.hindi);
      await service.syncOnLaunch();
      final updated = scheduled[id]!;
      expect(updated['timeZoneName'], zone);
      expect(updated['scheduledDateTime'], contains('09:17'));
      expect(updated['title'], 'बालनाडु में पढ़ने का समय');
      expect(
        channels['balnadu_reading_reminders']?['name'],
        'पढ़ने के रिमाइंडर',
      );
      Get.find<LanguageService>().setLanguage(LanguageService.kannada);
      await service.syncOnLaunch();
      expect(scheduled[id]?['title'], 'ಬಾಲನಾಡು ಓದುವ ಸಮಯ');
      settings.setDailyReminderEnabled(false);
      settings.setStreakRiskWarningEnabled(false);
      await service.cancelDailyReminder();
      expect(scheduled, isEmpty);
    },
  );

  test(
    'same-day and overnight quiet ranges cancel alarms regardless of their time',
    () async {
      settings.setDailyReminderEnabled(true);
      settings.setBadgeNotificationsEnabled(true);
      await service.syncOnLaunch();
      expect(scheduled, hasLength(1));
      final now = DateTime.now();
      final currentMinute = now.hour * 60 + now.minute;
      await parent.setQuietHoursRange(
        start: (currentMinute + 1439) % 1440,
        end: (currentMinute + 2) % 1440,
      );
      await parent.setQuietHoursEnabled(true);
      await service.syncOnLaunch();
      expect(scheduled, isEmpty);
      await service.notifyBadgeUnlocked('Private synthetic badge');
      expect(posted, isEmpty);
      await parent.setQuietHoursRange(start: 20 * 60, end: 7 * 60);
      await service.syncOnLaunch();
      expect(scheduled, isEmpty);
      await parent.setQuietHoursEnabled(false);
      await service.syncOnLaunch();
      expect(scheduled, hasLength(1));
      expect(posted, isEmpty);
    },
  );

  test(
    'rapid profile changes and account changes replace the scope without overlap',
    () async {
      final first = profiles.activeProfileId.value;
      settings.setDailyReminderEnabled(true);
      await service.syncOnLaunch();
      final old = scheduled.values.single['payload'];
      final other = (await profiles.createProfile(
        name: 'Synthetic B',
        avatarId: 'cat',
      ))!;
      await service.syncOnLaunch();
      expect(scheduled, isEmpty);
      await Future.wait([
        profiles.switchProfile(first),
        profiles.switchProfile(other.id),
        profiles.switchProfile(first),
      ]);
      await service.syncOnLaunch();
      expect(scheduled.values.single['payload'], isNot(old));
      final guest = scheduled.values.single['payload'];
      auth.account.value = const ParentAccount(uid: 'synthetic-review-uid');
      await service.syncOnLaunch();
      final account = scheduled.values.single['payload'];
      expect(account, isNot(guest));
      expect(account, isNot(contains('synthetic-review-uid')));
      auth.account.value = null;
      auth.guest.value = false;
      await service.syncOnLaunch();
      expect(scheduled, isEmpty);
    },
  );

  test(
    'generic achievement stays separate from inbox and cold tap is consumed once',
    () async {
      final inbox = Get.put(
        InAppNotifications(await SharedPreferences.getInstance(), profiles),
      );
      settings.setBadgeNotificationsEnabled(true);
      await service.notifyBadgeUnlocked('Private synthetic achievement name');
      await service.notifyBadgeUnlocked('Private synthetic achievement name');
      expect(
        posted.values.single['body'],
        isNot(contains('Private synthetic')),
      );
      expect(inbox.entries, isEmpty);
      launchPayload = posted.values.single['payload'] as String;
      final cold = await LocalNotificationService(
        platform: TargetPlatform.android,
      ).init();
      final destinations = <NativeNoticeKind>[];
      await cold.deliverTap((kind) async => destinations.add(kind));
      await cold.deliverTap((kind) async => destinations.add(kind));
      expect(destinations, [NativeNoticeKind.achievement]);
      await profiles.createProfile(name: 'Synthetic B', avatarId: 'cat');
      await service.syncOnLaunch();
      expect(posted, isEmpty);
      final stale = await LocalNotificationService(
        platform: TargetPlatform.android,
      ).init();
      await stale.deliverTap((kind) async => destinations.add(kind));
      expect(destinations, [NativeNoticeKind.achievement]);
    },
  );
}
