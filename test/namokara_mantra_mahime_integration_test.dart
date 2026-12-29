import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

const _id = 'namokara_mantra_mahime';
const _titles = {
  'en': 'The Glory of the Namokara Mantra',
  'kn': 'ಣಮೋಕಾರ ಮಂತ್ರದ ಮಹಿಮೆ',
  'hi': 'णमोकार मंत्र की महिमा',
};
const _shortTitles = {
  'en': 'Navkar Mantra',
  'kn': 'ಣಮೋಕಾರ ಮಂತ್ರ',
  'hi': 'णमोकार मंत्र',
};
const _morals = {
  'en':
      'Through the power of the Namokara Mantra, even an animal attained an exalted state. Why, then, should we not be able to attain liberation?',
  'kn':
      'ಣಮೋಕಾರಮಂತ್ರದ ಪ್ರಭಾವದಿಂದ ಒಂದು ಪಶುವು ಉಚ್ಚ ಪದವಿಯನ್ನು ಹೊಂದಿತು. ಅಂದಮೇಲೆ ನಾವು ಯಾಕೆ ಮುಕ್ತರಾಗಲಿಕ್ಕಿಲ್ಲ?',
  'hi':
      'णमोकार मंत्र के प्रभाव से एक पशु ने भी उच्च पद प्राप्त किया। फिर हम मुक्ति क्यों नहीं प्राप्त कर सकते?',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final locale in LanguageService.supported) {
    test('${locale.languageCode} has a complete story and two-panel comic', () {
      Get.locale = locale;
      final language = locale.languageCode;
      expect(allStories().where((story) => story.id == _id), hasLength(1));
      final story = storyForId(_id);
      final comic = comicPagesForStory(_id);
      expect(story.id, _id);
      expect(story.language, language);
      expect(story.title, _titles[language]);
      expect(story.displayTitle, _shortTitles[language]);
      expect(story.pages.first.title, story.title);
      expect(story.pages, hasLength(9));
      expect(story.pages.first.layoutType, StoryPageLayout.cover);
      expect(story.pages.last.text, endsWith(_morals[language]!));
      expect(comic, hasLength(8));
      expect(comic, hasLength(story.comicPageCount));
      expect(comic.first.layout, ComicPageLayout.titleCard);
      expect(comic.first.title, story.title);
      expect(comic.first.imagePath, isNot(story.coverImagePath));
      expect(comic.last.imagePath, endsWith('/comic/page_07.jpg'));
      expect(comic.last.top!.speechBubbles, isEmpty);
      expect(comic.last.top!.captionSafeZone!.top, greaterThan(.65));
      expect(comic.last.bottom!.speechBubbles, isEmpty);
      expect(
        comic.last.bottom!.captions.single,
        language == 'en'
            ? _morals['en']!.replaceFirst('be able to attain', 'attain')
            : _morals[language],
      );
      for (final page in comic.skip(1)) {
        expect(page.layout, ComicPageLayout.twoPanels);
        expect(page.integratedLettering, isTrue);
        expect(page.panels, hasLength(2));
        for (final panel in page.panels) {
          expect(panel.heightWeight, 1);
          final bubble = panel.speechBubbles.singleOrNull;
          expect(bubble?.line ?? panel.captions.single, isNotEmpty);
          expect(bubble?.safeZone ?? panel.captionSafeZone, isNotNull);
        }
      }
      expect(quizForStory(_id), isEmpty);
    });

    test('${locale.languageCode} short title survives JSON and falls back', () {
      Get.locale = locale;
      final catalog = allStories();
      final hombucha = storyForId('padmavathi_hombucha');
      final expectedHombucha = {
        'en': 'Hombucha Padmavathi',
        'kn': 'ಹೊಂಬುಜ ಪದ್ಮಾವತಿ',
        'hi': 'होम्बुज पद्मावती',
      }[locale.languageCode];
      expect(hombucha.displayTitle, expectedHombucha);
      expect(hombucha.pages.first.title, hombucha.title);
      expect(comicPagesForStory(hombucha.id).first.title, hombucha.title);
      final expectedShortTitles = {
        _id: _shortTitles[locale.languageCode],
        hombucha.id: expectedHombucha,
        'bhaktamara_stotra': {
          'en': 'Bhaktamara Stotra',
          'hi': 'भक्तामर स्तोत्र',
          'kn': 'ಭಕ್ತಾಮರ ಸ್ತೋತ್ರ',
        }[locale.languageCode],
        'maharakshasa_vidyadhara': {
          'en': 'Maharakshasa',
          'hi': 'महाराक्षस',
          'kn': 'ಮಹಾರಾಕ್ಷಸ',
        }[locale.languageCode],
        'danthikumara': {
          'en': 'Danthikumara',
          'hi': 'दंतिकुमार',
          'kn': 'ದಂತಿಕುಮಾರ',
        }[locale.languageCode],
      };
      for (final story in catalog) {
        final copy = Story.fromJson(story.toJson());
        final shortTitle = expectedShortTitles[story.id];
        expect(copy.title, story.title);
        expect(copy.shortTitle, shortTitle);
        expect(copy.displayTitle, shortTitle ?? copy.title);
      }
      final previousJson = storyForId(_id).toJson()..remove('shortTitle');
      final previousStory = Story.fromJson(previousJson);
      expect(previousStory.displayTitle, previousStory.title);
    });
  }

  test(
    'story and comic artwork is bundled at the declared proportions',
    () async {
      final story = storyForId(_id);
      final images = {
        story.cardBannerPath: 3 / 2,
        for (final page in story.pages.where(
          (page) => page.imagePath.isNotEmpty,
        ))
          page.imagePath: page.imageAspectRatio!,
        for (final page in comicPagesForStory(_id))
          page.imagePath: page.aspectRatio,
      };
      for (final MapEntry(key: path, value: ratio) in images.entries) {
        final data = await rootBundle.load(path);
        final decoder = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
        );
        final image = (await decoder.getNextFrame()).image;
        expect(image.width / image.height, closeTo(ratio, .0001), reason: path);
        image.dispose();
        decoder.dispose();
      }
    },
  );

  testWidgets('search aliases open both production readers', (tester) async {
    await initialize();
    final locale = LanguageService.english;
    Get.locale = locale;
    await tester.pumpWidget(
      GetMaterialApp(
        locale: locale,
        translations: AppTranslations(),
        theme: AppTheme.forLocale(locale, AppPalette.light),
        home: const Scaffold(body: SearchTab()),
      ),
    );
    for (final alias in [
      'Namokara',
      'Namokar',
      'Navkar',
      'Namokara Mantra Mahime',
      _shortTitles['en']!,
      _titles['en']!,
    ]) {
      Get.find<SearchTabController>().query.value = alias;
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(_shortTitles['en']!), findsOneWidget, reason: alias);
    }
    await tester.tap(find.text(_shortTitles['en']!));
    await tester.pumpAndSettle();
    final readAction = find.byKey(const ValueKey('story_detail_read_story'));
    await tester.ensureVisible(readAction);
    await tester.pumpAndSettle();
    await tester.tap(readAction);
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    Get.back();
    await tester.pumpAndSettle();
    final comicAction = find.byKey(const ValueKey('story_detail_read_comic'));
    await tester.ensureVisible(comicAction);
    await tester.pumpAndSettle();
    await tester.tap(comicAction);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
