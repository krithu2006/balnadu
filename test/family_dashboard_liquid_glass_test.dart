import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';

Future<void> _prepareDashboard() async {
  SharedPreferences.setMockInitialValues({'profile_switch_hint_seen_v1': true});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => SettingsService().init());
  Get.find<SettingsService>().setAudioNarrationEnabled(false);
  await Get.putAsync(() => ProgressService().init());
  final progress = Get.find<ProgressService>();
  progress.earlyBirdAchieved.value = true;
  progress.nightOwlAchieved.value = true;
  progress.earnedBadgeIds.addAll({'early_bird', 'night_owl'});
  await Get.putAsync(() => ParentService().init());
  await Get.putAsync(() => AppThemeService().init());
}

Future<void> _showDashboard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  AppColors.palette = AppPalette.light;
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: LanguageService.english,
      theme: AppTheme.forLocale(LanguageService.english, AppPalette.light),
      home: const FamilyDashboardScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _glassSwitch(String prefix) => find.byWidgetPredicate(
  (widget) => widget is SettingsLiquidGlassSwitch && widget.keyPrefix == prefix,
);

Future<void> _bringIntoView(WidgetTester tester, Finder target) async {
  final list = find.byType(CustomScrollView).first;
  for (var attempt = 0; attempt < 12; attempt++) {
    if (target.evaluate().isNotEmpty) {
      final rect = tester.getRect(target);
      final height =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      if (rect.top >= 95 && rect.bottom <= height - 32) return;
      await tester.drag(list, Offset(0, rect.top < 95 ? 260 : -260));
    } else {
      await tester.drag(list, const Offset(0, -260));
    }
    await tester.pumpAndSettle();
  }
  final rect = tester.getRect(target);
  expect(rect.top, greaterThanOrEqualTo(95));
  expect(
    rect.bottom,
    lessThanOrEqualTo(
      tester.view.physicalSize.height / tester.view.devicePixelRatio - 32,
    ),
  );
}

void main() {
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
  });

  testWidgets('parent targets keep their saved values and selection behavior', (
    tester,
  ) async {
    await _prepareDashboard();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _showDashboard(tester);

    await _bringIntoView(tester, find.text('10 min'));
    await tester.tap(find.text('10 min'));
    await tester.pumpAndSettle();
    expect(Get.find<ParentService>().dailyLimitMinutes.value, 10);

    await _bringIntoView(tester, find.text('2 hrs'));
    await tester.tap(find.text('2 hrs'));
    await tester.pumpAndSettle();
    expect(Get.find<ParentService>().weeklyScreenTimeHours.value, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Family glass switches retain native values and owner callbacks',
    (tester) async {
      await _prepareDashboard();
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _showDashboard(tester);

      final quiet = _glassSwitch('family_quiet_hours_switch');
      await _bringIntoView(tester, quiet);
      expect(
        find.descendant(of: quiet, matching: find.byType(Switch)),
        findsOneWidget,
      );
      await tester.tap(quiet);
      await tester.pumpAndSettle();
      expect(Get.find<ParentService>().quietHoursEnabled.value, isTrue);
      expect(
        tester
            .widget<Switch>(
              find.descendant(of: quiet, matching: find.byType(Switch)),
            )
            .value,
        isTrue,
      );

      final reminder = _glassSwitch('family_daily_reminder_switch');
      await _bringIntoView(tester, reminder);
      expect(
        find.descendant(of: reminder, matching: find.byType(Switch)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Switch>(
              find.descendant(of: reminder, matching: find.byType(Switch)),
            )
            .value,
        Get.find<SettingsService>().dailyReminderEnabled.value,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('PIN enable still enters setup before changing secure state', (
    tester,
  ) async {
    await _prepareDashboard();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _showDashboard(tester);

    final pin = _glassSwitch('family_pin_lock_switch');
    await _bringIntoView(tester, pin);
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(Get.find<ParentService>().pinLockEnabled.value, isFalse);
    expect(find.byType(PinSetupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
