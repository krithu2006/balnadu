import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    final language = await Get.putAsync(() => LanguageService().init());
    Get.addTranslations(AppTranslations().keys);
    language.setLanguage(LanguageService.english);
  });

  test('comic data matches all 23 numbered image assets', () {
    final pages = bahubaliComicPages();

    expect(bahubaliComicPageCount, 23);
    expect(pages, hasLength(23));
    for (var index = 0; index < pages.length; index++) {
      expect(
        pages[index].imagePath,
        'assets/images/comics/bahubali/comic_page_${index + 1}.jpeg',
      );
    }
  });

  test('page 14 is a clean title card and page 13 keeps its real gutters', () {
    final pages = bahubaliComicPages();
    final page13 = pages[12];
    final titleCard = pages[13];

    expect(page13.layout, ComicPageLayout.threePanels);
    expect(page13.aspectRatio, 3 / 4);
    expect(
      page13.panelZones.map((zone) => zone.$2),
      orderedEquals([40, 32, 28]),
    );

    expect(titleCard.layout, ComicPageLayout.titleCard);
    expect(titleCard.aspectRatio, 3 / 4);
    expect(titleCard.panelZones, isEmpty);
    expect(titleCard.top, isNull);
    expect(titleCard.middle, isNull);
    expect(titleCard.bottom, isNull);
  });

  test('chapter breaks follow the six natural story beats', () {
    final chapters = bahubaliComicPages()
        .map((page) => page.chapter)
        .toList(growable: false);

    expect(
      chapters,
      orderedEquals([
        1,
        1,
        1,
        2,
        2,
        2,
        3,
        3,
        3,
        4,
        4,
        5,
        5,
        6,
        6,
        6,
        6,
        6,
        6,
        6,
        6,
        6,
        6,
      ]),
    );
  });

  test('dialogue-free panels contain captions but no speech bubbles', () {
    final pages = bahubaliComicPages();
    final expectedBubbleCounts = <List<int>>[
      [1, 0, 1],
      [0, 1, 1],
      [0, 0, 1],
      [1, 1, 1],
      [1, 1, 1],
      [0, 1, 1],
      [0, 0, 0],
      [0, 1, 0],
      [0, 0, 1],
      [1, 1, 1],
      [0, 1, 1],
      [0, 0, 0],
      [1, 1, 1],
      const [],
      [1, 0, 1],
      [1, 0, 1],
      [1, 1, 1],
      [1, 0, 1],
      [1, 1, 1],
      [1, 1, 0],
      [0, 1, 1],
      [1, 1, 1],
      [1, 0, 0],
    ];

    for (var pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final zones = pages[pageIndex].panelZones;
      expect(
        zones.map((zone) => zone.$1.speechBubbles.length),
        orderedEquals(expectedBubbleCounts[pageIndex]),
        reason: 'unexpected dialogue on page ${pageIndex + 1}',
      );
      for (final zone in zones) {
        expect(zone.$1.captions, hasLength(1));
      }
    }
  });

  test('the supplied first and final lettering resolves from translations', () {
    final pages = bahubaliComicPages();

    expect(
      pages.first.top!.captions.single,
      'Neelanjana danced beautifully before King Rishabhadeva.',
    );
    expect(
      pages.first.top!.speechBubbles.single.line,
      'What a graceful dancer!',
    );
    expect(
      pages.last.bottom!.captions.single,
      'Gommateshwara stood peacefully as a lasting symbol of humility and spiritual victory.',
    );
    expect(pages[13].panelZones, isEmpty);
  });

  test(
    'resume positions can reach page 23 and invalid legacy data is clamped',
    () async {
      final progress = await Get.putAsync(() => ProgressService().init());

      progress.saveComicPosition(ComicController.storyId, 22);
      final resumed = Get.put(ComicController());
      expect(resumed.initialPage, 22);
      expect(resumed.currentPage.value, 22);

      progress.comicPositions[ComicController.storyId] = 999;
      final clamped = Get.put(ComicController());
      expect(clamped.initialPage, 22);
      expect(clamped.currentPage.value, 22);

      Get.delete<ComicController>();
    },
  );
}
