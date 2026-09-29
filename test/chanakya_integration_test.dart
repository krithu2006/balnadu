import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/chanakya_story.dart';
import 'package:jain_stories_app/data/chanakya_comic.dart';
import 'package:jain_stories_app/data/chanakya_translations.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/story_list_card.dart';
import 'color_theme_test.dart' show initialize;

const id = 'chanakya_muni';
final approved =
    jsonDecode(
          File(
            'test/fixtures/chanakya_approved_content.json',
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
void smallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> dismissBadgeDialogs(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
    final close = find.text('close'.tr);
    if (close.evaluate().isEmpty) return;
    await tester.tap(close.first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('central registration, metadata and no invented quiz', () {
    expect(allStories().map((s) => s.id), contains(id));
    final story = storyForId(id);
    expect(story.id, id);
    expect(story.pages, hasLength(15));
    expect(story.comicPageCount, 11);
    expect(story.virtues, ['Forgiveness', 'Vairagya', 'InnerPeace', 'Tapas']);
    expect(
      story.cardBannerPath,
      'assets/images/story_banners/chanakya_muni_banner.jpg',
    );
    expect(story.coverImagePath, '$chanakyaStoryArtFolder/thumbnail.jpg');
    expect(storyDetailHeroPath(story), '$chanakyaStoryArtFolder/hero.jpg');
    expect(story.storyCardDescription, story.description);
    expect(story.readingTimeMinutes, greaterThan(0));
    expect(quizForStory(id), isEmpty);
  });

  test('short visible title and description are localized exactly', () {
    const expected = {
      'en': (
        'Chanakya Muni',
        'A wise minister who chose vairagya, meditation, and forgiveness.',
      ),
      'kn': (
        'ಚಾಣಕ್ಯ ಮುನಿ',
        'ವೈರಾಗ್ಯ, ಧ್ಯಾನ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ಆರಿಸಿದ ಜ್ಞಾನಿ ಮಂತ್ರಿಯ ಕಥೆ.',
      ),
      'hi': (
        'चाणक्य मुनि',
        'वैराग्य, ध्यान और क्षमा को अपनाने वाले ज्ञानी मंत्री की कथा।',
      ),
    };
    for (final entry in expected.entries) {
      final text = chanakyaTextFor(entry.key);
      expect(text['chanakya_title'], entry.value.$1);
      expect(text['chanakya_description'], entry.value.$2);
    }
  });

  test('corrected muni prompts and comic text pockets are recorded', () {
    final storyPrompts = approved['story'] as Map<String, dynamic>;
    for (final page in [8, 9, 11, 12, 14]) {
      final prompt =
          (storyPrompts['$page'] as Map<String, dynamic>)['artPrompt'];
      expect(prompt, contains('Jain Digambara ascetic'));
      expect(prompt, contains('no political shikha'));
    }
    final comicPrompts = approved['comic'] as Map<String, dynamic>;
    for (final (page, position) in [
      (6, 'bottom'),
      (7, 'top'),
      (7, 'bottom'),
      (8, 'top'),
      (8, 'bottom'),
      (9, 'top'),
      (9, 'bottom'),
      (10, 'top'),
      (10, 'bottom'),
      (11, 'bottom'),
    ]) {
      final panel =
          (comicPrompts['$page'] as Map<String, dynamic>)[position]
              as Map<String, dynamic>;
      expect(panel['artPrompt'], contains('Jain Digambara ascetic'));
      expect(panel['artPrompt'], contains('no political shikha'));
    }
    final pages = chanakyaComicPages();
    expect(pages[0].top!.heightWeight, 690);
    expect(pages[0].bottom!.captionSafeZone!.top, greaterThan(.75));
    expect(pages[4].top!.speechBubbles.single.safeZone!.top, greaterThan(.5));
    expect(pages[4].bottom!.captionSafeZone, isNotNull);
    expect(pages[9].top!.captionSafeZone, isNotNull);
    expect(
      pages.every((page) => page.aspectRatio == comicPageAspectRatio),
      isTrue,
    );
  });

  test('Chanakya comic pockets protect faces and important gestures', () {
    final pages = chanakyaComicPages();
    Rect bounds(ComicOverlayZone zone) =>
        Rect.fromLTWH(zone.left, zone.top, zone.width, zone.height);
    // Independently measured artwork landmarks, including air around the head.
    const protected = <String, List<Rect>>{
      '5_t': [
        Rect.fromLTRB(.20, .02, .53, .55),
        Rect.fromLTRB(.60, .02, .86, .55),
      ],
      '9_t': [Rect.fromLTRB(.10, .01, .49, .72)],
      '9_b': [Rect.fromLTRB(.12, .06, .52, .71)],
      '10_t': [Rect.fromLTRB(.08, .01, .45, .73)],
      '10_b': [Rect.fromLTRB(.12, .07, .49, .74)],
    };
    for (var index = 0; index < pages.length; index++) {
      for (var side = 0; side < 2; side++) {
        final panel = pages[index].panels[side];
        final key = '${index + 1}_${side == 0 ? 't' : 'b'}';
        expect(
          panel.captionSafeZone,
          isNotNull,
          reason: '$key narration must float inside its painted panel',
        );
        final zones = [
          if (panel.captionSafeZone != null) panel.captionSafeZone!,
          ...panel.speechBubbles.map((bubble) => bubble.safeZone!),
        ];
        for (var z = 0; z < zones.length; z++) {
          final rectangle = bounds(zones[z]);
          expect(
            const Rect.fromLTWH(0, 0, 1, 1).contains(rectangle.topLeft),
            isTrue,
          );
          expect(rectangle.right, lessThanOrEqualTo(1));
          expect(rectangle.bottom, lessThanOrEqualTo(1));
          for (final landmark in protected[key] ?? <Rect>[]) {
            expect(
              rectangle.overlaps(landmark),
              isFalse,
              reason: '$key protected character',
            );
          }
          for (var other = z + 1; other < zones.length; other++) {
            expect(
              rectangle.overlaps(bounds(zones[other])),
              isFalse,
              reason: '$key overlapping text pockets',
            );
          }
        }
      }
    }
    expect(pages[4].top!.speechBubbles.single.tail, BubbleTail.topRight);
    final reflections = pages[9].top!.speechBubbles;
    expect(
      reflections.map((bubble) => bubble.kind),
      everyElement(BubbleKind.thought),
    );
    expect(reflections[0].tail, BubbleTail.leftDown);
    expect(reflections[1].tail, BubbleTail.leftUp);
    for (final locale in LanguageService.supported) {
      final narration = chanakyaTextFor(locale.languageCode)['chanakya_c10_t']!;
      expect(narration, isNot(contains('###')));
      expect(narration, isNot(contains('ART PROMPT')));
      expect(narration.length, lessThan(200));
    }
  });

  for (final locale in LanguageService.supported) {
    final code = locale.languageCode;
    test('$code finalized prose, captions, dialogue and image mapping', () {
      Get.addTranslations(AppTranslations().keys);
      Get.locale = locale;
      final story = chanakyaMuniStory();
      final text = chanakyaTextFor(code);
      expect(story.title, text['chanakya_title']);
      expect(story.description, text['chanakya_description']);
      expect(story.pages, hasLength(15));
      final sourcePages = approved['story'] as Map;
      for (var n = 1; n <= 15; n++) {
        final source = sourcePages['$n'] as Map;
        final page = story.pages[n - 1];
        expect(page.text, source[code]);
        expect(page.text, isNotEmpty);
        expect(page.title, isEmpty);
        final illustrated = source['image'] as bool;
        expect(illustrated, chanakyaIllustratedPages.contains(n));
        expect(
          page.layoutType,
          illustrated ? StoryPageLayout.illustrated : StoryPageLayout.textOnly,
        );
        expect(
          page.imagePath,
          illustrated
              ? '$chanakyaStoryArtFolder/page_${n.toString().padLeft(2, '0')}.jpg'
              : '',
        );
      }
      final sourceComic = approved['comic'] as Map;
      final comic = chanakyaComicPages();
      expect(comic, hasLength(11));
      var dialogueCount = 0;
      for (var n = 1; n <= 11; n++) {
        final page = comic[n - 1];
        expect(
          page.imagePath,
          '$chanakyaComicArtFolder/page_${n.toString().padLeft(2, '0')}.jpg',
        );
        expect(page.panels, hasLength(2));
        final sourcePage = sourceComic['$n'] as Map;
        for (final side in ['top', 'bottom']) {
          final sourcePanel = sourcePage[side] as Map;
          final panel = side == 'top' ? page.top! : page.bottom!;
          expect(panel.captions, [sourcePanel[code]]);
          final lines = sourcePanel['dialogues'] as List;
          expect(panel.speechBubbles, hasLength(lines.length));
          for (var i = 0; i < lines.length; i++) {
            expect(panel.speechBubbles[i].line, (lines[i] as Map)[code]);
            expect(panel.speechBubbles[i].character, isNotEmpty);
          }
          dialogueCount += lines.length;
        }
      }
      expect(dialogueCount, 5);
    });
  }

  test('all required production art exists and is bundled', () {
    final story = chanakyaMuniStory();
    final paths = <String>{
      story.coverImagePath,
      story.heroImagePath,
      story.cardBannerPath,
      ...story.pages
          .where((p) => p.imagePath.isNotEmpty)
          .map((p) => p.imagePath),
      ...chanakyaComicPages().map((p) => p.imagePath),
    };
    expect(paths, hasLength(23));
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
      expect(File(path).lengthSync(), greaterThan(1000), reason: path);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/images/stories/chanakya_muni/'));
    expect(pubspec, contains('assets/images/comics/chanakya_muni/'));
  });

  test(
    'generic reader and comic positions save, restore and clear separately',
    () async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition(id, 7);
      progress.saveComicPosition(id, 5);
      expect(progress.readerPosition(id), 7);
      expect(progress.comicPosition(id), 5);
      final restored = await ProgressService().init();
      expect(restored.readerPosition(id), 7);
      expect(restored.comicPosition(id), 5);
      restored.onClose();
      progress.clearReaderPosition(id);
      expect(progress.readerPosition(id), 0);
      expect(progress.comicPosition(id), 5);
      progress.clearComicPosition(id);
      expect(progress.comicPosition(id), 0);
    },
  );

  for (final locale in LanguageService.supported) {
    testWidgets('${locale.languageCode} card, detail, readers fit 320dp', (
      tester,
    ) async {
      await initialize();
      smallPhone(tester);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      final story = storyForId(id);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SizedBox(
              width: 300,
              child: StoryListCard(story: story, onTap: () {}),
            ),
          ),
          locale,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(story.title), findsOneWidget);
      expect(
        find.byKey(const ValueKey('story_banner_chanakya_muni')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('story_thumbnail_chanakya_muni')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        app(BahubaliDetailScreen(storyOverride: story), locale),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(story.title), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(app(StoryReaderScreen(story: story), locale));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(app(ComicReaderScreen(story: story), locale));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ComicReaderScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final locale in LanguageService.supported) {
    testWidgets('${locale.languageCode} all 11 comic pages fit 320dp', (
      tester,
    ) async {
      await initialize();
      smallPhone(tester);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      await tester.pumpWidget(
        app(ComicReaderScreen(story: storyForId(id)), locale),
      );
      await dismissBadgeDialogs(tester);
      final controller = Get.find<ComicController>();
      for (var index = 0; index < 11; index++) {
        controller.currentPage.value = index;
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.takeException(),
          isNull,
          reason: '${locale.languageCode} comic page ${index + 1}',
        );
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Home and Discover include Chanakya through registry', (
    tester,
  ) async {
    await initialize();
    await tester.pumpWidget(app(HomeScreen(), LanguageService.english));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(
        const ValueKey('story_banner_chanakya_muni'),
        skipOffstage: false,
      ),
      findsWidgets,
    );
    Get.find<SearchTabController>().query.value = '';
    await tester.pumpWidget(
      app(const Scaffold(body: SearchTab()), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Chanakya Muni'), findsWidgets);
    Get.find<SearchTabController>().query.value = 'Chanakya';
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Chanakya Muni'), findsWidgets);
  });

  for (final locale in LanguageService.supported) {
    testWidgets('${locale.languageCode} localized search finds Chanakya', (
      tester,
    ) async {
      await initialize();
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.find<SearchTabController>().query.value =
          switch (locale.languageCode) {
            'kn' => 'ಚಾಣಕ್ಯ ಮುನಿ',
            'hi' => 'चाणक्य मुनि',
            _ => 'Chanakya Muni',
          };
      await tester.pumpWidget(app(const Scaffold(body: SearchTab()), locale));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text(chanakyaTextFor(locale.languageCode)['chanakya_title']!),
        findsWidgets,
      );
    });
  }

  testWidgets('Continue Reading resumes prose and comic separately', (
    tester,
  ) async {
    await initialize();
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition(id, 6);
    progress.saveComicPosition(id, 5);
    await tester.pumpWidget(
      app(
        BahubaliDetailScreen(storyOverride: storyForId(id)),
        LanguageService.english,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('continue_reading'.tr), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('story_detail_read_story')));
    await tester.pump(const Duration(milliseconds: 500));
    await dismissBadgeDialogs(tester);
    expect(Get.find<ReaderController>().currentPage.value, 6);
    Get.back();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(
      find.byKey(const ValueKey('story_detail_read_comic')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('story_detail_read_comic')));
    await tester.pump(const Duration(milliseconds: 500));
    await dismissBadgeDialogs(tester);
    expect(Get.find<ComicController>().currentPage.value, 5);
    expect(progress.readerPosition(id), 6);
  });

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? 'comic' : 'story'} completion returns to detail without quiz',
      (tester) async {
        await initialize();
        final progress = Get.find<ProgressService>();
        if (comic) {
          progress.saveComicPosition(id, 10);
        } else {
          progress.saveReaderPosition(id, 14);
        }
        await tester.pumpWidget(
          app(
            BahubaliDetailScreen(storyOverride: storyForId(id)),
            LanguageService.english,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(
          find.byKey(
            ValueKey(
              comic ? 'story_detail_read_comic' : 'story_detail_read_story',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await dismissBadgeDialogs(tester);
        expect(
          find.byType(comic ? ComicReaderScreen : StoryReaderScreen),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('finish'.tr), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('finish'.tr));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(BahubaliDetailScreen), findsOneWidget);
        expect(find.byType(QuizIntroScreen), findsNothing);
        expect(
          comic ? progress.comicPosition(id) : progress.readerPosition(id),
          0,
        );
      },
    );
  }
}
