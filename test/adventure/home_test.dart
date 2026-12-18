import 'phase10b_pilot_test.dart' show waitImages;
import 'package:flutter/material.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/features/adventure/memory_garden_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import '../color_theme_test.dart' show initialize;
import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount, snap;

const review = bool.fromEnvironment('BALNADU_ADVENTURE_REVIEW');
void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);
  for (final (lang, dark, width, scale) in [
    ('en', false, 390, 1.0),
    ('en', true, 375, 1.0),
    ('kn', false, 320, 2.0),
    ('hi', true, 390, 1.3),
  ]) {
    testWidgets('Home and original navigation $lang $width', (tester) async {
      await initialize();
      Future<void> frames() async {
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
      }

      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('chanakya_muni', 3);
      progress.saveComicPosition('vidyucchora', 2);
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        HomeScreen(),
        language: lang,
        width: width,
        dark: dark,
        scale: scale,
        reduced: scale > 1,
      );
      await frames();
      Finder key(String name) => find.byKey(ValueKey(name));
      final nav = find.byType(GlassNavCluster);
      final rect = tester.getRect(key('nav_home_profile_glass'));
      final search = tester.getRect(key('nav_search_glass'));
      void verify() {
        expect(find.byType(BalnaduWordmark), findsOneWidget);
        expect(tester.widget<GlassNavCluster>(nav).selectedIndex, 0);
        expect(tester.getRect(key('nav_home_profile_glass')), rect);
        expect(tester.getRect(key('nav_search_glass')), search);
        expect(rect.height, 64);
        expect(search.size, const Size.square(64));
        expect(
          find.descendant(of: nav, matching: find.byIcon(Icons.home_rounded)),
          findsWidgets,
        );
      }

      verify();
      expect(key('home_scroll'), findsOneWidget);
      expect(key('mode_play'), review ? findsOneWidget : findsNothing);
      if (!review) return;
      Future<void> capture(String suffix) async {
        if (const bool.fromEnvironment('ADVENTURE_CAPTURE')) {
          for (var i = 0; i < 80; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );
            await tester.pump(const Duration(milliseconds: 100));
            if (tester
                .widgetList<RawImage>(find.byType(RawImage))
                .every((image) => image.image != null)) {
              break;
            }
          }
          await frames();
          expect(
            tester
                .widgetList<RawImage>(find.byType(RawImage))
                .every((image) => image.image != null),
            isTrue,
          );
          await snap(tester, boundary, 'world/$lang-$width-$suffix');
        }
      }

      await capture('read');
      ScrollPosition scroll(String id) => tester
          .state<ScrollableState>(
            find
                .descendant(of: key(id), matching: find.byType(Scrollable))
                .first,
          )
          .position;
      scroll('home_scroll').jumpTo(9);
      if (scale == 1) {
        await frames();
        scroll('home_continue_shelf').jumpTo(58);
      }
      await frames();
      await tester.tap(key('mode_play'));
      await frames();
      verify();
      expect(key('home_explore_stories'), findsNothing);
      expect(scroll('world_scroll').pixels, 0);
      await capture('play');
      if (scale == 1) {
        await waitImages(tester);
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: key('world_scroll'),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        position.jumpTo(position.maxScrollExtent);
        await frames();
        await capture('lower');
        position.jumpTo(0);
        await frames();
        final map = tester.getRect(key('landscape'));
        await tester.tapAt(
          map.topLeft + Offset(map.width * .23, map.height * .105),
        );
        await frames();
        expect(key('destination_preview_dialog'), findsOneWidget);
        expect(find.text('Heritage Hills'), findsNWidgets(2));
        Navigator.pop(tester.element(key('destination_preview_dialog')));
        await frames();
      }
      if (width == 390 && lang == 'en') {
        await tester.ensureVisible(key('landmark_memory'));
        await frames();
        await tester.tap(key('landmark_memory'));
        await frames();
        await tester.tap(key('memory_story_bahubali'));
        await frames();
        expect(find.byType(MemoryGardenScreen), findsOneWidget);
        expect(key('memory_shuffle'), findsOneWidget);
        Get.back();
        await frames();
        expect(progress.totalPoints, 0);
      }
      final offset = scroll('world_scroll').maxScrollExtent.clamp(0.0, 16.0);
      if (scale == 1) expect(offset, 16);
      scroll('world_scroll').jumpTo(offset);
      await frames();
      await tester.tap(key('mode_read'));
      await frames();
      expect(key('home_scroll'), findsOneWidget);
      verify();
      expect(progress.readerPosition('chanakya_muni'), 3);
      expect(scroll('home_scroll').pixels, 9);
      if (scale == 1) expect(scroll('home_continue_shelf').pixels, 58);
      await tester.tap(key('mode_play'));
      await frames();
      expect(scroll('world_scroll').pixels, offset);
      await tester.tap(key('nav_search_glass'));
      await frames();
      expect(Get.find<HomeController>().tabIndex.value, 1);
    });
  }
}
