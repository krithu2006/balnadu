import 'package:get/get.dart';

import '../models/quiz.dart';

/// Index of the correct option for each question, in order. Kept beside the
/// questions themselves so adding or reordering a question is a single edit.
const List<int> _bahubaliAnswers = [1, 0, 2, 0, 1, 2, 0, 2, 2, 1];

/// Builds the Bahubali quiz with strings resolved for the *current* locale.
/// Rebuild after a language change, same as [bahubaliStory].
///
/// 10 questions covering the whole story. The quiz screen derives the maximum
/// score from this length (10 points each), so it stays correct if the count
/// ever changes again.
List<Quiz> bahubaliQuiz() {
  return _quizFor(
    storyId: 'bahubali',
    questionNumbers: const [1, 2, 3, 4, 5, 6, 7, 8],
  );
}

/// The two questions about carving and the Mahamastakabhisheka belong to the
/// later Shravanabelagola story.
List<Quiz> shravanabelagolaQuiz() =>
    _quizFor(storyId: 'shravanabelagola', questionNumbers: const [9, 10]);

List<Quiz> quizForStory(String storyId) =>
    storyId == 'shravanabelagola' ? shravanabelagolaQuiz() : bahubaliQuiz();

List<Quiz> _quizFor({
  required String storyId,
  required List<int> questionNumbers,
}) {
  return [
    for (final questionNumber in questionNumbers)
      Quiz(
        id: '${storyId}_q$questionNumber',
        storyId: storyId,
        question: 'quiz_q$questionNumber'.tr,
        options: [
          'quiz_q${questionNumber}_a'.tr,
          'quiz_q${questionNumber}_b'.tr,
          'quiz_q${questionNumber}_c'.tr,
          'quiz_q${questionNumber}_d'.tr,
        ],
        correctOptionIndex: _bahubaliAnswers[questionNumber - 1],
      ),
  ];
}
