import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/gajakumara_comic.dart';
import 'package:jain_stories_app/data/gajakumara_story.dart';
import 'package:jain_stories_app/data/gajakumara_translations.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/story_list_card.dart';

import 'color_theme_test.dart' show initialize;

const id = 'gajakumara_muni';
final approved =
    jsonDecode(
          File(
            'test/fixtures/gajakumara_approved_content.json',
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

  test('registry, metadata, paths, and quiz status', () {
    expect(allStories().map((story) => story.id), contains(id));
    final story = storyForId(id);
    expect(story.id, id);
    expect(story.pages, hasLength(10));
    expect(story.comicPageCount, 8);
    expect(story.chapters, isEmpty);
    expect(story.virtues, [
      'Forgiveness',
      'Patience',
      'Detachment',
      'InnerPeace',
      'FreedomFromAnger',
      'AtmaKalyana',
    ]);
    expect(story.coverImagePath, '$gajakumaraStoryArtFolder/thumbnail.jpg');
    expect(storyDetailHeroPath(story), '$gajakumaraStoryArtFolder/hero.jpg');
    expect(
      story.cardBannerPath,
      'assets/images/story_banners/gajakumara_muni_banner.jpg',
    );
    expect(story.storyCardDescription, story.description);
    expect(story.readingTimeMinutes, greaterThan(0));
    expect(quizForStory(id), isEmpty);
  });

  test('finalized titles and short descriptions are exact in all locales', () {
    const expected = <String, (String, String)>{
      'en': (
        'Gajakumara Muni — The Victory of Forgiveness',
        'A young prince renounces worldly life and meets terrible suffering with patience, forgiveness, and unshaken inner peace.',
      ),
      'kn': (
        'ಗಜಕುಮಾರ ಮುನಿ — ಕ್ಷಮೆಯ ವಿಜಯ',
        'ಲೌಕಿಕ ಜೀವನವನ್ನು ತ್ಯಜಿಸಿದ ಯುವರಾಜನು ಭೀಕರ ಕಷ್ಟವನ್ನೂ ತಾಳ್ಮೆ, ಕ್ಷಮೆ ಮತ್ತು ಅಚಲ ಮನಶ್ಶಾಂತಿಯಿಂದ ಎದುರಿಸಿದ ಕಥೆ.',
      ),
      'hi': (
        'गजकुमार मुनि — क्षमा की विजय',
        'एक युवा राजकुमार सांसारिक जीवन त्यागकर भयंकर कष्ट का सामना धैर्य, क्षमा और अडिग मन की शांति से करता है।',
      ),
    };
    for (final entry in expected.entries) {
      final text = gajakumaraTextFor(entry.key);
      expect(text['gaja_title'], entry.value.$1);
      expect(text['gaja_description'], entry.value.$2);
    }
  });

  for (final locale in LanguageService.supported) {
    final code = locale.languageCode;
    test('$code exact approved prose and comic text', () {
      Get.locale = locale;
      final strings = gajakumaraTextFor(code);
      final source = approved[code] as Map<String, dynamic>;
      final story = gajakumaraMuniStory();
      expect(story.title, strings['gaja_title']);
      expect(story.description, strings['gaja_description']);
      expect(story.title, isNotEmpty);
      expect(story.description, isNotEmpty);
      for (var n = 1; n <= 10; n++) {
        final page = story.pages[n - 1];
        final illustrated = gajakumaraIllustratedPages.contains(n);
        expect(page.text, source['gaja_p$n']);
        expect(page.title, isEmpty);
        expect(
          page.layoutType,
          illustrated ? StoryPageLayout.illustrated : StoryPageLayout.textOnly,
        );
        expect(
          page.imagePath,
          illustrated
              ? '$gajakumaraStoryArtFolder/page_${n.toString().padLeft(2, '0')}.jpg'
              : '',
        );
      }
      final comic = gajakumaraComicPages();
      expect(comic, hasLength(8));
      for (var n = 1; n <= 8; n++) {
        final page = comic[n - 1];
        expect(
          page.imagePath,
          '$gajakumaraComicArtFolder/page_${n.toString().padLeft(2, '0')}.jpg',
        );
        expect(page.aspectRatio, comicPageAspectRatio);
        expect(page.panels, hasLength(2));
        for (final side in ['t', 'b']) {
          final panel = side == 't' ? page.top! : page.bottom!;
          final key = 'gaja_c${n}_$side';
          expect(panel.captions, [source[key]]);
          expect(panel.captionSafeZone, isNotNull);
          final hasThought = source.containsKey('${key}_d1');
          expect(panel.speechBubbles, hasLength(hasThought ? 1 : 0));
          if (hasThought) {
            final thought = panel.speechBubbles.single;
            expect(thought.kind, BubbleKind.thought);
            expect(thought.line, source['${key}_d1']);
            expect(thought.character, source['${key}_d1_speaker']);
            expect(thought.safeZone, isNotNull);
          }
        }
      }
    });
  }

  testWidgets('all 17 final-path demo assets are bundled', (tester) async {
    final story = gajakumaraMuniStory();
    final paths = <String>{
      story.coverImagePath,
      story.heroImagePath,
      story.cardBannerPath,
      ...story.pages
          .where((page) => page.imagePath.isNotEmpty)
          .map((page) => page.imagePath),
      ...gajakumaraComicPages().map((page) => page.imagePath),
    };
    expect(paths, hasLength(17));
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
      final data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(1000), reason: path);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/images/stories/gajakumara_muni/'));
    expect(pubspec, contains('assets/images/comics/gajakumara_muni/'));
  });

  test(
    'story and comic progress save, restore, and clear separately',
    () async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition(id, 6);
      progress.saveComicPosition(id, 5);
      final restored = await ProgressService().init();
      expect(restored.readerPosition(id), 6);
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
    testWidgets(
      '${locale.languageCode} card, detail and both readers fit 320dp',
      (tester) async {
        await initialize();
        smallPhone(tester);
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        final story = storyForId(id);
        await tester.pumpWidget(
          app(
            Scaffold(
              body: StoryListCard(story: story, onTap: () {}),
            ),
            locale,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(story.title), findsOneWidget);
        expect(
          find.byKey(const ValueKey('story_banner_gajakumara_muni')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('story_thumbnail_gajakumara_muni')),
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
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(app(ComicReaderScreen(story: story), locale));
        await tester.pump(const Duration(milliseconds: 500));
        final controller = Get.find<ComicController>();
        for (var n = 0; n < 8; n++) {
          controller.currentPage.value = n;
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            tester.takeException(),
            isNull,
            reason: '${locale.languageCode} comic ${n + 1}',
          );
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('Home and Search discover Gajakumara through the registry', (
    tester,
  ) async {
    await initialize();
    await tester.pumpWidget(app(HomeScreen(), LanguageService.english));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(
        const ValueKey('story_banner_gajakumara_muni'),
        skipOffstage: false,
      ),
      findsWidgets,
    );
    Get.find<SearchTabController>().query.value = 'Gajakumara';
    await tester.pumpWidget(
      app(const Scaffold(body: SearchTab()), LanguageService.english),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(gajakumaraEN['gaja_title']!), findsWidgets);
  });

  for (final locale in LanguageService.supported) {
    testWidgets(
      '${locale.languageCode} Search and All Stories list Gajakumara',
      (tester) async {
        await initialize();
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        final title = gajakumaraTextFor(locale.languageCode)['gaja_title']!;
        Get.find<SearchTabController>().query.value = title.split(' ').first;
        await tester.pumpWidget(app(const Scaffold(body: SearchTab()), locale));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(title), findsWidgets);
        Get.find<SearchTabController>().clearAll();
        await tester.pumpWidget(app(const AllStoriesPage(), locale));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.scrollUntilVisible(
          find.text(title),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(title, skipOffstage: false), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Continue Reading opens saved story and comic positions', (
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
    expect(Get.find<ReaderController>().currentPage.value, 6);
    Get.back();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(
      find.byKey(const ValueKey('story_detail_read_comic')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('story_detail_read_comic')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.find<ComicController>().currentPage.value, 5);
  });

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? 'comic' : 'story'} completion uses existing no-quiz flow',
      (tester) async {
        await initialize();
        final progress = Get.find<ProgressService>();
        if (comic) {
          progress.saveComicPosition(id, 7);
        } else {
          progress.saveReaderPosition(id, 9);
        }
        await tester.pumpWidget(
          app(
            BahubaliDetailScreen(storyOverride: storyForId(id)),
            LanguageService.english,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final action = find.byKey(
          ValueKey(
            comic ? 'story_detail_read_comic' : 'story_detail_read_story',
          ),
        );
        await tester.ensureVisible(action);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(action);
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
        expect(
          comic ? progress.comicPosition(id) : progress.readerPosition(id),
          0,
        );
      },
    );
  }
}
