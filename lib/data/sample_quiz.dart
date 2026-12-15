import 'package:get/get.dart';

import '../models/quiz.dart';
import 'parshvanath_quiz.dart';
import '../models/interactive_quiz.dart';
import 'interactive_quiz_repository.dart';

/// Builds the ten-question final quiz for Bahubali. The first eight entries
/// retain the existing questions; the last two are chapter questions from
/// the same story arc.
List<Quiz> bahubaliQuiz() => _quizForKeys(
  storyId: 'bahubali',
  keys: const [
    'quiz_q1',
    'quiz_q2',
    'quiz_q3',
    'quiz_q4',
    'quiz_q5',
    'quiz_q6',
    'quiz_q7',
    'quiz_q8',
    'cq_b5_q1',
    'cq_b5_q2',
  ],
  answers: const [1, 0, 2, 0, 1, 2, 0, 2, 0, 2],
);

/// Builds the ten-question final quiz for the Shravanabelagola arc.
List<Quiz> shravanabelagolaQuiz() => _quizForKeys(
  storyId: 'shravanabelagola',
  keys: const [
    'quiz_q9',
    'cq_s2c1_q1',
    'cq_s2c1_q2',
    'quiz_q10',
    'cq_s2c2_q2',
    'cq_s2c2_q3',
    'final_s2_q7',
    'final_s2_q8',
    'final_s2_q9',
    'final_s2_q10',
  ],
  answers: const [2, 3, 1, 1, 0, 0, 2, 1, 1, 3],
);

List<Quiz> quizForStory(
  String storyId, {
  QuizVariant variant = QuizVariant.story,
}) {
  final interactive = interactiveQuizForStory(storyId, variant: variant);
  if (interactive.isNotEmpty ||
      phase09cQuizReview ||
      (approvedPhase09cVariants[storyId]?.contains(variant) ?? false)) {
    return interactive;
  }
  final bank = switch (storyId) {
    'bahubali' => bahubaliQuiz(),
    'shravanabelagola' => shravanabelagolaQuiz(),
    'parshvanath' => parshvanathFinalQuiz(),
    _ => const <Quiz>[],
  };
  // Zero-based positions in the existing translated banks. Both modes
  // cover these beats (Bahubali pp. 5–13, hill pp. 18–23, Parshva pp. 2–9).
  final positions = switch (storyId) {
    'bahubali' => [2, 3, 4, 5, 7],
    'shravanabelagola' => [2, 8, 4, 5, 3],
    'parshvanath' => [1, 2, 3, 6, 7],
    _ => const <int>[],
  };
  return [for (final i in positions) bank[i]];
}

List<Quiz> _quizForKeys({
  required String storyId,
  required List<String> keys,
  required List<int> answers,
  String idPrefix = 'final_',
}) {
  return [
    for (var i = 0; i < keys.length; i++)
      Quiz(
        id: '${storyId}_${idPrefix}q${i + 1}',
        storyId: storyId,
        question: keys[i].tr,
        options: [
          '${keys[i]}_a'.tr,
          '${keys[i]}_b'.tr,
          '${keys[i]}_c'.tr,
          '${keys[i]}_d'.tr,
        ],
        correctOptionIndex: answers[i],
      ),
  ];
}
