import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/bahubali_story.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/shravanabelagola_story.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/services/language_service.dart';

void main() {
  const bahubaliIllustrated = [4, 14, 15, 18, 20, 22];
  const shravanabelagolaIllustrated = [4, 5, 7, 9, 12, 13];

  test('Bahubali has all 24 supplied pages in every supported language', () {
    for (final language in ['en', 'hi', 'kn']) {
      Get.updateLocale(Locale(language));
      final story = bahubaliStory();
      final strings = bahubaliTextFor(language);

      expect(story.pages, hasLength(24));
      for (var number = 1; number <= 24; number++) {
        final page = story.pages[number - 1];
        expect(page.title, strings['bahubali_p${number}_title']);
        expect(page.text, strings['bahubali_p${number}_text']);
        expect(page.text, isNotEmpty, reason: '$language page $number');
        _expectImageRule(
          page,
          number,
          bahubaliIllustrated,
          bahubaliProseArtFolder,
        );
      }
    }
  });

  test(
    'Shravanabelagola has all 16 supplied pages in every supported language',
    () {
      for (final language in ['en', 'hi', 'kn']) {
        Get.updateLocale(Locale(language));
        final story = shravanabelagolaStory();
        final strings = shravanabelagolaTextFor(language);

        expect(story.pages, hasLength(16));
        for (var number = 1; number <= 16; number++) {
          final page = story.pages[number - 1];
          expect(page.title, strings['shravanabelagola_p${number}_title']);
          expect(page.text, strings['shravanabelagola_p${number}_text']);
          expect(page.text, isNotEmpty, reason: '$language page $number');
          _expectImageRule(
            page,
            number,
            shravanabelagolaIllustrated,
            shravanabelagolaProseArtFolder,
          );
        }
      }
    },
  );

  test('all illustrated-page placeholders are bundled and non-empty', () async {
    for (final number in bahubaliIllustrated) {
      final image = File(
        '$bahubaliProseArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
      );
      expect(await image.exists(), isTrue, reason: image.path);
      expect(await image.length(), greaterThan(0), reason: image.path);
    }
    for (final number in shravanabelagolaIllustrated) {
      final image = File(
        '$shravanabelagolaProseArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
      );
      expect(await image.exists(), isTrue, reason: image.path);
      expect(await image.length(), greaterThan(0), reason: image.path);
    }
  });

  test('both stories are independently represented in the library', () {
    final stories = allStories();
    expect(
      stories.map((story) => story.id),
      containsAll(['bahubali', 'shravanabelagola']),
    );
    expect(storyForId('bahubali').pages, hasLength(24));
    expect(storyForId('shravanabelagola').pages, hasLength(16));
  });

  test('Story Library resolves both titles in English, Hindi, and Kannada', () {
    Get.addTranslations(AppTranslations().keys);
    const expectedTitles = {
      'en': ['Bahubali Swami', 'Shravanabelagola'],
      'hi': ['बाहुबली स्वामी', 'श्रवणबेलगोला'],
      'kn': ['ಬಾಹುಬಲಿ ಸ್ವಾಮಿ', 'ಶ್ರವಣಬೆಳಗೊಳ'],
    };

    expectedTitles.forEach((language, titles) {
      Get.updateLocale(Locale(language));
      expect(bahubaliStory().title, titles[0]);
      expect(shravanabelagolaStory().title, titles[1]);
    });
  });

  tearDown(() => Get.updateLocale(const Locale('en')));
}

void _expectImageRule(
  StoryPage page,
  int number,
  List<int> illustratedPages,
  String artFolder,
) {
  if (illustratedPages.contains(number)) {
    expect(page.layoutType, StoryPageLayout.illustrated);
    expect(
      page.imagePath,
      '$artFolder/page_${number.toString().padLeft(2, '0')}.jpg',
    );
  } else {
    expect(page.layoutType, StoryPageLayout.textOnly);
    expect(page.imagePath, isEmpty);
  }
}
