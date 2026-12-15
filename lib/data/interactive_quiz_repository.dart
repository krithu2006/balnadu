import 'package:get/get.dart';
import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';
import 'phase_09c_quiz_content.dart';

/// The local owner-review build exposes drafts through the real reader flow.
/// The default build only includes existing approved quizzes in its routes.
const phase09cQuizReview = bool.fromEnvironment(
  'BALNADU_PHASE_09C_QUIZ_REVIEW',
);

/// Add only owner-approved story/reader pairs here after a content decision.
const approvedPhase09cVariants = <String, Set<QuizVariant>>{};

/// A localized question source. The application uses the bundled approval
/// path below. Fixtures can supply a source without activating a story.
abstract interface class InteractiveQuizSource {
  List<InteractiveQuiz> questions(
    String storyId,
    QuizVariant variant,
    String language,
  );
}

List<InteractiveQuiz> phase09cReviewQuizForStory(
  String storyId, {
  required QuizVariant variant,
  required String language,
}) => _phase09cQuestions(storyId, variant, language, preview: true);

List<InteractiveQuiz> _phase09cQuestions(
  String storyId,
  QuizVariant variant,
  String language, {
  required bool preview,
}) => [
  for (final question in phase09cQuizContent[storyId] ?? <ReviewQuizQuestion>[])
    if (variant == QuizVariant.story || question.comicSource != null)
      question.localize(storyId, language, isPreview: preview),
];

String quizVariantId(String storyId, QuizVariant variant) =>
    '${storyId}_${variant.name}_quiz';

List<InteractiveQuiz> interactiveQuizForStory(
  String storyId, {
  QuizVariant variant = QuizVariant.story,
}) {
  final language = Get.locale?.languageCode ?? 'en';
  if (Get.isRegistered<InteractiveQuizSource>()) {
    return Get.find<InteractiveQuizSource>().questions(
      storyId,
      variant,
      language,
    );
  }
  if (!phase09cQuizReview &&
      !(approvedPhase09cVariants[storyId]?.contains(variant) ?? false)) {
    return const [];
  }
  return _phase09cQuestions(
    storyId,
    variant,
    language,
    preview: phase09cQuizReview,
  );
}
