import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/story_image.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

class _HapticDriver implements HapticDriver {
  final signals = <HapticSignal>[];

  @override
  Future<void> play(HapticSignal signal) async => signals.add(signal);
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  testWidgets(
    'an in-flight search reader rejects a second haptic even after spacing expires',
    (tester) async {
      final theme = await initialize();
      final driver = _HapticDriver();
      var clock = Duration.zero;
      final haptics = Get.put(
        BalnaduHapticService(
          enabled: true.obs,
          clock: () => clock,
          driver: driver,
          platform: TargetPlatform.android,
          isWeb: false,
        ),
      );
      haptics.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          theme: theme.themeData,
          home: const Scaffold(body: SearchTab()),
        ),
      );
      await tester.pumpAndSettle();
      final search = Get.find<SearchTabController>();
      search.openReader(storyForId('bahubali'), comic: false);
      await tester.pump();
      clock += const Duration(milliseconds: 300);
      search.openReader(storyForId('bahubali'), comic: true);
      await tester.pump(const Duration(milliseconds: 650));
      expect(driver.signals, [HapticSignal.light]);
      expect(find.byType(ComicReaderScreen), findsNothing);
    },
  );

  testWidgets(
    'Detail uses the same comic count and resume fraction as the reader',
    (tester) async {
      final theme = await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveComicPosition('bahubali', 4);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          theme: theme.themeData,
          home: const BahubaliDetailScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final actual = comicPagesForStory('bahubali').length;
      expect(actual, 14);
      expect(find.text('$actual'), findsOneWidget);
      expect(find.text('Page 5 \u2022 36%'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('story_detail_read_comic')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      final comic = Get.find<ComicController>();
      expect(comic.pageCount, actual);
      expect(comic.currentPage.value, 4);
    },
  );

  testWidgets(
    'Shravanabelagola Featured uses the complete wide approved composition',
    (tester) async {
      final theme = await initialize();
      Get.find<ProgressService>().saveComicPosition('bahubali', 4);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          theme: theme.themeData,
          home: HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final cover = find.byKey(
        const ValueKey('home_featured_cover_shravanabelagola'),
      );
      final image = tester.widget<StoryImage>(cover);
      expect(image.imagePath, storyForId('shravanabelagola').heroImagePath);
      expect(image.fit, BoxFit.contain);
      final area = tester.getSize(cover);
      final painted = applyBoxFit(
        BoxFit.contain,
        const Size(1280, 1005),
        area,
      ).destination;
      expect(painted.width / area.width, greaterThan(.96));
    },
  );

  testWidgets(
    'accessibleNavigation commits page turns without a delayed spring',
    (tester) async {
      final controller = PageFlipViewController();
      final pages = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(accessibleNavigation: true),
            child: PageFlipView(
              controller: controller,
              pages: const [
                ColoredBox(color: Colors.white),
                ColoredBox(color: Colors.brown),
              ],
              onPageChanged: pages.add,
            ),
          ),
        ),
      );
      controller.flipNext();
      await tester.pump();
      expect(pages, [1]);
      controller.flipPrevious();
      await tester.pump();
      expect(pages, [1, 0]);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}
