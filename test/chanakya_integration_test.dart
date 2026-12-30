import 'dart:convert';
import 'dart:io';
import 'package:image/image.dart' as image;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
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

Future<void> _revealActions(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('stable registry, metadata and quiz handoff', () {
    final stories = allStories();
    expect(stories.where((s) => s.id == id), hasLength(1));
    final story = storyForId(id);
    expect(story.pages, hasLength(42));
    expect(story.comicPageCount, 41);
    expect(story.virtues, ['Forgiveness', 'Vairagya', 'InnerPeace', 'Tapas']);
    expect(story.cardBannerPath, approved['special_assets']['banner']);
    expect(story.coverImagePath, approved['special_assets']['thumbnail']);
    expect(storyDetailHeroPath(story), approved['special_assets']['hero']);
    expect(
      story.characters,
      containsAll(['Chandrabhukta', 'Bindusagara', 'Kapi', 'AcharyaMativara']),
    );
    expect(quizForStory(id), isEmpty);
  });

  for (final locale in LanguageService.supported) {
    final code = locale.languageCode;
    test('$code exact approved story, moral, comic and speakers', () {
      Get.locale = locale;
      final story = chanakyaMuniStory();
      final comic = chanakyaComicPages();
      final sourcePages = approved['pages'] as List;
      expect(story.pages, hasLength(42));
      expect(comic, hasLength(41));
      for (var index = 0; index < 41; index++) {
        final source = sourcePages[index] as Map;
        final page = story.pages[index];
        expect(page.text, source['story_text'][code]);
        expect(page.title, source['story_title'][code]);
        expect(page.imagePath, source['story_image']);
        expect(page.layoutType, StoryPageLayout.illustrated);
        expect(comic[index].imagePath, source['comic_image']);
        expect(comic[index].layout, ComicPageLayout.twoPanels);
        expect(comic[index].panels, hasLength(2));
        expect(comic[index].aspectRatio, comicPageAspectRatio);
        for (final side in ['top', 'bottom']) {
          final script = source['comic_panels'][side] as Map;
          final panel = side == 'top'
              ? comic[index].top!
              : comic[index].bottom!;
          expect(panel.sceneDescription, script['scene']);
          expect(panel.heightWeight, 1);
          expect(panel.captions, [script['caption_$code']]);
          expect(panel.captions.single.length, lessThan(200));
          expect(panel.captionSafeZone, isNotNull);
          final line = script['dialogue_$code'];
          final silent = ['', '—', '–', '-'].contains(line);
          expect(panel.speechBubbles, hasLength(silent ? 0 : 1));
          if (!silent) {
            expect(panel.speechBubbles.single.line, line);
            expect(panel.speechBubbles.single.character, isNotEmpty);
            expect(panel.speechBubbles.single.safeZone, isNotNull);
          }
        }
      }
      final moral = approved['moral'] as Map;
      expect(story.pages.last.text, moral['text'][code]);
      expect(story.pages.last.title, moral['title'][code]);
      expect(story.pages.last.imagePath, moral['image']);
      expect(comic.every((p) => p.imagePath != moral['image']), isTrue);
      if (code == 'en') {
        expect(
          story.pages[40].text,
          contains('Sarvartha Vimana of Sanatkumara Kalpa'),
        );
        expect(story.pages[40].text, isNot(contains('liberation')));
      }
    });
  }

  test('all 87 actual JPEGs are unique, correct dimensions and bundled', () {
    final source = approved['pages'] as List;
    final paths = <String>{
      for (final page in source) page['story_image'] as String,
      for (final page in source) page['comic_image'] as String,
      ...Map<String, dynamic>.from(
        approved['special_assets'] as Map,
      ).values.cast<String>(),
      approved['moral']['image'] as String,
    };
    expect(paths, hasLength(87));
    final bytesSeen = <String>{};
    for (final path in paths) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: path);
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(1000), reason: path);
      final decoded = image.decodeImage(bytes)!;
      expect(
        image.findDecoderForData(bytes),
        isA<image.JpegDecoder>(),
        reason: path,
      );
      expect(
        (decoded.width, decoded.height),
        path.contains('/comic/')
            ? (1024, 1536)
            : path.endsWith('/thumbnail.jpg')
            ? (1024, 1024)
            : (1672, 941),
        reason: path,
      );
      expect(
        bytesSeen.add(base64Encode(bytes)),
        isTrue,
        reason: 'Duplicate filler: $path',
      );
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/stories/chanakya_muni/'));
    expect(pubspec, contains('assets/stories/chanakya_muni/story/'));
    expect(pubspec, contains('assets/stories/chanakya_muni/comic/'));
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
    testWidgets('${locale.languageCode} all 41 comic pages fit 320dp', (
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
      for (var index = 0; index < 41; index++) {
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
    Get.find<SearchTabController>().library.value = true;
    await tester.pumpWidget(
      app(const Scaffold(body: SearchTab()), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(
      find.text('Chanakya Muni'),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('discover_scroll_view')),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 16,
    );
    expect(find.text('Chanakya Muni'), findsWidgets);
    Get.find<SearchTabController>().focusSearchField();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Chanakya');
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
    await _revealActions(tester);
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
          progress.saveComicPosition(id, 40);
        } else {
          progress.saveReaderPosition(id, 41);
        }
        await tester.pumpWidget(
          app(
            BahubaliDetailScreen(storyOverride: storyForId(id)),
            LanguageService.english,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await _revealActions(tester);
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
        await dismissBadgeDialogs(tester);
        final returnToDetail = find.text('reader_completion_return'.tr);
        expect(returnToDetail, findsOneWidget);
        await tester.ensureVisible(returnToDetail);
        await tester.tap(returnToDetail);
        await tester.pumpAndSettle();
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
