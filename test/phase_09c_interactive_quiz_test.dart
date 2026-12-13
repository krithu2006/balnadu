import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/phase_09c_quiz_content.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_artwork_dimensions.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';

import 'interactive_quiz_test.dart' show solve;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'catalogue routes only the approved Bank or the explicit review build',
    () {
      const unfinished = {'gajakumara_muni', 'chilataputra'};
      const classic = {'bahubali', 'shravanabelagola', 'parshvanath'};
      final ids = allStories().map((story) => story.id).toSet();
      expect(ids, hasLength(13));
      expect(
        phase09cQuizContent.keys.toSet(),
        ids.difference({...unfinished, 'sukumaraswami'}),
      );
      for (final id in {...ids, 'invalid_story', ''}) {
        for (final variant in QuizVariant.values) {
          final questions = quizForStory(id, variant: variant);
          final hasQuiz =
              id == 'sukumaraswami' ||
              classic.contains(id) ||
              (phase09cQuizReview && phase09cQuizContent.containsKey(id));
          expect(questions.isNotEmpty, hasQuiz, reason: '$id $variant');
          expect(questions.every((question) => question.storyId == id), isTrue);
          if (id == 'sukumaraswami') {
            expect(
              questions.whereType<InteractiveQuiz>().every((q) => !q.isPreview),
              isTrue,
            );
          }
          if (!phase09cQuizReview && classic.contains(id)) {
            expect(questions.whereType<InteractiveQuiz>(), isEmpty);
          }
        }
      }
    },
  );

  for (final entry in phase09cQuizContent.entries) {
    test(
      '${entry.key} variant sources, locales, answers and bundled artwork',
      () async {
        final story = phase09cReviewQuizForStory(
          entry.key,
          variant: QuizVariant.story,
          language: 'en',
        );
        final comic = phase09cReviewQuizForStory(
          entry.key,
          variant: QuizVariant.comic,
          language: 'en',
        );
        expect(story, hasLength(inInclusiveRange(8, 10)));
        expect(comic, hasLength(inInclusiveRange(8, 10)));
        expect(story.map((q) => q.id).toSet(), hasLength(story.length));
        expect(comic.map((q) => q.id), [
          for (var i = 0; i < story.length; i++)
            if (entry.value[i].comicSource != null) story[i].id,
        ]);
        for (final variant in QuizVariant.values) {
          final english = variant == QuizVariant.story ? story : comic;
          for (final lang in ['kn', 'hi']) {
            final translated = phase09cReviewQuizForStory(
              entry.key,
              variant: variant,
              language: lang,
            );
            expect(translated, hasLength(english.length));
            for (var i = 0; i < english.length; i++) {
              final source = english[i];
              final q = translated[i];
              expect(q.id, source.id);
              expect(q.type, source.type);
              expect(q.items.keys, source.items.keys);
              expect(q.rightItems.keys, source.rightItems.keys);
              expect(q.solution.toJson(), source.solution.toJson());
              expect(q.itemArtwork, source.itemArtwork);
              expect(q.question, isNot(source.question));
              expect(q.incorrectFeedback, isNot(source.incorrectFeedback));
              if (q.sceneLabel != null) {
                expect(q.sceneLabel, isNot(source.sceneLabel));
              }
            }
          }
          for (final q in english) {
            expect(q.isPreview, isTrue);
            expect(q.accepts(q.solution), isTrue);
            expect(q.items.keys, containsAll(q.correctIds));
            expect(q.items.keys, containsAll(q.correctPairs.keys));
            expect(q.rightItems.keys, containsAll(q.correctPairs.values));
            expect(q.items.values.toSet(), hasLength(q.items.length));
            expect(q.rightItems.values.toSet(), hasLength(q.rightItems.length));
            expect(q.items.keys, containsAll(q.itemArtwork.keys));
            if (q.type == QuizQuestionType.ordering) {
              expect(q.items, hasLength(inInclusiveRange(3, 4)));
              expect(q.itemArtwork.keys, unorderedEquals(q.items.keys));
            }
            if (q.fullScene) expect(q.sceneLabel, isNotNull);
            for (final asset in {...q.itemArtwork.values, ?q.imagePath}) {
              expect(asset, startsWith('assets/stories/${entry.key}/'));
              expect(storyArtworkAspectRatio(asset), isNotNull, reason: asset);
              expect(
                (await rootBundle.load(asset)).lengthInBytes,
                greaterThan(100),
              );
            }
            expect(q.correctFeedback, contains(q.incorrectFeedback));
          }
        }
      },
    );
  }

  test(
    'all draft formats grade stable IDs with idempotent offline sessions',
    () {
      final formats = <QuizQuestionType>{};
      var pictureQuestionCount = 0;
      for (final id in phase09cQuizContent.keys) {
        for (final variant in QuizVariant.values) {
          final questions = phase09cReviewQuizForStory(
            id,
            variant: variant,
            language: 'hi',
          );
          final session = InteractiveQuizSession(questions, random: Random(4));
          addTearDown(session.dispose);
          for (final q in questions) {
            final start = [...session.itemOrder];
            expect(start, unorderedEquals(q.items.keys));
            expect(session.rightItemOrder, unorderedEquals(q.rightItems.keys));
            formats.add(q.type);
            if (q.type == QuizQuestionType.ordering) {
              expect(session.answer.ids, isNot(q.correctIds));
            } else if (q.type == QuizQuestionType.matching) {
              expect(
                session.rightItemOrder,
                isNot([for (final id in start) q.correctPairs[id]]),
              );
            } else if (q.itemArtwork.isNotEmpty) {
              pictureQuestionCount++;
              expect(q.itemArtwork, hasLength(anyOf(2, 4)));
            }
            solve(session);
            expect(session.itemOrder, start);
            expect(session.canSubmit, isTrue);
            session.submit();
            final score = session.score;
            session.choose('invalid');
            session.submit();
            expect(session.score, score);
            session.next();
          }
          expect(session.finished, isTrue);
          expect(session.answers, hasLength(questions.length));
          expect(session.score, questions.length * 10);
        }
      }
      expect(
        formats,
        containsAll([
          QuizQuestionType.singleChoice,
          QuizQuestionType.trueFalse,
          QuizQuestionType.matching,
          QuizQuestionType.ordering,
          QuizQuestionType.value,
          QuizQuestionType.comicScene,
        ]),
      );
      expect(pictureQuestionCount, greaterThan(0));
    },
  );

  test(
    'new answer positions vary across attempts without changing the solution',
    () {
      final questions = phase09cReviewQuizForStory(
        'bhaktamara_stotra',
        variant: QuizVariant.story,
        language: 'en',
      );
      final starts = <String>{};
      for (var seed = 0; seed < 12; seed++) {
        final session = InteractiveQuizSession(questions, random: Random(seed));
        addTearDown(session.dispose);
        starts.add(session.itemOrder.join('/'));
        final wrong = session.itemOrder.singleWhere(
          (id) => !session.question.correctIds.contains(id),
        );
        session.choose(wrong);
        session.submit();
        expect(session.score, 0);
      }
      expect(starts, hasLength(2));
    },
  );
}
