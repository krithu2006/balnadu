import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;
import 'reader_artwork_test_utils.dart';

const _id = 'padmavathi_hombucha';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final locale in LanguageService.supported) {
    test('${locale.languageCode} has matching story and comic scenes', () {
      Get.locale = locale;
      final story = storyForId(_id);
      final comic = comicPagesForStory(_id);
      expect(story.language, locale.languageCode);
      expect(story.pages, hasLength(17));
      expect(comic, hasLength(story.comicPageCount));
      expect(comic, hasLength(story.pages.length));
      expect(story.pages.first.layoutType, StoryPageLayout.cover);
      expect(story.pages[14].imagePath, endsWith('/asking_forgiveness.jpg'));
      expect(comic.first.layout, ComicPageLayout.titleCard);
      expect(comic.first.title, story.title);
      expect(comic.first.subtitle, story.subtitle);
      expect(comic.first.imagePath, isNot(story.coverImagePath));
      for (final (index, page) in comic.skip(1).indexed) {
        expect(page.title, story.pages[index + 1].title);
        expect(story.pages[index + 1].text, isNotEmpty);
        expect(page.panels, hasLength(2));
        expect(page.integratedLettering, isTrue);
        for (final panel in page.panels) {
          final letter = _lettering(panel);
          expect(letter.$1, isNotEmpty);
          expect(letter.$2.left + letter.$2.width, lessThanOrEqualTo(1));
          expect(letter.$2.top + letter.$2.height, lessThanOrEqualTo(1));
          expect(panel.heightWeight, 1);
        }
      }
      expect(story.pages.last.text.split('\n\n'), hasLength(2));
      expect(quizForStory(_id), isEmpty);
    });
  }

  test(
    'bundled covers and comic artwork have their declared proportions',
    () async {
      final comic = comicPagesForStory(_id);
      final story = storyForId(_id);
      final ratios = {
        for (final page in story.pages.where(
          (page) => page.imagePath.isNotEmpty,
        ))
          page.imagePath: page.imageAspectRatio!,
        for (final page in comic) page.imagePath: page.aspectRatio,
      };
      for (final MapEntry(key: path, value: ratio) in ratios.entries) {
        final bytes = await rootBundle.load(path);
        final decoder = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(),
        );
        final image = (await decoder.getNextFrame()).image;
        expect(image.width / image.height, closeTo(ratio, .0001), reason: path);
        image.dispose();
        decoder.dispose();
      }
    },
  );

  testWidgets('all localized comic pages render at 320 dp', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in LanguageService.supported) {
      Get.locale = locale;
      final pages = comicPagesForStory(_id);
      for (final page in pages) {
        await decodeComicFixture(tester, page.imagePath, 320);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            theme: AppTheme.forLocale(locale, AppPalette.light),
            home: Scaffold(body: ComicPageView(page: page, decodeWidth: 320)),
          ),
        );
        await tester.pumpAndSettle();
        if (page.layout == ComicPageLayout.titleCard) {
          expect(find.text(page.title), findsOneWidget);
          expect(find.text(page.subtitle), findsOneWidget);
        } else {
          final artwork = tester.getRect(find.byKey(ValueKey(page.imagePath)));
          for (final (index, panel) in page.panels.indexed) {
            final (text, zone) = _lettering(panel);
            final caption = find.text(text);
            expect(caption, findsOneWidget);
            final height = artwork.height / 2;
            final bounds = Rect.fromLTWH(
              artwork.left + zone.left * artwork.width,
              artwork.top + (index + zone.top) * height,
              zone.width * artwork.width,
              zone.height * height,
            ).inflate(.1);
            final rect = tester.getRect(caption);
            expect(bounds.contains(rect.topLeft), isTrue, reason: text);
            expect(bounds.contains(rect.bottomRight), isTrue, reason: text);
          }
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('search aliases find the story and open both readers', (
    tester,
  ) async {
    await initialize();
    final locale = LanguageService.english;
    Get.locale = locale;
    final story = storyForId(_id);
    await tester.pumpWidget(
      GetMaterialApp(
        locale: locale,
        translations: AppTranslations(),
        theme: AppTheme.forLocale(locale, AppPalette.light),
        home: const Scaffold(body: SearchTab()),
      ),
    );
    for (final alias in [
      'Hombuja',
      'Humcha',
      'Hombucha',
      'Jinadatta',
      story.title,
      'Hombucha Padmavathi',
    ]) {
      Get.find<SearchTabController>().query.value = alias;
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Hombucha Padmavathi'), findsOneWidget, reason: alias);
    }
    await tester.tap(find.text('Hombucha Padmavathi'));
    await tester.pumpAndSettle();
    final readAction = find.byKey(const ValueKey('story_detail_read_story'));
    await tester.ensureVisible(readAction);
    await tester.pumpAndSettle();
    await tester.tap(readAction);
    await tester.pumpAndSettle();
    expect(find.text(story.subtitle), findsOneWidget);
    expect(find.byType(RawScrollbar), findsWidgets);
    expect(find.text(story.title), findsOneWidget);
    expect(find.text('Hombucha Padmavathi'), findsOneWidget);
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

(String, ComicOverlayZone) _lettering(ComicPanel panel) {
  final bubble = panel.speechBubbles.singleOrNull;
  return bubble == null
      ? (panel.captions.single, panel.captionSafeZone!)
      : (bubble.line, bubble.safeZone!);
}
