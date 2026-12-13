import 'package:get/get.dart';
import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';
import 'phase_09c_quiz_content.dart';
import 'sukumaraswami_quiz_data.dart';

/// The local owner-review build exposes drafts through the real reader flow.
/// The default build only includes existing approved quizzes in its routes.
const phase09cQuizReview = bool.fromEnvironment(
  'BALNADU_PHASE_09C_QUIZ_REVIEW',
);

List<InteractiveQuiz> phase09cReviewQuizForStory(
  String storyId, {
  required QuizVariant variant,
  required String language,
}) => [
  for (final question in phase09cQuizContent[storyId] ?? <ReviewQuizQuestion>[])
    if (variant == QuizVariant.story || question.comicSource != null)
      question.localize(storyId, language),
];

String quizVariantId(String storyId, QuizVariant variant) =>
    '${storyId}_${variant.name}_quiz';

List<InteractiveQuiz> interactiveQuizForStory(
  String storyId, {
  QuizVariant variant = QuizVariant.story,
}) {
  final language = Get.locale?.languageCode ?? 'en';
  if (storyId != 'sukumaraswami') {
    return phase09cQuizReview
        ? phase09cReviewQuizForStory(
            storyId,
            variant: variant,
            language: language,
          )
        : const [];
  }
  String text(dynamic value) => value == null
      ? ''
      : (value as Map)[language] as String? ?? value['en'] as String;
  Map<String, String> items(dynamic value) => value == null
      ? {}
      : (value as Map).map((k, v) => MapEntry(k as String, text(v)));
  return sukumaraswamiQuizData
      .where((r) => (r['id'] as String).startsWith('suku_${variant.name}_'))
      .map((r) {
        final type = QuizQuestionType.values.byName(r['type'] as String);
        final scene = r['comicSource'] as String?;
        return InteractiveQuiz(
          id: r['id'] as String,
          storyId: storyId,
          question: text(r['question'] ?? r['statement']),
          type: type,
          items: type == QuizQuestionType.trueFalse
              ? {'true': 'iq_true'.tr, 'false': 'iq_false'.tr}
              : items(r['options'] ?? r['displayItems'] ?? r['left']),
          rightItems: items(r['right']),
          correctIds: List<String>.from(
            r['correct'] as List? ?? r['correctOrder'] as List? ?? [],
          ),
          correctPairs: Map<String, String>.from(r['pairs'] as Map? ?? {}),
          hint: text(r['hint']),
          correctFeedback: text(r['correctFeedback']),
          incorrectFeedback: text(r['incorrectFeedback']),
          instruction: text(r['instruction']),
          imagePath: scene == null
              ? null
              : 'assets/stories/sukumaraswami/comic/page_0${scene.contains('Page 2') ? 2 : 3}.jpg',
          bottomPanel: scene?.contains('Bottom') ?? false,
        );
      })
      .toList();
}
