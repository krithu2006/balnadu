import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/retired_story_history.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_detail_previews.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/reading_access_gate.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

Finder detail(String key) => find.byKey(ValueKey('story_detail_$key'));

Future<void> revealReadingOptions(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(
        find
            .descendant(of: detail('scroll'), matching: find.byType(Scrollable))
            .first,
      )
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  tearDown(Get.reset);
  for (final id in allStories().map((e) => e.id)) {
    testWidgets(
      'catalogue $id • three languages, scroll, both destinations, progress and Back',
      (tester) async {
        final theme = await initialize();
        await Get.find<LanguageService>().init();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 720);
        tester.view.padding = FakeViewPadding(top: 32, bottom: 24);
        addTearDown(tester.view.reset);
        final progress = Get.find<ProgressService>();
        progress.saveReaderPosition(id, 1);
        progress.saveComicPosition(id, 2);
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            theme: theme.themeData,
            home: const Scaffold(body: Text('Origin')),
          ),
        );
        Get.to(() => StoryDetailScreen(storyOverride: storyForId(id)));
        await tester.pumpAndSettle();
        for (final code in ['en', 'kn', 'hi', 'en']) {
          if (Get.locale!.languageCode != code) {
            await tester.tap(detail('language_picker'));
            await tester.pumpAndSettle();
            await tester.tap(find.text(LanguageService.labels[code]!).last);
            await tester.pumpAndSettle();
          }
          expect(Get.locale!.languageCode, code);
          final story = storyForId(id);
          expect(
            tester.widget<Text>(detail('appbar_title')).data,
            story.displayTitle,
          );
          expect(tester.widget<Text>(detail('heading')).data, story.title);
          expect(
            (tester.widget<Image>(detail('hero_image')).image as AssetImage)
                .assetName,
            storyDetailArtworkPath(story),
          );
          final preview = storyDetailPreview(story, code);
          expect(preview, isNot(story.description));
          expect(tester.widget<Text>(detail('description')).data, preview);
          if (code == 'en') {
            expect(preview.split(' ').length, inInclusiveRange(12, 22));
          }
          if (story.subtitle.isNotEmpty &&
              story.subtitle.trim() != story.description.trim()) {
            expect(find.text(story.subtitle), findsWidgets);
          }
          final pages = comicPagesForStory(id);
          expect(find.text('${story.pages.length}'), findsWidgets);
          expect(find.text('~${story.readingTimeMinutes}'), findsOneWidget);
          expect(find.text('${pages.length}'), findsWidgets);
          expect(
            detail('read_story'),
            story.pages.isEmpty ? findsNothing : findsOneWidget,
          );
          expect(
            detail('read_comic'),
            story.comicPageCount > 0 && pages.isNotEmpty
                ? findsOneWidget
                : findsNothing,
          );
          final art = tester.getRect(detail('hero_image'));
          for (final key in ['back', 'appbar_title', 'language_picker']) {
            final rect = tester.getRect(detail(key));
            expect(rect.top, greaterThanOrEqualTo(32));
            expect(rect.bottom, lessThan(art.top));
          }
          expect(tester.takeException(), isNull);
        }
        final back = tester.getRect(detail('back'));
        await revealReadingOptions(tester);
        expect(tester.getRect(detail('back')), back);
        for (final comic in [false, true]) {
          final target = detail(comic ? 'read_comic' : 'read_story');
          if (target.evaluate().isEmpty) continue;
          expect(
            tester.getRect(target).bottom,
            lessThan(tester.getRect(find.byType(GlassNavCluster)).top),
          );
          expect(tester.getSize(target).height, greaterThanOrEqualTo(96));
          await tester.tap(target);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 650));
          expect(
            find.byType(comic ? ComicReaderScreen : StoryReaderScreen),
            findsOneWidget,
          );
          expect(
            comic
                ? Get.find<ComicController>().currentPage.value
                : Get.find<ReaderController>().currentPage.value,
            comic ? 2 : 1,
          );
          Get.back();
          await tester.pumpAndSettle();
          expect(progress.readerPosition(id), 1);
          expect(progress.comicPosition(id), 2);
        }
        await tester.tap(detail('back'));
        await tester.pumpAndSettle();
        expect(find.text('Origin'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'retired and unregistered entries cannot expose a fallback reader',
    (tester) async {
      await initialize();
      for (final id in [...retiredStoryPageCounts.keys, 'unpublished']) {
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            home: StoryDetailScreen(
              storyOverride: Story(
                id: id,
                title: 'Draft',
                description: '',
                coverImagePath: '',
                pages: const [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(StoryUnavailableNotice), findsOneWidget);
        expect(detail('read_story'), findsNothing);
        expect(detail('read_comic'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
}
