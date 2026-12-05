import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/notification_centre_screen.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/phase_06a_notifications_ui_test.dart'
    show frames, key, mount, openCentre;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('matched Home, switcher, family controls and inbox evidence', (
    tester,
  ) async {
    final boundary = GlobalKey();
    final inbox = await mount(
      tester,
      boundary: boundary,
      seed: (_, _) async {
        await _syntheticFamily();
        final native = LocalNotificationService(
          platform: TargetPlatform.android,
        );
        native.androidPermission.value = false;
        Get.put(native);
      },
    );
    await waitAssets(tester);
    await tester.pumpAndSettle();
    await _still(tester, boundary, 'home');
    final notice = inbox.prepare(NoticeKind.story, 'bahubali')!;
    expect(await inbox.publish(notice), isTrue);
    await openCentre(tester);
    expect(find.byType(NotificationCentreScreen), findsOneWidget);
    await _still(tester, boundary, 'notification-centre');
    await tester.tap(key('inbox_back'));
    await tester.pumpAndSettle();

    await tester.tap(key('home_utility_menu_button'));
    await frames(tester, 500);
    await _still(tester, boundary, 'home-menu');
    await tester.tap(key('home_menu_switchChild'));
    await tester.pumpAndSettle();
    expect(key('profile_switcher_glass'), findsOneWidget);
    await waitAssets(tester);
    await _still(tester, boundary, 'profile-switcher');
    final profiles = Get.find<ProfileService>();
    final other = profiles.profiles.last;
    await _frame(tester, boundary, 'switch', 0);
    await tester.tap(key('profile_choice_glass_${other.id}'));
    for (var index = 1; index <= 9; index++) {
      await tester.pump(const Duration(milliseconds: 35));
      await _frame(tester, boundary, 'switch', index);
    }
    await tester.pumpAndSettle();
    expect(profiles.activeProfileId.value, other.id);
    await _openHomeMenuItem(tester, 'switchChild');
    await waitAssets(tester);
    await _still(tester, boundary, 'selected-child');
    await tester.tap(find.text('cancel'.tr));
    await tester.pumpAndSettle();

    Get.find<HomeController>().changeTab(2);
    await tester.pumpAndSettle();
    await _still(tester, boundary, 'profile');
    Get.find<HomeController>().changeTab(0);
    await tester.pumpAndSettle();
    await _openHomeMenuItem(tester, 'parents');
    expect(find.byType(FamilyDashboardScreen), findsOneWidget);
    await _still(tester, boundary, 'family-dashboard');
    await _reveal(tester, find.text('dash_daily_limit'.tr));
    await _still(tester, boundary, 'reading-limits');
    final tenMinutes = find.text('dash_limit_minutes'.trParams({'m': '10'}));
    await _reveal(tester, tenMinutes);
    await _frame(tester, boundary, 'controls', 0);
    await tester.tap(tenMinutes);
    await tester.pumpAndSettle();
    expect(Get.find<ParentService>().dailyLimitMinutes.value, 10);
    await _frame(tester, boundary, 'controls', 1);

    await _reveal(tester, find.text('quiet_hours_title'.tr));
    await _still(tester, boundary, 'quiet-hours');
    await _frame(tester, boundary, 'controls', 2);
    await _reveal(tester, key('inbox_banner_preference'));
    await _still(tester, boundary, 'notification-preferences');
    await _frame(tester, boundary, 'controls', 3);
    final bannersBefore = inbox.bannersEnabled;
    await tester.tap(key('inbox_banner_preference'));
    await tester.pumpAndSettle();
    expect(inbox.bannersEnabled, isNot(bannersBefore));
    await _frame(tester, boundary, 'controls', 4);
    await tester.tap(key('family_dashboard_back_button'));
    await tester.pumpAndSettle();
    await _openHomeMenuItem(tester, 'settings');
    await _reveal(tester, key('native_notification_system_settings'));
    await _still(tester, boundary, 'settings-notifications');
    expect(tester.takeException(), isNull);
  });

  testWidgets('matched parent gate, rejected entry and recovery evidence', (
    tester,
  ) async {
    final boundary = GlobalKey();
    final practicePin = List.generate(4, (index) => (index * 3 + 1) % 10);
    await mount(
      tester,
      boundary: boundary,
      seed: (_, _) async {
        await _syntheticFamily();
        final parent = Get.find<ParentService>();
        await parent.configurePin(
          pin: practicePin.join(),
          question: 'A practice recovery question?',
          answer: 'Synthetic fixture answer',
        );
        await parent.setPinLockEnabled(true);
        parent.endDashboardSession();
      },
    );
    await _openHomeMenuItem(tester, 'parents');
    expect(find.byType(PinUnlockScreen), findsOneWidget);
    await _still(tester, boundary, 'parent-pin');
    await _enter(tester, practicePin.reversed);
    expect(find.text('pin_error_wrong'.tr), findsOneWidget);
    await _still(tester, boundary, 'parent-pin-rejected');
    await tester.tap(key('forgot_pin_button'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPinScreen), findsOneWidget);
    await _still(tester, boundary, 'parent-recovery');
    Get.back<void>();
    await tester.pumpAndSettle();
    await _enter(tester, practicePin);
    expect(find.byType(FamilyDashboardScreen), findsOneWidget);
    expect(Get.find<ParentService>().canManage, isTrue);
    await _still(tester, boundary, 'parent-pin-accepted');
    expect(tester.takeException(), isNull);
  });

  for (final locale in ['kn', 'hi']) {
    testWidgets('matched $locale palette and reduced-motion evidence', (
      tester,
    ) async {
      final boundary = GlobalKey();
      final kannada = locale == 'kn';
      await mount(
        tester,
        boundary: boundary,
        code: locale,
        dark: kannada,
        width: kannada ? 390 : 320,
        scale: kannada ? 1 : 1.5,
        disabledAnimations: !kannada,
        accessibleNavigation: !kannada,
        seed: (_, _) async {
          await _syntheticFamily();
          if (kannada) {
            Get.find<AppThemeService>().setColorTheme(AppColorTheme.mango);
          }
        },
      );
      await _openHomeMenuItem(tester, 'parents');
      expect(find.byType(FamilyDashboardScreen), findsOneWidget);
      await _still(tester, boundary, '$locale-dashboard');
      await _reveal(tester, find.text('dash_daily_limit'.tr));
      await _still(tester, boundary, '$locale-controls');
      await tester.tap(key('family_dashboard_back_button'));
      await tester.pumpAndSettle();
      await _openHomeMenuItem(tester, 'switchChild');
      expect(key('profile_switcher_glass'), findsOneWidget);
      await waitAssets(tester);
      await _still(tester, boundary, '$locale-switcher');
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _syntheticFamily() async {
  final profiles = Get.find<ProfileService>();
  final first = profiles.activeProfileId.value;
  await profiles.updateActiveProfile(name: 'Review Child A', avatarId: 'cat');
  await profiles.createProfile(name: 'Review Child B', avatarId: 'rabbit');
  await profiles.switchProfile(first);
}

Future<void> _openHomeMenuItem(WidgetTester tester, String item) async {
  await tester.tap(key('home_utility_menu_button'));
  await frames(tester, 550);
  final target = key('home_menu_$item');
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  final window = tester.view.physicalSize / tester.view.devicePixelRatio;
  for (var step = 0; step < 14 && finder.evaluate().isEmpty; step++) {
    await tester.dragFrom(
      Offset(window.width * .81, window.height * .75),
      const Offset(0, -235),
    );
    await tester.pumpAndSettle();
  }
  expect(finder, findsOneWidget);
  await Scrollable.ensureVisible(tester.element(finder), alignment: .22);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, Iterable<int> digits) async {
  for (final digit in digits) {
    await tester.tap(key('pin_key_$digit'));
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Future<void> _still(WidgetTester tester, GlobalKey boundary, String name) =>
    capture(tester, boundary, 'screenshots/$name.png');

Future<void> _frame(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
  int index,
) => capture(
  tester,
  boundary,
  'frames/$name/${index.toString().padLeft(2, '0')}.png',
);
