import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';

import 'color_theme_test.dart' show initialize;

Finder key(String name) => find.byKey(ValueKey(name));

class _Notifications extends LocalNotificationService {
  final scheduling = Completer<bool>();
  int permissions = 0;
  int schedules = 0;
  @override
  bool get isSupported => true;
  @override
  Future<NotificationPermissionResult> requestPermission({
    bool needsScheduling = false,
  }) async {
    permissions++;
    return NotificationPermissionResult.granted;
  }

  @override
  Future<bool> scheduleStreakWarnings() {
    schedules++;
    return scheduling.future;
  }
}

Future<AppThemeService> mount(
  WidgetTester t, {
  LocalNotificationService? notifications,
}) async {
  final theme = await initialize();
  await Get.find<LanguageService>().init();
  theme.setMode(AppThemeMode.light);
  if (notifications != null) {
    Get.put<LocalNotificationService>(notifications);
  }
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(
    Obx(
      () => GetMaterialApp(
        translations: AppTranslations(),
        locale: Get.find<LanguageService>().currentLocale.value,
        theme: theme.themeData,
        home: const SettingsScreen(),
      ),
    ),
  );
  await t.pumpAndSettle();
  return theme;
}

Future<void> show(WidgetTester t, Finder target) async {
  if (target.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      target,
      250,
      scrollable: find
          .descendant(
            of: key('settings_main_scroll'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await t.ensureVisible(target);
  await t.pumpAndSettle();
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets(
    'real text size retains one live capsule across setting rebuilds',
    (t) async {
      final theme = await mount(t);
      await show(t, key('settings_text_size_0'));
      final setting = Get.find<SettingsService>();
      final page = t.state(find.byType(SettingsScreen));
      final selector = find.byWidgetPredicate(
        (widget) =>
            widget is SettingsGlassSegmentedControl &&
            widget.keyPrefix == 'settings_text_size',
      );
      final state = t.state(selector);
      final capsule = key('settings_text_size_capsule');
      await t.tap(key('settings_text_size_0'));
      await t.pumpAndSettle();
      final start = t.getRect(capsule);
      await t.tap(key('settings_text_size_1'));
      expect(setting.textSize.value, ReaderTextSize.medium);
      await t.pump();
      expect(t.getRect(capsule).left, closeTo(start.left, 1e-7));
      await t.pump(const Duration(milliseconds: 80));
      final moving = t.getRect(capsule);
      expect(moving.left, greaterThan(start.left));
      expect(moving.left, lessThan(start.left + start.width));
      await t.tap(key('settings_text_size_2'));
      await t.pump();
      expect(t.getRect(capsule).left, closeTo(moving.left, 1e-7));
      await t.pump(const Duration(milliseconds: 45));
      final reversalStart = t.getRect(capsule);
      await t.tap(key('settings_text_size_0'));
      await t.pump();
      expect(t.getRect(capsule).left, closeTo(reversalStart.left, 1e-7));
      await t.pumpAndSettle();
      expect(t.getRect(capsule).left, closeTo(start.left, 1e-7));
      expect(theme.mode.value, AppThemeMode.light);
      expect(t.state(selector), same(state));
      expect(t.state(find.byType(SettingsScreen)), same(page));
      theme.reloadFromStorage();
      expect(theme.mode.value, AppThemeMode.light);
      expect(Get.find<SettingsService>(), same(setting));
      expect(capsule, findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'real notification failure reverses to its original service state',
    (t) async {
      final notifications = _Notifications();
      await mount(t, notifications: notifications);
      final settings = Get.find<SettingsService>();
      final control = find.byWidgetPredicate(
        (widget) =>
            widget is SettingsLiquidGlassSwitch &&
            widget.keyPrefix == 'settings_streak_warning_switch',
      );
      await show(t, control);
      final native = find.descendant(
        of: control,
        matching: find.byType(Switch),
      );
      await t.tap(native);
      await t.pump();
      expect(notifications.permissions, 1);
      expect(notifications.schedules, 1);
      expect(settings.streakRiskWarningEnabled.value, isTrue);
      expect(t.widget<SettingsLiquidGlassSwitch>(control).value, isTrue);
      await t.pump(const Duration(milliseconds: 80));
      notifications.scheduling.complete(false);
      await t.pump();
      await t.pump();
      expect(settings.streakRiskWarningEnabled.value, isFalse);
      expect(t.widget<SettingsLiquidGlassSwitch>(control).value, isFalse);
      await t.pumpAndSettle();
      final track = t.getRect(key('settings_streak_warning_switch_track'));
      final thumb = t.getRect(key('settings_streak_warning_switch_thumb'));
      expect(thumb.left, closeTo(track.left + 3, .01));
      expect(notifications.permissions, 1);
      expect(notifications.schedules, 1);
      expect(
        find.text('settings_notifications_schedule_failed'.tr),
        findsOneWidget,
      );
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
