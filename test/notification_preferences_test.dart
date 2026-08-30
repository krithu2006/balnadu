import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => SettingsService().init());
  });

  tearDown(Get.reset);

  test('notification preferences have safe opt-in defaults', () {
    final settings = Get.find<SettingsService>();
    expect(settings.dailyReminderEnabled.value, isFalse);
    expect(settings.dailyReminderHour.value, 19);
    expect(settings.dailyReminderMinute.value, 0);
    expect(settings.streakRiskWarningEnabled.value, isFalse);
    expect(settings.badgeNotificationsEnabled.value, isFalse);
    expect(settings.newStoryNotificationsEnabled.value, isFalse);
  });

  test('all notification preferences are isolated per profile', () async {
    final profiles = Get.find<ProfileService>();
    final settings = Get.find<SettingsService>();
    final firstId = profiles.activeProfileId.value;

    settings.setDailyReminderEnabled(true);
    settings.setDailyReminderTime(hour: 7, minute: 45);
    settings.setStreakRiskWarningEnabled(true);
    settings.setBadgeNotificationsEnabled(true);
    settings.setNewStoryNotificationsEnabled(true);

    final second = await profiles.createProfile(
      name: 'Second',
      avatarId: 'lion',
    );
    expect(second, isNotNull);
    expect(settings.dailyReminderEnabled.value, isFalse);
    expect(settings.dailyReminderHour.value, 19);
    expect(settings.dailyReminderMinute.value, 0);
    expect(settings.streakRiskWarningEnabled.value, isFalse);
    expect(settings.badgeNotificationsEnabled.value, isFalse);
    expect(settings.newStoryNotificationsEnabled.value, isFalse);

    settings.setDailyReminderTime(hour: 21, minute: 10);
    settings.setBadgeNotificationsEnabled(true);

    await profiles.switchProfile(firstId);
    expect(settings.dailyReminderEnabled.value, isTrue);
    expect(settings.dailyReminderHour.value, 7);
    expect(settings.dailyReminderMinute.value, 45);
    expect(settings.streakRiskWarningEnabled.value, isTrue);
    expect(settings.badgeNotificationsEnabled.value, isTrue);
    expect(settings.newStoryNotificationsEnabled.value, isTrue);

    await profiles.switchProfile(second!.id);
    expect(settings.dailyReminderEnabled.value, isFalse);
    expect(settings.dailyReminderHour.value, 21);
    expect(settings.dailyReminderMinute.value, 10);
    expect(settings.streakRiskWarningEnabled.value, isFalse);
    expect(settings.badgeNotificationsEnabled.value, isTrue);
    expect(settings.newStoryNotificationsEnabled.value, isFalse);
  });
}
