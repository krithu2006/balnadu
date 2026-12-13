import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sukumaraswami_comic.dart';
import 'package:jain_stories_app/data/sukumaraswami_translations.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/reader_completion.dart';

import 'color_theme_test.dart' show initialize;
import 'comic_artwork_loading_test.dart' show artworkReady;

const id = 'sukumaraswami';

Widget app(Widget home, Locale locale) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: LanguageService.english,
  theme: AppTheme.forLocale(locale, AppPalette.light),
  home: home,
);

void smallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> initializeSukumaraswamiTest() async {
  await initialize();
  // Avoid asynchronous badge dialogs from one widget test affecting the next.
  Get.find<ProgressService>().earnedBadgeIds.addAll(allBadges.map((b) => b.id));
}

void main() {
  tearDown(Get.reset);

  test(
    'registered with original stories, approved metadata, and finalized quiz',
    () {
      expect(allStories().map((s) => s.id), [
        'bahubali',
        'shravanabelagola',
        'parshvanath',
        id,
        'chanakya_muni',
        'gajakumara_muni',
        'chilataputra',
        'vidyucchora',
        'padmavathi_hombucha',
        'namokara_mantra_mahime',
        'bhaktamara_stotra',
        'danthikumara',
        'maharakshasa_vidyadhara',
      ]);
      final story = storyForId(id);
      expect(story.id, id);
      expect(story.subtitle, isEmpty);
      expect(story.chapters, isEmpty);
      expect(story.location, 'Kaushambi');
      expect(story.virtues, ['Detachment', 'Patience']);
      expect(story.comicPageCount, 10);
      expect(quizForStory(id), hasLength(10));
      for (final existing in ['bahubali', 'shravanabelagola', 'parshvanath']) {
        expect(quizForStory(existing), isNotEmpty);
      }
      expect(story.coverImagePath, story.pages[5].imagePath);
      expect(storyDetailHeroPath(story), story.pages[5].imagePath);
    },
  );

  for (final locale in LanguageService.supported) {
    final code = locale.languageCode;
    test('$code exact approved prose, captions, dialogue and image map', () {
      Get.locale = locale;
      final approved =
          jsonDecode(
                File(
                  'test/fixtures/sukumaraswami_approved_content.json',
                ).readAsStringSync(),
              )[code]
              as Map;
      expect(sukumaraswamiTextFor(code), approved);
      final story = storyForId(id);
      expect(story.title, approved['suku_title']);
      expect(story.pages, hasLength(11));
      for (var n = 1; n <= 11; n++) {
        final page = story.pages[n - 1];
        expect(page.text, approved['suku_p$n']);
        final illustrated = [2, 3, 4, 6, 7, 8, 10].contains(n);
        expect(
          page.layoutType,
          illustrated ? StoryPageLayout.illustrated : StoryPageLayout.textOnly,
        );
        expect(
          page.imagePath,
          illustrated
              ? 'assets/stories/sukumaraswami/story/page_${n.toString().padLeft(2, '0')}.jpg'
              : '',
        );
      }
      final comic = sukumaraswamiComicPages();
      expect(comic, hasLength(10));
      for (var n = 1; n <= 10; n++) {
        final page = comic[n - 1];
        expect(page.layout, ComicPageLayout.twoPanels);
        expect(page.panels, hasLength(2));
        expect(page.top!.captions, [approved['suku_c${n}_t']]);
        expect(page.bottom!.captions, [approved['suku_c${n}_b']]);
        expect(page.top!.speechBubbles, isEmpty);
        expect(page.bottom!.speechBubbles, hasLength(n == 3 ? 1 : 0));
        expect(
          page.imagePath,
          'assets/stories/sukumaraswami/comic/page_${n.toString().padLeft(2, '0')}.jpg',
        );
      }
      expect(
        comic[2].bottom!.speechBubbles.single.line,
        approved['suku_prediction'],
      );
    });

    testWidgets('$code detail fits a small phone and uses approved title', (
      tester,
    ) async {
      await initializeSukumaraswamiTest();
      smallPhone(tester);
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.locale = locale;
      await tester.pumpWidget(
        app(BahubaliDetailScreen(storyOverride: storyForId(id)), locale),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(sukumaraswamiTextFor(code)['suku_title']!),
        findsWidgets,
      );
      for (final key in [
        'story_detail_read_story',
        'story_detail_read_comic',
      ]) {
        final action = find.byKey(ValueKey(key));
        expect(action, findsOneWidget);
        expect(tester.getRect(action).bottom, lessThanOrEqualTo(640));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('$code all ten comic pages fit a small phone', (tester) async {
      await initializeSukumaraswamiTest();
      smallPhone(tester);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      await tester.pumpWidget(app(ComicReaderScreen(storyId: id), locale));
      // The page-curl shader schedules continuous frames; a bounded pump is
      // enough to check layout without waiting for an idle scheduler.
      await tester.pump(const Duration(milliseconds: 500));
      final controller = Get.find<ComicController>();
      for (var index = 0; index < 10; index++) {
        controller.currentPage.value = index;
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          tester.takeException(),
          isNull,
          reason: '$code comic page ${index + 1}',
        );
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('$code title search finds the story', (tester) async {
      await initializeSukumaraswamiTest();
      smallPhone(tester);
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.locale = locale;
      Get.find<SearchTabController>().query.value = sukumaraswamiTextFor(
        code,
      )['suku_title']!;
      await tester.pumpWidget(app(const Scaffold(body: SearchTab()), locale));
      await tester.pumpAndSettle();
      expect(
        find.text(sukumaraswamiTextFor(code)['suku_title']!),
        findsWidgets,
      );
      expect(find.text('no_results'.tr), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Home opens Sukumaraswami detail from the shared library', (
    tester,
  ) async {
    await initializeSukumaraswamiTest();
    smallPhone(tester);
    await tester.pumpWidget(app(HomeScreen(), LanguageService.english));
    await tester.pumpAndSettle();
    final title = find.byKey(const ValueKey('home_story_sukumaraswami'));
    for (
      var step = 0;
      step < 12 && title.hitTestable().evaluate().isEmpty;
      step++
    ) {
      await tester.drag(
        find.byKey(const ValueKey('home_scroll')),
        const Offset(0, -240),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(title.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(BahubaliDetailScreen), findsOneWidget);
    expect(
      find.byKey(const ValueKey('story_detail_read_story')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('story_detail_read_comic')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('all required artwork is physically bundled', () {
    final paths = {
      ...storyForId(
        id,
      ).pages.map((p) => p.imagePath).where((p) => p.isNotEmpty),
      ...sukumaraswamiComicPages().map((p) => p.imagePath),
    };
    expect(paths, hasLength(17));
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
      expect(File(path).lengthSync(), greaterThan(1000), reason: path);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/stories/sukumaraswami/story/'));
    expect(pubspec, contains('assets/stories/sukumaraswami/comic/'));
  });

  test(
    'prose and comic positions survive service reload independently',
    () async {
      await initializeSukumaraswamiTest();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition(id, 6);
      progress.saveComicPosition(id, 4);
      progress.saveReaderPosition('bahubali', 3);
      progress.saveComicPosition('parshvanath', 2);
      final restored = await ProgressService().init();
      expect(restored.readerPosition(id), 6);
      expect(restored.comicPosition(id), 4);
      expect(restored.readerPosition('bahubali'), 3);
      expect(restored.comicPosition('parshvanath'), 2);
      restored.onClose();
    },
  );

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? 'comic' : 'prose'} action resumes existing reader and opens the correct quiz variant',
      (tester) async {
        await initializeSukumaraswamiTest();
        smallPhone(tester);
        final progress = Get.find<ProgressService>();
        if (comic) {
          progress.saveComicPosition(id, 9);
        } else {
          progress.saveReaderPosition(id, 10);
        }
        await tester.pumpWidget(
          app(
            BahubaliDetailScreen(storyOverride: storyForId(id)),
            LanguageService.english,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            ValueKey(
              comic ? 'story_detail_read_comic' : 'story_detail_read_story',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.byType(comic ? ComicReaderScreen : StoryReaderScreen),
          findsOneWidget,
        );
        final flip = tester.widget<PageFlipView>(find.byType(PageFlipView));
        expect(flip.pages, hasLength(comic ? 10 : 11));
        expect(flip.initialPage, comic ? 9 : 10);
        expect(find.bySemanticsLabel('Take the Quiz'), findsOneWidget);
        if (comic) await artworkReady(tester);
        for (final locale in LanguageService.supported) {
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          await tester.pump(const Duration(milliseconds: 500));
          final strings = sukumaraswamiTextFor(locale.languageCode);
          final expected = strings[comic ? 'suku_c10_t' : 'suku_p11']!;
          expect(
            find.textContaining(expected.substring(0, 25), findRichText: true),
            findsWidgets,
          );
          expect(
            comic
                ? Get.find<ComicController>().currentPage.value
                : Get.find<ReaderController>().currentPage.value,
            comic ? 9 : 10,
          );
        }
        await tester.tap(find.bySemanticsLabel('take_quiz'.tr));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        final takeQuiz = find.descendant(
          of: find.byType(ReaderCompletion),
          matching: find.text('take_quiz'.tr),
        );
        expect(takeQuiz, findsOneWidget);
        await tester.ensureVisible(takeQuiz);
        await tester.tap(takeQuiz);
        await tester.pumpAndSettle();
        expect(find.byType(QuizIntroScreen), findsOneWidget);
        expect(
          tester
              .widget<QuizIntroScreen>(find.byType(QuizIntroScreen))
              .variant
              .name,
          comic ? 'comic' : 'story',
        );
        expect(
          comic ? progress.comicPosition(id) : progress.readerPosition(id),
          0,
        );
        expect(progress.totalPoints, 0);
        expect(
          progress.storiesCompleted,
          0,
        ); // Existing completion is quiz-based.
        expect(progress.comicsCompleted.value, comic ? 1 : 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
