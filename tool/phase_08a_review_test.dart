import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/phase_06a_notifications_ui_test.dart'
    show frames, mount, openCentre;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final (locale, dark, width, scale) in [
    ('en', false, 390.0, 1.0),
    ('kn', true, 390.0, 1.15),
    ('hi', false, 320.0, 1.65),
  ]) {
    testWidgets('matched $locale palette and discovery surfaces', (
      tester,
    ) async {
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary: boundary,
        code: locale,
        dark: dark,
        width: width,
        scale: scale,
        accessibleNavigation: locale == 'hi',
        disabledAnimations: locale == 'hi',
        seed: (_, _) async {
          if (dark) {
            Get.find<AppThemeService>().setColorTheme(AppColorTheme.mango);
          }
        },
      );
      Future<void> still(String screen) async {
        await tester.pumpAndSettle();
        if (find.byType(RawImage).evaluate().isNotEmpty) {
          await waitAssets(tester);
        }
        await capture(tester, boundary, 'screenshots/$locale-$screen.png');
      }

      if (locale == 'en') {
        await still('home');
        await openCentre(tester);
        await still('inbox');
        Get.back<void>();
        await tester.pumpAndSettle();
      }
      final home = Get.find<HomeController>();
      home.changeTab(2);
      await still('profile');
      home.changeTab(1);
      await still('search');
      final search = Get.find<SearchTabController>();
      search.textController.text = 'zxq-eight-a';
      search.query.value = 'zxq-eight-a';
      await still('empty-search');
      Get.to<void>(() => const SettingsScreen());
      await still('settings');
      final overflow = tester.takeException();
      if (const bool.fromEnvironment('BALNADU_REVIEW_BASELINE') &&
          locale == 'hi') {
        expect(overflow.toString(), contains('RenderFlex overflowed'));
      } else {
        expect(overflow, isNull);
      }
    });
  }

  testWidgets('matched family, dialog and protected reading surfaces', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await mount(tester, boundary: boundary);
    Future<void> still(String scene, {bool artwork = false}) async {
      await frames(tester, 650);
      if (artwork) await waitAssets(tester);
      await capture(tester, boundary, 'screenshots/en-$scene.png');
    }

    await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
    await still('menu');
    await tester.tap(find.byKey(const ValueKey('home_menu_switchChild')));
    await still('profile-switcher');
    Get.back<void>();
    await tester.pumpAndSettle();
    Get.to<void>(() => const FamilyDashboardScreen());
    await still('family');
    Get.back<void>();
    await tester.pumpAndSettle();
    Get.to<void>(() => const BahubaliDetailScreen());
    await still('story-detail', artwork: true);
    Get.back<void>();
    await tester.pumpAndSettle();
    Get.to<void>(() => StoryReaderScreen(storyId: 'bahubali'));
    await still('storybook', artwork: true);
    Get.back<void>();
    await tester.pumpAndSettle();
    Get.to<void>(() => ComicReaderScreen(storyId: 'bahubali'));
    await still('comic', artwork: true);
    expect(tester.takeException(), isNull);
  });
}
