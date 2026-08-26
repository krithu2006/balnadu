import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

/// Dismisses a just-shown badge-unlock dialog, if any. Mirrors the pattern in
/// story_reader_flip_test.dart, but pumps a bare [GetMaterialApp] instead of
/// the full app — that's enough to give `Get.dialog` a real navigator
/// without going through `LanguageService.init()`, which throws a
/// pre-existing, unrelated `'inTest'` assertion under the test binding (see
/// take_a_break_fix_test.dart for the same workaround at the controller
/// level).
Future<void> _dismissAnyBadgeDialog(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
    final closeButton = find.text('close');
    if (closeButton.evaluate().isEmpty) return;
    await tester.tap(closeButton.first);
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    Get.locale = const Locale('en', 'US');
  });

  tearDown(Get.reset);

  testWidgets(
    'every Bahubali chapter now has exactly one quiz question, and a '
    'perfect run through all 5 chapters unlocks Chapter Champion',
    (tester) async {
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
      final progress = await Get.putAsync(() => ProgressService().init());

      final story = storyForId('bahubali');
      expect(story.chapters, hasLength(5));

      for (var chapter = 1; chapter <= story.chapters.length; chapter++) {
        final questions = chapterQuizForStory('bahubali', chapter);
        expect(
          questions,
          hasLength(1),
          reason: 'chapter $chapter should have exactly one question',
        );
        progress.recordChapterQuizResult(
          storyId: 'bahubali',
          chapterNumber: chapter,
          score: 1,
          total: questions.length,
          totalChaptersInStory: story.chapters.length,
        );
        await _dismissAnyBadgeDialog(tester);
      }

      expect(progress.chapterQuizPerfectStories, contains('bahubali'));
      expect(progress.earnedBadgeIds, contains('chapter_champion'));

      // The final ten-question quiz is untouched by any of this.
      expect(bahubaliQuiz(), hasLength(10));
    },
  );

  testWidgets(
    'a single wrong chapter-quiz answer blocks Chapter Champion for that '
    "story, even though the story's other chapter was perfect",
    (tester) async {
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
      final progress = await Get.putAsync(() => ProgressService().init());

      final story = storyForId('shravanabelagola');
      expect(story.chapters, hasLength(2));
      for (var chapter = 1; chapter <= story.chapters.length; chapter++) {
        expect(chapterQuizForStory('shravanabelagola', chapter), hasLength(1));
      }

      // Chapter 1 answered correctly...
      progress.recordChapterQuizResult(
        storyId: 'shravanabelagola',
        chapterNumber: 1,
        score: 1,
        total: 1,
        totalChaptersInStory: 2,
      );
      await _dismissAnyBadgeDialog(tester);

      // ...chapter 2 answered incorrectly.
      progress.recordChapterQuizResult(
        storyId: 'shravanabelagola',
        chapterNumber: 2,
        score: 0,
        total: 1,
        totalChaptersInStory: 2,
      );
      await _dismissAnyBadgeDialog(tester);

      expect(
        progress.chapterQuizPerfectStories,
        isNot(contains('shravanabelagola')),
      );
      expect(progress.earnedBadgeIds, isNot(contains('chapter_champion')));

      // The final ten-question quiz is untouched by any of this.
      expect(shravanabelagolaQuiz(), hasLength(10));
    },
  );
}
