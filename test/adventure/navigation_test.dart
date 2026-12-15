import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/data/learning_games.dart';
import 'package:jain_stories_app/features/adventure/games.dart';
import '../color_theme_test.dart' show initialize;
import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);
  testWidgets('protected Home, Profile and Search glass on a fixed backdrop', (
    tester,
  ) async {
    await initialize();
    final selected = <int>[];
    const boundary = ValueKey('navigation_reference');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forLocale(null, AppPalette.light),
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox(
                width: 390,
                height: 92,
                child: ColoredBox(
                  color: AppColors.cream,
                  child: GlassNavCluster(
                    selectedIndex: 0,
                    homeLabel: 'Home',
                    profileLabel: 'Profile',
                    searchLabel: 'Search',
                    onDestinationSelected: selected.add,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundary),
      matchesGoldenFile('goldens/original_navigation.png'),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav_search_glass')));
    await tester.pumpAndSettle();
    expect(selected, [2, 1]);
  });
  for (final size in [
    const Size(844, 390),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(320, 568),
  ]) {
    testWidgets('review layout and access at $size', (tester) async {
      await initialize();
      await mount(
        tester,
        GlobalKey(),
        HomeScreen(),
        width: size.width.toInt(),
        reduced: true,
      );
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mode_play')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('landscape')), findsOneWidget);
      await tester.tap(find.byTooltip('Show list'));
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsAtLeast(7));
      final parent = Get.find<ParentService>();
      const game = BoardEntry(LearningActivity.memory);
      expect(game.buildFor('bahubali'), isNotNull);
      parent.dailyLimitEnforced.value = true;
      parent.dailyLimitMinutes.value = 1;
      Get.find<ProgressService>().addReadingTime(const Duration(seconds: 120));
      expect(game.buildFor('bahubali'), isNull);
      parent.dailyLimitEnforced.value = false;
      parent.quietHoursActive.value = true;
      expect(game.buildFor('bahubali'), isNull);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory')), findsNothing);
    }, skip: !const bool.fromEnvironment('BALNADU_ADVENTURE_REVIEW'));
  }
}
