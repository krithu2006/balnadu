import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/vidyucchora_story.dart';
import 'package:jain_stories_app/data/vidyucchora_art_direction.dart';
import 'package:jain_stories_app/data/vidyucchora_comic.dart';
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
  test(
    'legacy Vidyucchora resume migration preserves events and is idempotent',
    () async {
      await initialize();
      final prefs = await SharedPreferences.getInstance();
      final profiles = Get.find<ProfileService>();
      final progress = Get.find<ProgressService>();
      for (final index in [0, 9, 10, 11, 17, 18, 99, -1]) {
        await prefs.remove(
          profiles.scopedKey('progress_vidyucchora_sequence_v2'),
        );
        await prefs.setString(
          profiles.scopedKey('progress_reader_positions'),
          jsonEncode({'vidyucchora': index, 'bahubali': 5}),
        );
        await prefs.setString(
          profiles.scopedKey('progress_comic_positions'),
          jsonEncode({'vidyucchora': index, 'bahubali': 4}),
        );
        progress.reloadFromStorage();
        final expected = (index >= 11 ? index + 1 : index).clamp(0, 19);
        expect(progress.readerPosition(id), expected);
        expect(progress.comicPosition(id), expected);
        expect(progress.readerPosition('bahubali'), 5);
        expect(progress.comicPosition('bahubali'), 4);
        progress.reloadFromStorage();
        expect(progress.readerPosition(id), expected);
        expect(progress.comicPosition(id), expected);
      }
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);
  test('registry retains ID and no unrelated quiz fallback', () {
    expect(allStories().where((s) => s.id == id), hasLength(1));
    expect(storyForId(id).comicPageCount, 20);
    expect(
      storyForId(id).characters,
      containsAll(['Yamadanda', 'Vamaratha', 'Gunadhara', 'Shivagupta']),
    );
    expect(storyForId(id).characters, isNot(contains('Jayandhara')));
    expect(storyForId(id).virtues, containsAll(['Forgiveness', 'Vairagya']));
    expect(quizForStory(id), isEmpty);
    expect(quizForStory(id, variant: QuizVariant.comic), isEmpty);
  });
  for (final locale in LanguageService.supported) {
    test(
      '${locale.languageCode}: 19 source scenes and a separate moral in both modes',
      () {
        Get.locale = locale;
        final source = approved[locale.languageCode] as Map<String, dynamic>;
        final story = storyForId(id);
        final comics = vidyucchoraComicPages();
        expect(story.title, source['title']);
        expect(story.description, source['summary']);
        expect(story.pages, hasLength(20));
        expect(comics, hasLength(20));
        for (var n = 1; n <= 20; n++) {
          final prose = story.pages[n - 1];
          final comic = comics[n - 1];
          expect(prose.title, source['p${n}_title']);
          expect(prose.text, source['p$n']);
          expect(prose.text, isNot(contains('**')));
          expect(comic.title, prose.title);
          expect(comic.panels, hasLength(2));
          expect(comic.screenplay, isFalse);
          expect(
            comic.imagePath,
            '$vidyucchoraArtFolder/comic/page_${n.toString().padLeft(2, '0')}.jpg',
          );
          for (var panel = 0; panel < 2; panel++) {
            final key = 'c${n}_${panel == 0 ? 't' : 'b'}';
            expect(comic.panels[panel].captions, [source[key]]);
            expect(comic.panels[panel].visualDirection, isNotEmpty);
            final bubbles = comic.panels[panel].speechBubbles;
            if (source['${key}_d'] == null) {
              expect(bubbles, isEmpty);
            } else {
              expect(bubbles.single.line, source['${key}_d']);
              expect(bubbles.single.character, source['${key}_speaker']);
              expect(bubbles.single.line, isNotEmpty);
              // Each speech line consists only of quotes from this prose page.
              final quotes = RegExp(
                '“([^”]+)”',
              ).allMatches(prose.text).map((q) => q.group(1)!).toList();
              expect(
                n == 2
                    ? quotes.contains(bubbles.single.line)
                    : quotes.join(' ').contains(bubbles.single.line),
                isTrue,
              );
            }
          }
          expect(comic.imagePrompt, contains('Digambara'));
          expect(comic.imagePrompt, contains('traditionally naked'));
          expect(comic.imagePrompt, contains('No Buddhist iconography'));
          expect(prose.sceneDescription, contains('child-friendly'));
        }
        expect(
          story.pages[18].text,
          contains(
            {
              'en': 'moksha',
              'hi': 'मोक्ष',
              'kn': 'ಮೋಕ್ಷ',
            }[locale.languageCode]!,
          ),
        );
        expect(
          story.pages.last.title,
          {
            'en': 'Moral of the Story',
            'hi': 'कहानी की सीख',
            'kn': 'ಕಥೆಯ ನೀತಿ',
          }[locale.languageCode],
        );
        expect(story.pages.last.layoutType, StoryPageLayout.illustrated);
        expect(comics.last.moralImagePath, story.pages.last.imagePath);
      },
    );
  }
  test(
    'source plot and visual directions replace the contradictory old version',
    () {
      Get.locale = LanguageService.english;
      final pages = storyForId(id).pages;
      expect(pages[0].text, contains('Siddhartha'));
      expect(pages[4].text, contains('anjana'));
      expect(pages[5].text, contains('healthy'));
      expect(pages[7].text, contains('stole it'));
      expect(pages[8].text, contains('seventh day'));
      expect(pages[9].text, contains('pratyanjana'));
      expect(pages[10].text, contains('Shivagupta'));
      expect(pages[13].text, contains('returned'));
      expect(pages[15].text, contains('Vidyudanga'));
      expect(pages[16].text, contains('Gunadhara'));
      expect(pages[16].text, contains('twelve years'));
      expect(pages[16].text, contains('five hundred'));
      expect(pages[17].text, contains('stood motionless'));
      expect(pages[18].text, contains('shukla dhyana'));
      final text = pages.map((p) => p.text).join(' ');
      for (final obsolete in [
        'Rajagriha',
        'Jayandhara',
        'Sallekhana',
        'higher state',
        'left it untouched',
      ]) {
        expect(text, isNot(contains(obsolete)));
      }
      expect(vidyucchoraScenes[17][1], contains('stands in kayotsarga'));
      expect(
        Directory(vidyucchoraArtFolder)
            .listSync(recursive: true)
            .whereType<File>()
            .map((f) => f.path)
            .where((p) => p.endsWith('.jpg')),
        hasLength(22),
      );
      expect(
        File('$vidyucchoraArtFolder/cover.png').lengthSync(),
        greaterThan(0),
      );
      expect(
        File('$vidyucchoraArtFolder/moral.png').lengthSync(),
        greaterThan(0),
      );
    },
  );
  test('all final artwork is bundled with correct proportions', () async {
    for (final n in [11, 12]) {
      final page = storyForId(id).pages[n - 1];
      expect(page.layoutType, StoryPageLayout.illustrated);
      final image = img.decodeJpg(
        (await rootBundle.load(page.imagePath)).buffer.asUint8List(),
      )!;
      expect(image.width, 1536);
      expect(image.height, 864);
    }
    for (final page in vidyucchoraComicPages()) {
      final bytes = (await rootBundle.load(
        page.imagePath,
      )).buffer.asUint8List();
      expect(bytes.take(3), [255, 216, 255]);
      final decoded = img.decodeJpg(bytes)!;
      expect(decoded.width, 1024);
      expect(decoded.height, 1536);
    }
    for (final path in ['cover.png', 'moral.png']) {
      final decoded = img.decodePng(
        (await rootBundle.load(
          '$vidyucchoraArtFolder/$path',
        )).buffer.asUint8List(),
      )!;
      expect(decoded.width, path == 'cover.png' ? 1024 : 1536);
      expect(decoded.height, path == 'cover.png' ? 1536 : 864);
    }
    final manifest =
        jsonDecode(File('docs/vidyucchora_artwork.json').readAsStringSync())
            as Map<String, dynamic>;
    final mapped = manifest['pages'] as List;
    expect(mapped, hasLength(20));
    for (var n = 1; n <= 20; n++) {
      expect(mapped[n - 1]['story_page'], n);
      expect(mapped[n - 1]['comic_page'], n);
      expect(
        mapped[n - 1]['comic_asset'],
        vidyucchoraComicPages()[n - 1].imagePath,
      );
      expect(mapped[n - 1]['source_event'], n == 20 ? isNull : isNotEmpty);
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
      progress.saveReaderPosition(id, 19);
      progress.saveComicPosition(id, 19);
      var storyFinished = false, comicFinished = false;
      final reader = Get.put(ReaderController(id));
      expect(reader.currentPage.value, 19);
      reader.onStoryFinished = () => storyFinished = true;
      reader.finishStory();
      final comic = Get.put(ComicController(id));
      expect(comic.currentPage.value, 19);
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
          for (var n = 0; n < 20; n++) {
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
            'forgiveness',
            'Mithila',
            'self-restraint',
            'ahimsa',
          ],
          'hi': [
            'विद्युच्चोर',
            'सत्य',
            'क्षमा',
            'मिथिला',
            'आत्मसंयम',
            'अहिंसा',
          ],
          'kn': [
            'ವಿದ್ಯುಚ್ಚೋರ',
            'ಸತ್ಯ',
            'ಕ್ಷಮೆ',
            'ಮಿಥಿಲಾ',
            'ಆತ್ಮಸಂಯಮ',
            'ಅಹಿಂಸೆ',
          ],
        }[locale.languageCode]!;
        await tester.pumpWidget(app(const Scaffold(body: SearchTab()), locale));
        for (final q in queries) {
          Get.find<SearchTabController>().query.value = q;
          await tester.pump(const Duration(milliseconds: 400));
          final viewport = find.byKey(const ValueKey('discover_scroll_view'));
          final list = find
              .descendant(of: viewport, matching: find.byType(Scrollable))
              .first;
          tester.state<ScrollableState>(list).position.jumpTo(0);
          await tester.pump();
          await tester.scrollUntilVisible(
            find.text(storyForId(id).title),
            150,
            scrollable: list,
            maxScrolls: 16,
          );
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
      find.text('Vidyucchora Muni'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vidyucchora Muni'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
