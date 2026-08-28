import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/data/parshvanath_comic.dart';
import 'package:jain_stories_app/data/parshvanath_quiz.dart';
import 'package:jain_stories_app/data/parshvanath_translations.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/comic_page.dart';

void main() {
  test('Parshvanath story exposes all prose and delivered comic content', () {
    final story = parshvanathStory();
    expect(story.id, 'parshvanath');
    expect(story.pages, hasLength(16));
    expect(story.chapters, hasLength(7));
    expect(story.comicPageCount, 10);
    expect(allStories().map((s) => s.id), contains('parshvanath'));

    final comics = parshvanathComicPages();
    expect(comics, hasLength(10));
    expect(comics.every((p) => p.layout == ComicPageLayout.twoPanels), isTrue);
    expect(comics.every((p) => p.panels.length == 2), isTrue);
  });

  test('all Parshvanath prose and comic keys exist in three languages', () {
    for (var scene = 1; scene <= 16; scene++) {
      for (final map in [
        parshvanathEnglish,
        parshvanathHindi,
        parshvanathKannada,
      ]) {
        expect(map['parsh_s${scene}_title'], isNotEmpty);
        expect(map['parsh_s$scene'], isNotEmpty);
      }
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

  test('the prose and comic captions also describe the rescued pair', () {
    for (final map in [
      parshvanathEnglish,
      parshvanathHindi,
      parshvanathKannada,
    ]) {
      expect(
        map['parsh_s4'],
        anyOf(contains('two'), contains('दो'), contains('ಎರಡು')),
      );
      expect(
        map['parsh_s5'],
        anyOf(contains('Padm'), contains('पद्म'), contains('ಪದ್ಮ')),
      );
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
}
