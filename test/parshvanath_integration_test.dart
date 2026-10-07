import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/parshvanath_comic.dart';
import 'package:jain_stories_app/data/parshvanath_quiz.dart';
import 'package:jain_stories_app/data/parshvanath_translations.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/story_page.dart';

void main() {
  test('Parshvanath story exposes the new prose and delivered comic content', () {
    final story = parshvanathStory();
    expect(story.id, 'parshvanath');
    expect(story.pages, hasLength(15));
    expect(story.chapters, isEmpty);
    expect(story.comicPageCount, 10);
    expect(allStories().map((s) => s.id), contains('parshvanath'));

    const illustrated = [2, 3, 4, 6, 7, 8, 9, 10, 12];
    for (var page = 1; page <= story.pages.length; page++) {
      final data = story.pages[page - 1];
      if (illustrated.contains(page)) {
        expect(data.layoutType, StoryPageLayout.illustrated);
        expect(
          data.imagePath,
          'assets/stories/parshvanath/story/page_${page.toString().padLeft(2, '0')}.jpg',
        );
      } else {
        expect(data.layoutType, StoryPageLayout.textOnly);
        expect(data.imagePath, isEmpty);
      }
    }

    final comics = parshvanathComicPages();
    expect(comics, hasLength(10));
    expect(comics.every((p) => p.layout == ComicPageLayout.twoPanels), isTrue);
    expect(comics.every((p) => p.panels.length == 2), isTrue);
  });

  test('all nine Parshvanath prose illustrations are bundled', () async {
    for (final page in const [2, 3, 4, 6, 7, 8, 9, 10, 12]) {
      final path =
          'assets/stories/parshvanath/story/page_${page.toString().padLeft(2, '0')}.jpg';
      final asset = File(path);
      expect(await asset.exists(), isTrue, reason: path);
      expect(await asset.length(), greaterThan(0), reason: path);
    }
  });

  test('retired prose keys are gone and comic keys remain localized', () {
    for (final map in [
      parshvanathEnglish,
      parshvanathHindi,
      parshvanathKannada,
    ]) {
      // The retired keys were the numbered prose scenes (parsh_s1_t and
      // friends) and the old chapter headings. Match those shapes rather
      // than the bare 'parsh_s' prefix, which also swallows the perfectly
      // current 'parsh_short_title'.
      expect(
        map.keys.where((key) => RegExp(r'^parsh_s\d').hasMatch(key)),
        isEmpty,
      );
      expect(
        map.keys.where((key) => RegExp(r'^parsh_ch\d').hasMatch(key)),
        isEmpty,
      );
    }
    for (var page = 1; page <= 10; page++) {
      for (final map in [
        parshvanathEnglish,
        parshvanathHindi,
        parshvanathKannada,
      ]) {
        expect(map['parsh_c${page}_t'], isNotEmpty);
        expect(map['parsh_c${page}_b'], isNotEmpty);
      }
    }
  });

  test('the final quiz is ten four-option questions', () {
    final quiz = parshvanathFinalQuiz();
    expect(quiz, hasLength(10));
    expect(quiz.every((q) => q.options.length == 4), isTrue);
    expect(quiz.every((q) => q.correctOptionIndex >= 0), isTrue);
    expect(quiz.every((q) => q.correctOptionIndex < 4), isTrue);
  });

  test('the two-snake rescue is accurate in every quiz language', () {
    for (final language in ['en', 'hi', 'kn']) {
      final quiz = parshvanathFinalQuizForLanguage(language);
      expect(quiz[2].correctOptionIndex, 1);
      expect(quiz[3].correctOptionIndex, 1);

      final rescuedPair = quiz[2].options[quiz[2].correctOptionIndex];
      final rebornPair = quiz[3].options[quiz[3].correctOptionIndex];
      switch (language) {
        case 'hi':
          expect(rescuedPair, 'दो सर्प');
          expect(rebornPair, 'धरणेन्द्र और पद्मावती');
        case 'kn':
          expect(rescuedPair, 'ಎರಡು ಸರ್ಪಗಳು');
          expect(rebornPair, 'ಧರಣೇಂದ್ರ ಮತ್ತು ಪದ್ಮಾವತಿ');
        default:
          expect(rescuedPair, 'Two snakes');
          expect(rebornPair, 'Dharanendra and Padmavati');
      }
    }
  });

  test('the new prose and comic captions describe the rescued pair', () {
    final prose = parshvanathStory().pages;
    expect(prose[0].text, contains('two snakes'));
    expect(prose[1].text, contains('two living snakes'));
    expect(prose[2].text, contains('two snakes'));
    expect(prose[3].text, contains('two snakes'));
    expect(prose[7].text, contains('their previous birth as the two snakes'));

    for (final map in [
      parshvanathEnglish,
      parshvanathHindi,
      parshvanathKannada,
    ]) {
      expect(
        map['parsh_c2_b'],
        anyOf(contains('two'), contains('दो'), contains('ಎರಡು')),
      );
      expect(
        map['parsh_c3_b'],
        anyOf(contains('Padm'), contains('पद्म'), contains('ಪದ್ಮ')),
      );
    }
  });

  test('all fifteen prose pages are complete in every supported language', () {
    final expectedLayouts = parshvanathStory().pages
        .map((page) => page.layoutType)
        .toList(growable: false);
    final expectedImages = parshvanathStory().pages
        .map((page) => page.imagePath)
        .toList(growable: false);

    for (final language in ['en', 'hi', 'kn']) {
      Get.updateLocale(Locale(language));
      final story = parshvanathStory();
      expect(story.pages, hasLength(15));
      expect(story.pages.map((page) => page.layoutType), expectedLayouts);
      expect(story.pages.map((page) => page.imagePath), expectedImages);
      expect(story.title, isNot(startsWith('parsh_')));
      expect(story.subtitle, isNot(startsWith('parsh_')));

      for (var page = 1; page <= 15; page++) {
        final data = story.pages[page - 1];
        expect(data.title, isNotEmpty, reason: '$language page $page title');
        expect(data.text, isNotEmpty, reason: '$language page $page text');
        expect(data.title, isNot(startsWith('parsh_')));
        expect(
          data.text.split('\n\n'),
          hasLength(2),
          reason: '$language page $page paragraph structure',
        );
      }
    }

    Get.updateLocale(const Locale('en'));
  });
}
