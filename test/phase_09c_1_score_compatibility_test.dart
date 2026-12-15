import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/models/quiz_variant_progress.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import 'interactive_quiz_test.dart' show setup;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test(
    'classic and unequal interactive totals survive retries, reload and backup',
    () async {
      await setup();
      final progress = Get.find<ProgressService>();
      const storyId = 'bahubali';
      final storyQuiz = quizVariantId(storyId, QuizVariant.story);
      final comicQuiz = quizVariantId(storyId, QuizVariant.comic);
      void save(int points, int total, [String? quizId]) {
        progress.recordQuizResult(
          storyId: storyId,
          storyTitle: 'Bahubali',
          score: points,
          total: total,
          quizId: quizId,
        );
      }

      save(90, 100);
      save(80, 80, storyQuiz);
      save(70, 90, comicQuiz);
      save(40, 80, storyQuiz);

      final current = progress.all.single;
      expect((current.score, current.total), (90, 100));
      final classic = current.quizVariants[classicQuizHistoryKey]!;
      final story = current.quizVariants[storyQuiz]!;
      final comic = current.quizVariants[comicQuiz]!;
      expect(
        (classic.latestScore, classic.bestScore, classic.total),
        (90, 90, 100),
      );
      expect((story.latestScore, story.bestScore, story.total), (40, 80, 80));
      expect((comic.latestScore, comic.bestScore, comic.total), (70, 70, 90));
      expect(current.meetsQuizPercent(100), isTrue);
      expect(progress.totalPoints, 90);
      expect(progress.perfectScoreCount.value, 1);
      save(90, 90, comicQuiz);
      expect(progress.perfectScoreCount.value, 1);
      expect(progress.all.single.total, 100);
      final fiveStory = fiveQuizId(storyId, QuizVariant.story, classic: true);
      final fiveComic = fiveQuizId(storyId, QuizVariant.comic);
      save(50, 50, fiveStory);
      save(30, 50, fiveStory);
      save(40, 50, fiveComic);
      final history = progress.all.single.quizVariants;
      expect(history[storyQuiz]!.total, 80);
      expect(history[comicQuiz]!.total, 90);
      expect(history[classicQuizHistoryKey]!.total, 100);
      expect(history[fiveStory]!.latestScore, 30);
      expect(history[fiveStory]!.bestScore, 50);
      expect(history[fiveComic]!.total, 50);
      expect(progress.totalPoints, 90);
      expect(progress.perfectScoreCount.value, 1);
      final expected = progress.all.single.toJson();

      final copy = BackupService.decodeAndValidate(
        jsonEncode(BackupService().createBackup()),
      );
      final reloaded = await ProgressService().init();
      expect(reloaded.all.single.toJson(), expected);
      reloaded.onClose();
      await progress.resetProgress();
      await BackupService().restore(copy);
      expect(progress.all.single.toJson(), expected);
      expect(progress.perfectScoreCount.value, 1);
      expect(() => save(60, 100, storyQuiz), throwsStateError);
      expect(progress.all.single.toJson(), expected);
    },
  );

  test(
    'full imported history permits retries without adding an eleventh key',
    () async {
      await setup();
      final progress = Get.find<ProgressService>();
      for (var i = 0; i < 10; i++) {
        progress.recordQuizResult(
          storyId: 'bahubali',
          storyTitle: 'Bahubali',
          score: 40,
          total: 80,
          quizId: 'earlier_$i',
        );
      }
      expect(progress.canSaveQuiz('bahubali', 'earlier_0'), isTrue);
      expect(
        progress.canSaveQuiz(
          'bahubali',
          fiveQuizId('bahubali', QuizVariant.comic),
        ),
        isFalse,
      );
      expect(progress.all.single.quizVariants, hasLength(10));
      expect(
        BackupService.decodeAndValidate(
          jsonEncode(BackupService().createBackup()),
        ),
        isNotNull,
      );
    },
  );

  test('legacy denominators read as 100 and tied contributions are stable', () {
    final original = QuizVariantProgress.fromJson({
      'latestScore': 70,
      'bestScore': 80,
      'completed': true,
      'answers': <String, dynamic>{},
    });
    expect(original.total, 100);
    expect(original.toJson(), isNot(contains('total')));
    final newBank = QuizVariantProgress(
      latestScore: 80,
      bestScore: 80,
      total: 80,
      answers: const {},
    );
    expect(bestQuizContribution([newBank, original]), same(original));
    expect(bestQuizContribution([original, newBank]), same(original));
    expect(
      () => QuizVariantProgress.fromJson({...newBank.toJson(), 'total': 70}),
      throwsFormatException,
    );
  });

  test(
    'content approval map is empty and variants remain reviewable by ID',
    () {
      expect(approvedPhase09cVariants, isEmpty);
      for (final id in [
        'bhaktamara_stotra',
        'danthikumara',
        'maharakshasa_vidyadhara',
      ]) {
        for (final variant in QuizVariant.values) {
          final items = phase09cReviewQuizForStory(
            id,
            variant: variant,
            language: 'en',
          );
          expect(
            items
                .singleWhere((q) => q.type == QuizQuestionType.matching)
                .itemArtwork,
            hasLength(3),
          );
          if (!phase09cQuizReview) {
            expect(interactiveQuizForStory(id, variant: variant), isEmpty);
          }
        }
      }
    },
  );
}
