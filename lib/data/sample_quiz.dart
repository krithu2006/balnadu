import 'package:get/get.dart';

import '../models/quiz.dart';

/// Builds the Bahubali quiz with strings resolved for the *current* locale.
/// Rebuild after a language change, same as [bahubaliStory].
List<Quiz> bahubaliQuiz() {
  const storyId = 'bahubali_shravanabelagola';
  return [
    Quiz(
      id: 'bahubali_q1',
      storyId: storyId,
      question: 'quiz_q1'.tr,
      options: ['quiz_q1_a'.tr, 'quiz_q1_b'.tr, 'quiz_q1_c'.tr, 'quiz_q1_d'.tr],
      correctOptionIndex: 1,
    ),
    Quiz(
      id: 'bahubali_q2',
      storyId: storyId,
      question: 'quiz_q2'.tr,
      options: ['quiz_q2_a'.tr, 'quiz_q2_b'.tr, 'quiz_q2_c'.tr, 'quiz_q2_d'.tr],
      correctOptionIndex: 0,
    ),
    Quiz(
      id: 'bahubali_q3',
      storyId: storyId,
      question: 'quiz_q3'.tr,
      options: ['quiz_q3_a'.tr, 'quiz_q3_b'.tr, 'quiz_q3_c'.tr, 'quiz_q3_d'.tr],
      correctOptionIndex: 2,
    ),
    Quiz(
      id: 'bahubali_q4',
      storyId: storyId,
      question: 'quiz_q4'.tr,
      options: ['quiz_q4_a'.tr, 'quiz_q4_b'.tr, 'quiz_q4_c'.tr, 'quiz_q4_d'.tr],
      correctOptionIndex: 1,
    ),
    Quiz(
      id: 'bahubali_q5',
      storyId: storyId,
      question: 'quiz_q5'.tr,
      options: ['quiz_q5_a'.tr, 'quiz_q5_b'.tr, 'quiz_q5_c'.tr, 'quiz_q5_d'.tr],
      correctOptionIndex: 2,
    ),
  ];
}
