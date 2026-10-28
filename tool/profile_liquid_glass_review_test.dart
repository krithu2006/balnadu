// Opt-in evidence captured from Balnadu production widgets and synthetic data.
// The same harness runs against the isolated task-entry library and final source.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_switcher_sheet.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment(
  'PROFILE_GLASS_PHASE',
  defaultValue: 'after',
);
const reviewRoot = String.fromEnvironment(
  'PROFILE_GLASS_ROOT',
  defaultValue: '.codex-review/profile_liquid_glass',
);
const captureSet = String.fromEnvironment(
  'PROFILE_GLASS_SET',
  defaultValue: 'core',
);
const output = '$reviewRoot/screenshots/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    if (captureSet == 'core') {
      testWidgets('$phase $mode main Profile and owned sheets', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, const ProfileTab(), dark: dark);
        await still(t, boundary, '${mode}_main_profile_top');
        await t.ensureVisible(find.byType(ProfileTab));
        await t.ensureVisible(find.text('profile_history_title'.tr).first);
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_main_profile_lower');

        await t.ensureVisible(find.byTooltip('View All'));
        await t.tap(find.byTooltip('View All'));
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_all_badges');
        final badge = find.byKey(const ValueKey('all_badges_tile_first_story'));
        await t.longPress(badge);
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_badge_detail');
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
        await t.pumpAndSettle();
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
        await t.pumpAndSettle();

        await t.ensureVisible(find.text('words_learned_title'.tr).first);
        await t.tap(find.text('words_learned_title'.tr).first);
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_words_learned');
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('profile_history_title'.tr).first);
        await t.tap(find.text('profile_history_title'.tr).first);
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_reading_history');
        expect(t.takeException(), isNull);
      });

      testWidgets('$phase $mode My Avatar and selection', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, const MyAvatarScreen(), dark: dark);
        await still(t, boundary, '${mode}_my_avatar_top');
        await t.ensureVisible(
          find.byKey(const ValueKey('collection-cat')).first,
        );
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_my_avatar_collection');
        expect(t.takeException(), isNull);
      });

      testWidgets('$phase $mode Family Dashboard and parent controls', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, const FamilyDashboardScreen(), dark: dark);
        await still(t, boundary, '${mode}_family_dashboard_top');
        await t.drag(find.byType(ListView).first, const Offset(0, -560));
        await t.pumpAndSettle();
        await t.drag(find.byType(ListView).first, const Offset(0, -440));
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_parent_controls');
        expect(t.takeException(), isNull);
      });

      testWidgets('$phase $mode Profile management overlays', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, const ProfileTab(), dark: dark);
        showProfileSwitcherSheet(t.element(find.byType(ProfileTab)));
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_switch_profile');
        await t.tap(find.text('profile_add_new'.tr));
        await t.pumpAndSettle();
        await still(t, boundary, '${mode}_create_profile');
        expect(t.takeException(), isNull);
        // Keep this opt-in capture isolated across the light/dark cases.
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
        await t.pumpAndSettle();
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
        await t.pumpAndSettle();
      });
    }
  }
  if (captureSet == 'responsive') {
    const cases = [
      ('phone_320_en', 320.0, 568.0, false, LanguageService.english),
      ('phone_390_hi', 390.0, 844.0, false, LanguageService.hindi),
      ('tablet_600_kn', 600.0, 960.0, false, LanguageService.kannada),
      ('tablet_800_en', 800.0, 600.0, false, LanguageService.english),
      ('tablet_1024_dark', 1024.0, 768.0, true, LanguageService.english),
      ('desktop_1440', 1440.0, 900.0, false, LanguageService.english),
    ];
    for (final (name, width, height, dark, locale) in cases) {
      testWidgets('$phase responsive $name Profile and overlays', (t) async {
        final boundary = GlobalKey();
        await mount(
          t,
          boundary,
          const ProfileTab(),
          dark: dark,
          width: width,
          height: height,
          locale: locale,
        );
        if (name == 'phone_320_en') {
          Get.find<ProgressService>().setChildName(
            'Saanvi Mahavira Jain-Deshpande',
          );
          await t.pumpAndSettle();
        }
        await still(t, boundary, '${name}_profile');
        showProfileSwitcherSheet(t.element(find.byType(ProfileTab)));
        await t.pumpAndSettle();
        await t.tap(find.text('profile_add_new'.tr));
        await t.pumpAndSettle();
        await still(t, boundary, '${name}_create_profile');
        if (name == 'phone_320_en') {
          FocusManager.instance.primaryFocus?.unfocus();
          await t.pumpAndSettle();
          final scrollable = find.ancestor(
            of: find.byKey(const ValueKey('profile_create_glass')),
            matching: find.byType(Scrollable),
          );
          final position = t.state<ScrollableState>(scrollable).position;
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
          await still(t, boundary, '${name}_create_profile_scrolled');
        }
        expect(t.takeException(), isNull);
      });

      if (name == 'phone_320_en' ||
          name == 'tablet_600_kn' ||
          name == 'tablet_1024_dark') {
        testWidgets('$phase responsive $name Avatar and Family', (t) async {
          final boundary = GlobalKey();
          await mount(
            t,
            boundary,
            const MyAvatarScreen(),
            dark: dark,
            width: width,
            height: height,
            locale: locale,
          );
          await still(t, boundary, '${name}_avatar');
          expect(t.takeException(), isNull);
        });
        testWidgets('$phase responsive $name Family', (t) async {
          final boundary = GlobalKey();
          await mount(
            t,
            boundary,
            const FamilyDashboardScreen(),
            dark: dark,
            width: width,
            height: height,
            locale: locale,
          );
          await still(t, boundary, '${name}_family');
          expect(t.takeException(), isNull);
        });
      }
    }
  }
  if (captureSet == 'motion') {
    testWidgets('$phase Profile badge sheet and detail motion', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const ProfileTab(), dark: false);
      await t.scrollUntilVisible(
        find.byTooltip('View All'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await still(t, boundary, 'motion_badges_prepared');
      await recordMotion(
        t,
        boundary,
        'badge_sheet_open',
        () => t.tap(find.byTooltip('View All')),
      );
      await recordMotion(
        t,
        boundary,
        'badge_detail_open',
        () => t.longPress(
          find.byKey(const ValueKey('all_badges_tile_first_story')),
        ),
      );
      await recordMotion(t, boundary, 'badge_detail_close', () async {
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
      });
      await recordMotion(t, boundary, 'badge_sheet_close', () async {
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('$phase Avatar selection motion', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const MyAvatarScreen(), dark: false);
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('collection-rabbit')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.byKey(const ValueKey('collection-rabbit')));
      await t.pumpAndSettle();
      await still(t, boundary, 'motion_avatar_prepared');
      await recordPressMotion(
        t,
        boundary,
        'avatar_selection',
        find.byKey(const ValueKey('collection-rabbit')),
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('$phase Family target and switch motion', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const FamilyDashboardScreen(), dark: false);
      await bringFamilyIntoView(t, find.text('10 min'));
      await still(t, boundary, 'motion_parent_target_prepared');
      await recordPressMotion(
        t,
        boundary,
        'parent_segmented_selection',
        find.text('10 min'),
      );
      final quiet = find.byWidgetPredicate(
        (widget) =>
            widget is SettingsLiquidGlassSwitch &&
            widget.keyPrefix == 'family_quiet_hours_switch',
      );
      await bringFamilyIntoView(t, quiet);
      await still(t, boundary, 'motion_parent_switch_prepared');
      await recordPressMotion(t, boundary, 'parent_glass_switch', quiet);
      expect(t.takeException(), isNull);
    });

    testWidgets('$phase Profile management overlay motion', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const ProfileTab(), dark: false);
      await still(t, boundary, 'motion_switch_prepared');
      await recordMotion(t, boundary, 'switch_profile_open', () async {
        showProfileSwitcherSheet(t.element(find.byType(ProfileTab)));
      });
      await recordMotion(
        t,
        boundary,
        'create_profile_open',
        () => t.tap(find.text('profile_add_new'.tr)),
      );
      await recordMotion(t, boundary, 'create_profile_close', () async {
        Navigator.of(
          t.element(find.byKey(const ValueKey('profile_create_glass'))),
        ).pop();
      });
      await recordMotion(t, boundary, 'switch_profile_close', () async {
        Navigator.of(t.element(find.byType(ProfileTab))).pop();
      });
      expect(t.takeException(), isNull);
    });
  }
}

Future<void> recordMotion(
  WidgetTester t,
  GlobalKey boundary,
  String name,
  Future<void> Function() trigger,
) async {
  await motionFrame(t, boundary, name, 0);
  await trigger();
  await t.pump();
  for (var i = 1; i <= 8; i++) {
    await t.pump(const Duration(milliseconds: 40));
    await motionFrame(t, boundary, name, i);
  }
  await t.pumpAndSettle();
  await motionFrame(t, boundary, name, 9);
}

Future<void> recordPressMotion(
  WidgetTester t,
  GlobalKey boundary,
  String name,
  Finder target,
) async {
  await motionFrame(t, boundary, name, 0);
  final gesture = await t.startGesture(t.getCenter(target));
  for (var i = 1; i <= 4; i++) {
    await t.pump(const Duration(milliseconds: 40));
    await motionFrame(t, boundary, name, i);
  }
  await gesture.up();
  for (var i = 5; i <= 9; i++) {
    await t.pump(const Duration(milliseconds: 40));
    await motionFrame(t, boundary, name, i);
  }
  await t.pumpAndSettle();
  await motionFrame(t, boundary, name, 10);
}

Future<void> bringFamilyIntoView(WidgetTester t, Finder target) async {
  final list = find.byType(ListView).first;
  for (var attempt = 0; attempt < 14; attempt++) {
    if (target.evaluate().isNotEmpty) {
      final rect = t.getRect(target);
      if (rect.top >= 100 && rect.bottom <= 810) return;
      await t.drag(list, Offset(0, rect.top < 100 ? 260 : -260));
    } else {
      await t.drag(list, const Offset(0, -260));
    }
    await t.pumpAndSettle();
  }
  expect(target, findsOneWidget);
}

Future<void> motionFrame(
  WidgetTester t,
  GlobalKey boundary,
  String name,
  int index,
) async {
  await t.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final folder = Directory('$reviewRoot/motion_frames/$name');
    folder.createSync(recursive: true);
    File(
      '${folder.path}/${index.toString().padLeft(2, '0')}.png',
    ).writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary,
  Widget home, {
  required bool dark,
  double width = 390,
  double height = 844,
  double textScale = 1,
  Locale locale = LanguageService.english,
  AppColorTheme colorTheme = AppColorTheme.signature,
  bool reducedMotion = false,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize({
    'profile_switch_hint_seen_v1': true,
    'progress_current_streak': 5,
    'progress_longest_streak': 12,
    'progress_earned_badges': [
      'first_story',
      'perfect_score',
      'streak_3',
      'streak_7',
    ],
    'progress_words_learned': ['Ahimsa', 'Moksha'],
    'progress_reading_seconds_by_story': jsonEncode({'bahubali': 900}),
    'progress_results': jsonEncode([
      {
        'storyId': 'bahubali',
        'storyTitle': 'Bahubali',
        'score': 80,
        'total': 100,
        'stars': 3,
        'completedAt': '2026-08-01T10:00:00.000',
      },
    ]),
  });
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  theme.setColorTheme(colorTheme);
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      platform: TargetPlatform.android,
      isWeb: false,
      driver: const NoopHapticDriver(),
    ),
  );
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
          accessibleNavigation: reducedMotion,
        ),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: Scaffold(backgroundColor: AppColors.cream, body: home),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> still(WidgetTester t, GlobalKey boundary, String stem) async {
  // Production Image widgets decode asynchronously in widget tests. Capture
  // only after visible artwork has resolved, including newly opened overlays.
  for (var attempt = 0; attempt < 20; attempt++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await t.pump(const Duration(milliseconds: 80));
    final artwork = t.widgetList<RawImage>(find.byType(RawImage)).toList();
    if (artwork.every((image) => image.image != null)) break;
  }
  await t.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final folder = Directory(output);
    folder.createSync(recursive: true);
    File(
      '${folder.path}/$stem.png',
    ).writeAsBytesSync(data!.buffer.asUint8List());
  });
}
