import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/chilataputra_comic.dart';
import 'package:jain_stories_app/data/chilataputra_story.dart';
import 'package:jain_stories_app/data/chilataputra_translations.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/story_image.dart';
import 'package:jain_stories_app/widgets/glossary_text.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import 'color_theme_test.dart' show initialize;

const id = 'chilataputra';
final source =
    jsonDecode(
          File(
            'test/fixtures/chilataputra_approved_content.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>;

Widget app(Widget home, Locale locale) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: LanguageService.english,
  theme: AppTheme.forLocale(locale, AppPalette.light),
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test(
    'one registry entry, metadata, source paths, and no fabricated quiz',
    () {
      expect(allStories().where((story) => story.id == id), hasLength(1));
      final story = storyForId(id);
      expect(story.id, id);
      expect(story.pages, hasLength(8));
      expect(story.comicPageCount, 9);
      expect(story.title, chilataputraEN['chila_title']);
      expect(story.description, chilataputraEN['chila_description']);
      expect(
        story.coverImagePath,
        'assets/images/story_thumbnails/chilataputra_thumbnail.jpg',
      );
      expect(
        story.cardBannerPath,
        'assets/images/story_banners/chilataputra_banner.png',
      );
      expect(
        storyDetailHeroPath(story),
        '$chilataputraStoryArtFolder/page_02.jpg',
      );
      expect(story.virtues, [
        'Forgiveness',
        'Patience',
        'Equanimity',
        'Ratnatraya',
        'BhedaVijnana',
        'Aparigraha',
      ]);
      expect(story.readingTimeMinutes, greaterThan(0));
      expect(quizForStory(id), isEmpty);
      expect(quizForStory(id, variant: QuizVariant.comic), isEmpty);
      for (final oldId in [
        'bahubali',
        'shravanabelagola',
        'parshvanath',
        'sukumaraswami',
        'chanakya_muni',
        'gajakumara_muni',
      ]) {
        expect(allStories().where((story) => story.id == oldId), hasLength(1));
      }
    },
  );

  for (final locale in LanguageService.supported) {
    test('${locale.languageCode} approved prose and two-panel captions', () {
      Get.locale = locale;
      final code = locale.languageCode;
      final approved = source[code] as Map<String, dynamic>;
      final story = chilataputraStory();
      final comic = chilataputraComicPages();
      expect(story.title, approved['chila_title']);
      expect(story.description, approved['chila_description']);
      expect(story.pages, hasLength(8));
      expect(comic, hasLength(9));
      for (var number = 1; number <= 8; number++) {
        final page = story.pages[number - 1];
        final illustrated = chilataputraIllustratedPages.contains(number);
        expect(page.text, approved['chila_p$number']);
        expect(
          page.imagePath,
          illustrated
              ? '$chilataputraStoryArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
              : '',
        );
        expect(
          page.layoutType,
          illustrated ? StoryPageLayout.illustrated : StoryPageLayout.textOnly,
        );
      }
      for (var number = 1; number <= 9; number++) {
        final page = comic[number - 1];
        expect(
          page.imagePath,
          '$chilataputraComicArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
        );
        expect(page.layout, ComicPageLayout.twoPanels);
        expect(page.aspectRatio, comicPageAspectRatio);
        expect(page.panels, hasLength(2));
        expect(page.top!.captions, [approved['chila_c${number}_t']]);
        expect(page.bottom!.captions, [approved['chila_c${number}_b']]);
        expect(page.top!.speechBubbles, isEmpty);
        expect(page.bottom!.speechBubbles, isEmpty);
      }
    });
  }

  testWidgets('temporary card art is bundled and final-page fallback is safe', (
    tester,
  ) async {
    for (final path in [
      'assets/images/story_thumbnails/chilataputra_thumbnail.jpg',
      'assets/images/story_banners/chilataputra_banner.png',
    ]) {
      expect(File(path).existsSync(), isTrue);
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(1000));
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final path in [
      'assets/images/story_thumbnails/',
      'assets/images/stories/chilataputra/',
      'assets/images/comics/chilataputra/',
    ]) {
      expect(pubspec, contains(path));
    }
    await initialize();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      app(StoryReaderScreen(story: storyForId(id)), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 700));
    Get.find<ReaderController>().currentPage.value = 1;
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      app(ComicReaderScreen(storyId: id), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    expect(find.text('PANEL 1'), findsWidgets);
    expect(find.text('PANEL 2'), findsWidgets);
    expect(find.text('PANEL 3'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test(
    'generic story and comic progress persist and clear independently',
    () async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition(id, 4);
      progress.saveComicPosition(id, 6);
      final journeys = homeJourneys([storyForId(id)], progress);
      expect(journeys.map((journey) => journey.story.id), [id, id]);
      expect(journeys.map((journey) => journey.index), [4, 6]);
      final restored = await ProgressService().init();
      expect(restored.readerPosition(id), 4);
      expect(restored.comicPosition(id), 6);
      restored.onClose();
      progress.clearReaderPosition(id);
      expect(progress.readerPosition(id), 0);
      expect(progress.comicPosition(id), 6);
      progress.clearComicPosition(id);
      expect(progress.comicPosition(id), 0);
    },
  );

  testWidgets('both no-quiz finish paths clear resume positions', (
    tester,
  ) async {
    await initialize();
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition(id, 7);
    progress.saveComicPosition(id, 8);
    var storyFinished = false;
    var comicFinished = false;
    final reader = Get.put(ReaderController(id));
    reader.onStoryFinished = () => storyFinished = true;
    reader.finishStory();
    final comic = Get.put(ComicController(id));
    comic.onComicFinished = () => comicFinished = true;
    comic.finishComic();
    expect(storyFinished, isTrue);
    expect(comicFinished, isTrue);
    expect(progress.readerPosition(id), 0);
    expect(progress.comicPosition(id), 0);
    await tester.pump();
  });

  for (final style in ReaderStyle.values) {
    testWidgets('$style detail opens both readers, locale keeps position', (
      tester,
    ) async {
      await initialize();
      await Get.find<LanguageService>().init();
      Get.locale = LanguageService.english;
      Get.find<SettingsService>().setReaderStyle(style);
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final story = storyForId(id);
      await tester.pumpWidget(
        app(
          BahubaliDetailScreen(storyOverride: story),
          LanguageService.english,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(story.title), findsWidgets);
      expect(tester.takeException(), isNull);
      final storyAction = find.byKey(const ValueKey('story_detail_read_story'));
      await tester.ensureVisible(storyAction);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(storyAction);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(
        find.byType(
          style == ReaderStyle.pageFlip ? PageFlipView : VerticalFlowView,
        ),
        findsOneWidget,
      );
      final reader = Get.find<ReaderController>();
      reader.currentPage.value = 3;
      Get.find<LanguageService>().setLanguage(LanguageService.hindi);
      await tester.pump(const Duration(milliseconds: 400));
      expect(reader.currentPage.value, 3);
      expect(tester.takeException(), isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('detail opens Comic Reader and language keeps comic position', (
    tester,
  ) async {
    await initialize();
    await Get.find<LanguageService>().init();
    Get.locale = LanguageService.english;
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      app(
        BahubaliDetailScreen(storyOverride: storyForId(id)),
        LanguageService.english,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final action = find.byKey(const ValueKey('story_detail_read_comic'));
    await tester.ensureVisible(action);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    final comic = Get.find<ComicController>();
    comic.currentPage.value = 4;
    Get.find<LanguageService>().setLanguage(LanguageService.kannada);
    await tester.pump(const Duration(milliseconds: 400));
    expect(comic.currentPage.value, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet keeps Chilataputra landscape art above prose', (
    tester,
  ) async {
    await initialize();
    Get.locale = LanguageService.english;
    Get.find<ProgressService>().saveReaderPosition(id, 1);
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      app(StoryReaderScreen(storyId: id), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 900));
    final frame = tester.getRect(
      find.byKey(const ValueKey('story_illustration_frame')),
    );
    expect(frame.width / frame.height, closeTo(16 / 9, .02));
    expect(frame.center.dx, closeTo(450, 10));
    expect(
      tester.widget<StoryImage>(find.byType(StoryImage)).fit,
      BoxFit.contain,
    );
    expect(
      tester.getTopLeft(find.byType(GlossaryText).first).dy,
      greaterThan(frame.bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home, Search, and All Stories expose registry entry', (
    tester,
  ) async {
    await initialize();
    await tester.pumpWidget(app(HomeScreen(), LanguageService.english));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(
        const ValueKey('story_banner_chilataputra'),
        skipOffstage: false,
      ),
      findsWidgets,
    );
    Get.find<SearchTabController>().query.value = 'Chilataputra';
    await tester.pumpWidget(
      app(const Scaffold(body: SearchTab()), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(chilataputraEN['chila_title']!), findsWidgets);
    Get.find<SearchTabController>().clearAll();
    await tester.pumpWidget(
      app(const AllStoriesPage(), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(
      find.text(chilataputraEN['chila_title']!),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(chilataputraEN['chila_title']!), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
