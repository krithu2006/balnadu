import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/vidyucchora_story.dart';
import 'package:jain_stories_app/data/vidyucchora_comic.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'color_theme_test.dart' show initialize;
import 'cloud/cloud_sync_test.dart' as cloud;

const id = 'vidyucchora';
final approved =
    jsonDecode(
          File(
            'test/fixtures/vidyucchora_approved_content.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>;
Widget app(Widget home, Locale locale, {bool dark = false}) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: LanguageService.english,
  theme: AppTheme.forLocale(locale, dark ? AppPalette.dark : AppPalette.light),
  home: home,
);
void phone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 700);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);
  test('unique appended registry entry and no unapproved quiz', () {
    expect(allStories().where((s) => s.id == id), hasLength(1));
    expect(allStories().last.id, id);
    expect(storyForId(id).id, id);
    expect(storyForId(id).comicPageCount, 8);
    expect(storyForId(id).virtues, [
      'Truth',
      'SelfRestraint',
      'KeepingWord',
      'Ahimsa',
      'SpiritualTransformation',
    ]);
    expect(quizForStory(id), isEmpty);
    expect(quizForStory(id, variant: QuizVariant.comic), isEmpty);
  });
  for (final locale in LanguageService.supported) {
    test(
      '${locale.languageCode}: exact approved metadata, aligned prose and overlays',
      () {
        Get.locale = locale;
        final source = approved[locale.languageCode] as Map<String, dynamic>;
        final story = storyForId(id);
        expect(story.title, source['title']);
        expect(story.description, source['summary']);
        expect(story.storyCardDescription, source['description']);
        expect(story.pages, hasLength(12));
        expect(vidyucchoraIllustratedPages, {2, 7, 10, 12});
        for (var n = 1; n <= 12; n++) {
          final page = story.pages[n - 1];
          expect(page.title, source['p${n}_title']);
          expect(page.text, source['p$n']);
          expect(page.text, isNot(contains('**')));
          final illustrated = {2, 7, 10, 12}.contains(n);
          expect(
            page.imagePath,
            illustrated
                ? '$vidyucchoraArtFolder/story/story_${n.toString().padLeft(2, '0')}.jpg'
                : '',
          );
          expect(
            page.layoutType,
            illustrated
                ? StoryPageLayout.illustrated
                : StoryPageLayout.textOnly,
          );
        }
        final pages = vidyucchoraComicPages();
        expect(pages, hasLength(8));
        var captions = 0, bubbles = 0;
        for (var n = 1; n <= 8; n++) {
          final page = pages[n - 1];
          expect(page.layout, ComicPageLayout.twoPanels);
          expect(page.aspectRatio, 2 / 3);
          expect(page.panels, hasLength(2));
          expect(page.top!.heightWeight, page.bottom!.heightWeight);
          for (var p = 0; p < 2; p++) {
            final panel = page.panels[p];
            final key = 'c${n}_${p == 0 ? 't' : 'b'}';
            expect(
              panel.captions,
              source[key] == null ? <String>[] : [source[key]],
            );
            expect(
              panel.speechBubbles.map((b) => b.line),
              source['${key}_d'] == null ? <String>[] : [source['${key}_d']],
            );
            captions += panel.captions.length;
            bubbles += panel.speechBubbles.length;
            for (final zone in [
              if (panel.captionSafeZone != null) panel.captionSafeZone!,
              ...panel.speechBubbles.map((b) => b.safeZone!),
            ]) {
              expect(zone.left + zone.width, lessThanOrEqualTo(1));
              expect(zone.top + zone.height, lessThanOrEqualTo(1));
            }
          }
        }
        expect(captions, 10);
        expect(bubbles, 4);
        expect(
          story.pages.last.text,
          contains(
            {
              'en': 'higher state',
              'hi': 'उच्च गति',
              'kn': 'ಉನ್ನತ ಗತಿಯನ್ನು',
            }[locale.languageCode]!,
          ),
        );
        expect(story.pages.last.text.toLowerCase(), isNot(contains('moksha')));
      },
    );
  }
  test('13 real JPEGs have expected dimensions and are declared', () async {
    final files = Directory(
      vidyucchoraArtFolder,
    ).listSync(recursive: true).whereType<File>().toList();
    expect(files, hasLength(13));
    for (final file in files) {
      final bytes = file.readAsBytesSync();
      expect(bytes.take(3), [255, 216, 255]);
      final image = img.decodeJpg(bytes)!;
      final name = file.path.replaceAll('\\', '/');
      final landscape = name.contains('/story/');
      expect(image.width, landscape ? 1536 : 1024);
      expect(
        image.height,
        landscape
            ? (name.endsWith('02.jpg') || name.endsWith('12.jpg') ? 864 : 1152)
            : 1536,
      );
      expect((await rootBundle.load(name)).lengthInBytes, bytes.length);
    }
    expect(
      storyForId(id).coverImagePath,
      '$vidyucchoraArtFolder/thumbnail.jpg',
    );
    final yaml = File('pubspec.yaml').readAsStringSync();
    for (final path in [
      '$vidyucchoraArtFolder/',
      '$vidyucchoraArtFolder/story/',
      '$vidyucchoraArtFolder/comic/',
    ]) {
      expect(yaml, contains('    - $path'));
    }
  });
  test(
    'generic story/comic resume, reading time and cloud workspace isolation',
    () async {
      final h = await cloud.setup();
      h.progress.saveReaderPosition(id, 6);
      h.progress.saveComicPosition(id, 3);
      await h.flush();
      expect(homeJourneys([storyForId(id)], h.progress).map((j) => j.index), [
        6,
        3,
      ]);
      await h.login('A');
      expect(h.progress.readerPosition(id), 0);
      h.progress.saveReaderPosition(id, 9);
      h.progress.saveComicPosition(id, 5);
      h.progress.addReadingTime(
        const Duration(seconds: 75),
        storyId: id,
        kind: ReadingTimeKind.story,
      );
      await h.push();
      expect(jsonEncode(h.repo.accounts['A']!.snapshot.toJson()), contains(id));
      await h.login('B');
      expect(h.progress.readerPosition(id), 0);
      expect(h.progress.comicPosition(id), 0);
      await h.auth.signOut();
      await h.settled();
      expect(h.progress.readerPosition(id), 6);
      expect(h.progress.comicPosition(id), 3);
      await h.login('A');
      expect(h.progress.readerPosition(id), 9);
      expect(h.progress.comicPosition(id), 5);
      expect(h.progress.readingSecondsFor(id), 75);
    },
  );
  testWidgets(
    'no-quiz completion uses existing finish callbacks and clears positions',
    (tester) async {
      await initialize();
      Get.locale = LanguageService.english;
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition(id, 11);
      progress.saveComicPosition(id, 7);
      var storyFinished = false, comicFinished = false;
      final reader = Get.put(ReaderController(id));
      expect(reader.currentPage.value, 11);
      reader.onStoryFinished = () => storyFinished = true;
      reader.finishStory();
      final comic = Get.put(ComicController(id));
      expect(comic.currentPage.value, 7);
      comic.onComicFinished = () => comicFinished = true;
      comic.finishComic();
      expect(storyFinished && comicFinished, isTrue);
      expect(progress.readerPosition(id), 0);
      expect(progress.comicPosition(id), 0);
      expect(progress.comicsCompleted.value, 1);
      expect(progress.comicLanguagesCompleted, contains('en'));
      await tester.pump();
    },
  );
  for (final style in ReaderStyle.values) {
    for (final comic in [false, true]) {
      testWidgets(
        '$style detail opens ${comic ? 'comic' : 'story'} at page 1; language preserves page',
        (tester) async {
          await initialize();
          await Get.find<LanguageService>().init();
          Get.locale = LanguageService.english;
          Get.find<SettingsService>().setReaderStyle(style);
          phone(tester);
          await tester.pumpWidget(
            app(
              BahubaliDetailScreen(storyOverride: storyForId(id)),
              LanguageService.english,
            ),
          );
          await tester.pump(const Duration(milliseconds: 600));
          final action = find.byKey(
            ValueKey(
              comic ? 'story_detail_read_comic' : 'story_detail_read_story',
            ),
          );
          await tester.ensureVisible(action);
          await tester.pump(const Duration(milliseconds: 300));
          await tester.tap(action);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 800));
          final page = comic
              ? Get.find<ComicController>().currentPage
              : Get.find<ReaderController>().currentPage;
          expect(page.value, 0);
          if (!comic) {
            expect(
              find.byType(
                style == ReaderStyle.pageFlip ? PageFlipView : VerticalFlowView,
              ),
              findsOneWidget,
            );
          }
          if (style == ReaderStyle.verticalFlow) {
            final navigation = comic
                ? Get.find<ComicController>().verticalController
                : Get.find<ReaderController>().verticalController;
            for (var turn = 0; turn < 4; turn++) {
              navigation.next();
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 450));
              await tester.pump(const Duration(milliseconds: 100));
            }
          } else {
            page.value = 4;
          }
          for (final locale in [
            LanguageService.hindi,
            LanguageService.kannada,
          ]) {
            Get.find<LanguageService>().setLanguage(locale);
            await tester.pump(const Duration(milliseconds: 500));
            expect(page.value, 4);
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
  for (final locale in LanguageService.supported) {
    for (final dark in [false, true]) {
      testWidgets(
        '${locale.languageCode} dark=$dark all comic overlays and zoom at 320dp',
        (tester) async {
          await initialize();
          Get.locale = locale;
          phone(tester);
          await tester.pumpWidget(
            app(ComicReaderScreen(storyId: id), locale, dark: dark),
          );
          await tester.pump(const Duration(milliseconds: 700));
          expect(
            tester
                .widget<Text>(find.text(storyForId(id).title).first)
                .style!
                .fontFamily,
            AppFonts.display(
              locale,
              base: const TextStyle(fontWeight: FontWeight.w700),
            ).fontFamily,
          );
          for (var n = 0; n < 8; n++) {
            Get.find<ComicController>().currentPage.value = n;
            await tester.pump(const Duration(milliseconds: 400));
            expect(
              tester.takeException(),
              isNull,
              reason: 'comic page ${n + 1}',
            );
          }
          await tester.tap(
            find.byKey(const ValueKey('comic_magnifier_button')),
          );
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      '${locale.languageCode} search matches approved title and translated virtue terms',
      (tester) async {
        await initialize();
        Get.locale = locale;
        final queries = <String, List<String>>{
          'en': [
            'Vidyucchora',
            'truth',
            'vow',
            'thief',
            'self-restraint',
            'ahimsa',
          ],
          'hi': ['विद्युच्चोर', 'सत्य', 'व्रत', 'चोर', 'आत्मसंयम', 'अहिंसा'],
          'kn': ['ವಿದ್ಯುಚ್ಚೋರ', 'ಸತ್ಯ', 'ವ್ರತ', 'ಕಳ್ಳ', 'ಆತ್ಮಸಂಯಮ', 'ಅಹಿಂಸೆ'],
        }[locale.languageCode]!;
        await tester.pumpWidget(app(const Scaffold(body: SearchTab()), locale));
        for (final q in queries) {
          Get.find<SearchTabController>().query.value = q;
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text(storyForId(id).title), findsWidgets, reason: q);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Home and All Stories include the new catalog entry', (
    tester,
  ) async {
    await initialize();
    Get.locale = LanguageService.english;
    await tester.pumpWidget(app(HomeScreen(), LanguageService.english));
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.byKey(
        const ValueKey('story_banner_vidyucchora'),
        skipOffstage: false,
      ),
      findsWidgets,
    );
    await tester.pumpWidget(
      app(const AllStoriesPage(), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(
      find.text('Vidyucchora'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vidyucchora'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
