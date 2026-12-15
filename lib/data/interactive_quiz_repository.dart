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

// Never reinterpret earlier attempts under a shorter denominator.
String fiveQuizId(
  String storyId,
  QuizVariant variant, {
  bool classic = false,
}) => "${quizVariantId(storyId, variant)}_five_${classic ? 'classic' : 'v1'}";

List<String> quizHistoryKeys(String storyId, QuizVariant variant) => [
  fiveQuizId(storyId, variant),
  fiveQuizId(storyId, variant, classic: true),
  quizVariantId(storyId, variant),
];

// IDs, rather than bank ordering, define this edition. A missing source
// or answer makes the entire variant unavailable.
const _five = <String, List<String>>{
  'bahubali': ['contests', 'stop', 'chakra', 'forgiveness', 'elephant'],
  'shravanabelagola': ['promise', 'arrow', 'stone', 'first_offering', 'milk'],
  'parshvanath': ['log', 'mantra', 'storm', 'canopy', 'knowledge'],
  'chanakya_muni': ['ambali', 'strategy', 'release', 'teacher', 'no_revenge'],
  'vidyucchora': ['challenge', 'clue', 'teaching', 'confession', 'returns'],
  'padmavathi_hombucha': ['idol', 'rule', 'bridle', 'pearl', 'pond'],
  'namokara_mantra_mahime': [
    'bull',
    'remember_picture',
    'temple',
    'recognition',
    'gratitude',
  ],
  'bhaktamara_stotra': [
    'hymn_picture',
    'namamala',
    'adinatha',
    'pardon',
    'ahimsa',
  ],
  'danthikumara': ['unaware', 'achyuta', 'noticed', 'remembers', 'vows'],
  'maharakshasa_vidyadhara': [
    'lotus_picture',
    'question',
    'rejoicing',
    'fire',
    'renunciation',
  ],
};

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
  final bank = _phase09cQuestions(
    storyId,
    variant,
    language,
    preview: phase09cQuizReview,
  );
  final byId = {
    for (final q in bank)
      if (q.correctIds.length == 1 &&
          q.items.containsKey(q.correctIds.single) &&
          q.type != QuizQuestionType.matching &&
          q.type != QuizQuestionType.ordering &&
          q.type != QuizQuestionType.multiSelect)
        q.id: q,
  };
  final selected = [
    for (final id in _five[storyId] ?? const <String>[])
      ?byId['${storyId}_09c_$id'],
  ];
  return selected.length == 5 ? selected : const [];
}
