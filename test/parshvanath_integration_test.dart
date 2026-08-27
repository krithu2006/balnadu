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
}
