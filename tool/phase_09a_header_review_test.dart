import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import '../test/phase_06a_notifications_ui_test.dart' show frames, mount;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final (name, page) in <(String, Widget)>[
    ('settings', const SettingsScreen()),
    ('family', const FamilyDashboardScreen()),
    ('about', const AboutPage()),
  ]) {
    for (final dark in [false, true]) {
      testWidgets('captures $name header in ${dark ? 'dark' : 'light'}', (
        tester,
      ) async {
        final boundary = GlobalKey();
        await mount(
          tester,
          boundary: boundary,
          dark: dark,
          seed: (_, _) async {
            Get.find<AppThemeService>().setColorTheme(AppColorTheme.peacock);
          },
        );
        Get.to<void>(() => page);
        await frames(tester, 650);
        final screen = find.byWidget(page);
        final float = find.descendant(
          of: screen,
          matching: find.byType(FloatingPageHeader),
        );
        expect(float, findsOneWidget);
        final scrollable = find.descendant(
          of: screen,
          matching: find.byType(Scrollable),
        );
        expect(scrollable, findsWidgets);
        final stem = '$name-${dark ? 'dark' : 'light'}';
        await capture(tester, boundary, 'screenshots/header-$stem-top.png');
        final state = tester.state<ScrollableState>(scrollable.first);
        state.position.jumpTo(
          state.position.maxScrollExtent.clamp(0, 210).toDouble(),
        );
        await frames(tester, 650);
        await capture(
          tester,
          boundary,
          'screenshots/header-$stem-scrolled.png',
        );
        expect(float, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
