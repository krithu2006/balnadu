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
  const storyId = 'bahubali_shravanabelagola';
  return [
    for (var i = 1; i <= _bahubaliAnswers.length; i++)
      Quiz(
        id: 'bahubali_q$i',
        storyId: storyId,
        question: 'quiz_q$i'.tr,
        options: [
          'quiz_q${i}_a'.tr,
          'quiz_q${i}_b'.tr,
          'quiz_q${i}_c'.tr,
          'quiz_q${i}_d'.tr,
        ],
        correctOptionIndex: _bahubaliAnswers[i - 1],
      ),
  ];
}
