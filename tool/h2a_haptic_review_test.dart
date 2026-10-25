// Opt-in actual Flutter screenshot evidence for the limited H2A rollout.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment('H2A_REVIEW_PHASE', defaultValue: 'after');
const reviewRoot = String.fromEnvironment(
  'H2A_REVIEW_ROOT',
  defaultValue: '.codex-review/h2a_haptic_integration',
);
const output = '$reviewRoot/screenshots/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$phase $mode Home, Explore, navigation and Profile', (
      t,
    ) async {
      final boundary = GlobalKey();
      await mount(t, boundary, HomeScreen(), dark: dark);
      final c = Capture(t, boundary, '${mode}_home');
      await c.still('rest');
      c.rect('navigation', find.byType(GlassNavCluster));
      await c.press(
        'featured',
        find.byKey(const ValueKey('home_featured_bahubali')),
      );
      final home = find.byKey(const ValueKey('home_scroll'));
      t
          .state<ScrollableState>(
            find.descendant(of: home, matching: find.byType(Scrollable)).first,
          )
          .position
          .jumpTo(420);
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('explore');
      Get.find<HomeController>().changeTab(2);
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('profile');
      c.save();
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode Home continuation shelf', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, HomeScreen(), dark: dark, journeys: true);
      final c = Capture(t, boundary, '${mode}_continuations');
      await c.still('story');
      c.rect('navigation', find.byType(GlassNavCluster));
      final shelf = find.byKey(const ValueKey('home_continue_shelf'));
      final position = t
          .state<ScrollableState>(
            find.descendant(of: shelf, matching: find.byType(Scrollable)),
          )
          .position;
      position.jumpTo(position.maxScrollExtent);
      await t.pumpAndSettle();
      await c.still('comic');
      c.save();
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode All Stories resting tiles', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const AllStoriesPage(), dark: dark);
      final c = Capture(t, boundary, '${mode}_all_stories');
      await c.still('rest');
      expect(
        find.byKey(const ValueKey('all_stories_card_bahubali')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode Story Detail native actions', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const BahubaliDetailScreen(), dark: dark);
      final c = Capture(t, boundary, '${mode}_story_detail');
      await c.still('rest');
      final read = find.byKey(const ValueKey('story_detail_read_story'));
      await Scrollable.ensureVisible(t.element(read), alignment: .45);
      await t.pumpAndSettle();
      await c.still('actions');
      await c.press('read_story', read);
      expect(t.takeException(), isNull);
    });
  }
  for (final locale in [
    LanguageService.english,
    LanguageService.hindi,
    LanguageService.kannada,
  ]) {
    testWidgets('$phase ${locale.languageCode} Settings limited-rollout copy', (
      t,
    ) async {
      final boundary = GlobalKey();
      await mount(
        t,
        boundary,
        const SettingsScreen(),
        dark: false,
        locale: locale,
      );
      final row = find.byKey(const ValueKey('settings_app_touch_feedback_row'));
      await t.scrollUntilVisible(
        row,
        240,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('settings_main_scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(t.element(row), alignment: .4);
      await t.pumpAndSettle();
      final c = Capture(t, boundary, '${locale.languageCode}_settings');
      await c.still('touch_feedback');
      expect(t.takeException(), isNull);
    });
  }
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary,
  Widget home, {
  required bool dark,
  bool journeys = false,
  Locale locale = LanguageService.english,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
  // HomeScreen constructs its controller before this fixture initializes GetX.
  // Re-register that same controller after initialize resets registrations.
  if (home is HomeScreen) Get.put(home.controller);
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      platform: TargetPlatform.android,
      isWeb: false,
      driver: const NoopHapticDriver(),
    ),
  );
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  if (journeys) {
    Get.find<ProgressService>().readerPositions['bahubali'] = 2;
    Get.find<ProgressService>().comicPositions['bahubali'] = 2;
  }
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) =>
          RepaintBoundary(key: boundary, child: child!),
      home: home,
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  if (home is! SettingsScreen) await waitAssets(t);
}

class Capture {
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  Capture(this.t, this.boundary, this.stem);
  void rect(String name, Finder finder) {
    final r = t.getRect(finder);
    geometry[name] = [r.left, r.top, r.width, r.height];
  }

  Future<void> still(String name) async {
    await t.pump();
    await t.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$output/${stem}_$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> press(String name, Finder finder) async {
    final gesture = await t.startGesture(t.getCenter(finder));
    await t.pump();
    await t.pump(const Duration(milliseconds: 264));
    final ancestor = find.ancestor(
      of: finder,
      matching: find.byType(SpringPressFeedback),
    );
    final feedback = ancestor.evaluate().isNotEmpty
        ? ancestor.first
        : find
              .descendant(
                of: finder,
                matching: find.byType(SpringPressFeedback),
              )
              .first;
    final transform = t.widget<Transform>(
      find.descendant(of: feedback, matching: find.byType(Transform)).first,
    );
    expect(
      transform.transform.storage[0],
      lessThan(1),
      reason: 'Pressed image must show the existing spring compression.',
    );
    await still('${name}_pressed');
    await gesture.cancel();
    await t.pumpAndSettle();
  }

  void save() => File(
    '$output/${stem}_geometry.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
}
