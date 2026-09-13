import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/bahubali_comic_text.dart';
import 'package:jain_stories_app/data/bahubali_comic_translations.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

void main() {
  tearDown(Get.reset);

  test('all three comic locales contain exactly the same 155 text keys', () {
    expect(bahubaliComicEnglishText, hasLength(155));
    expect(
      bahubaliComicHindiText.keys.toSet(),
      bahubaliComicEnglishText.keys.toSet(),
    );
    expect(
      bahubaliComicKannadaText.keys.toSet(),
      bahubaliComicEnglishText.keys.toSet(),
    );
  });

  test('changing comic locale preserves every page and overlay placement', () {
    Get.testMode = true;
    Get.locale = const Locale('en', 'US');
    final english = bahubaliComicPages();

    Get.locale = const Locale('hi', 'IN');
    final hindi = bahubaliComicPages();

    Get.locale = const Locale('kn', 'IN');
    final kannada = bahubaliComicPages();

    expect(english, hasLength(24));
    expect(_geometry(hindi), _geometry(english));
    expect(_geometry(kannada), _geometry(english));
    expect(english[14].layout, ComicPageLayout.titleCard);
    expect(hindi[14].panels, isEmpty);
    expect(kannada[14].panels, isEmpty);

    expect(
      hindi.first.top!.captions.single,
      bahubaliComicHindiText['comic_p0_t_c1'],
    );
    expect(
      kannada[10].top!.speechBubbles.single.line,
      bahubaliComicKannadaText['comic_p10_t_b1_line'],
    );
  });

  test(
    'Comic Explorer is earned when all three comic languages are complete',
    () async {
      SharedPreferences.setMockInitialValues({
        'progress_comic_languages_completed': ['en', 'hi', 'kn'],
        'progress_comic_positions': jsonEncode(<String, int>{}),
      });
      // Initialising the profile registry first also migrates the legacy,
      // unscoped keys seeded above into the active profile's namespace.
      await Get.putAsync(() => ProfileService().init());
      final progress = await ProgressService().init();

      expect(progress.comicLanguagesCompleted, {'en', 'hi', 'kn'});
      expect(progress.earnedBadgeIds, contains('comic_explorer'));
    },
  );
}

List<Object?> _geometry(List<ComicPage> pages) => [
  for (final page in pages) ...[
    page.imagePath,
    page.chapter,
    page.layout,
    page.aspectRatio,
    for (final panel in page.panels) ...[
      panel.captionAnchor,
      panel.captionWidthFactor,
      panel.captionTextScale,
      panel.speechBubbles.length,
      for (final bubble in panel.speechBubbles) ...[
        bubble.position,
        bubble.tail,
        bubble.maxWidthFactor,
        bubble.textScale,
      ],
    ],
  ],
];
