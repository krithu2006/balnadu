import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'ten active stories, five single answers per available reading mode',
    () {
      Get.addTranslations(AppTranslations().keys);
      addTearDown(Get.reset);
      final editions = <String, List<String>>{};
      for (final code in ['en', 'kn', 'hi']) {
        Get.locale = Locale(code);
        int placements = 0;
        for (final story in allStories()) {
          for (final mode in QuizVariant.values) {
            final questions = quizForStory(story.id, variant: mode);
            if (!phase09cQuizReview && questions.isEmpty) continue;
            expect(
              questions.map((q) => q.id).toSet(),
              hasLength(5),
              reason: story.id,
            );
            final signature = [
              for (final q in questions)
                q is InteractiveQuiz
                    ? '${q.id}:${q.correctIds.single}'
                    : '${q.id}:${q.correctOptionIndex}',
            ];
            expect(
              signature,
              editions.putIfAbsent('${story.id}:$mode', () => signature),
            );
            expect(
              questions.every((q) => q.question.trim().isNotEmpty),
              isTrue,
            );
            placements += questions.length;
            for (final q in questions.whereType<InteractiveQuiz>()) {
              expect(q.correctIds, hasLength(1));
              expect(q.isPreview, phase09cQuizReview);
              expect(
                q.type,
                isNot(
                  isIn([
                    QuizQuestionType.matching,
                    QuizQuestionType.ordering,
                    QuizQuestionType.multiSelect,
                  ]),
                ),
              );
            }
          }
        }
        expect(placements, phase09cQuizReview ? 100 : 30);
      }
    },
  );
}
