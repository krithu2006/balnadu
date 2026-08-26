import 'package:get/get.dart';

import '../models/quiz.dart';
import 'parshvanath_quiz.dart';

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

List<Quiz> quizForStory(String storyId) => switch (storyId) {
  'shravanabelagola' => shravanabelagolaQuiz(),
  'parshvanath' => parshvanathFinalQuiz(),
  _ => bahubaliQuiz(),
};

/// Three questions scoped to one chapter. Existing final-quiz keys are
/// reused where the wording already tests that chapter.
List<Quiz> chapterQuizForStory(String storyId, int chapterNumber) {
  if (storyId == 'parshvanath') {
    return parshvanathChapterQuiz(chapterNumber);
  }
  final keys = switch ('$storyId:$chapterNumber') {
    'bahubali:1' => const ['quiz_q1', 'quiz_q2', 'cq_b1_q3'],
    'bahubali:2' => const ['quiz_q3', 'cq_b2_q2', 'cq_b2_q3'],
    'bahubali:3' => const ['quiz_q4', 'quiz_q5', 'quiz_q6'],
    'bahubali:4' => const ['cq_b4_q3', 'quiz_q7', 'quiz_q8'],
    'bahubali:5' => const ['cq_b5_q1', 'cq_b5_q2', 'quiz_q8'],
    'shravanabelagola:1' => const ['cq_s2c1_q1', 'cq_s2c1_q2', 'quiz_q9'],
    'shravanabelagola:2' => const ['cq_s2c2_q2', 'cq_s2c2_q3', 'quiz_q10'],
    _ => const <String>[],
  };
  final answers = switch ('$storyId:$chapterNumber') {
    'bahubali:1' => const [1, 0, 0],
    'bahubali:2' => const [2, 1, 2],
    'bahubali:3' => const [0, 1, 2],
    'bahubali:4' => const [1, 0, 2],
    'bahubali:5' => const [0, 2, 2],
    'shravanabelagola:1' => const [3, 1, 2],
    'shravanabelagola:2' => const [0, 0, 1],
    _ => const <int>[],
  };
  return _quizForKeys(
    storyId: storyId,
    keys: keys,
    answers: answers,
    idPrefix: 'chapter_${chapterNumber}_',
  );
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
