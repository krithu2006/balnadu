import 'package:get/get.dart';
import '../models/interactive_quiz.dart';
import 'sukumaraswami_quiz_data.dart';

String quizVariantId(String storyId, QuizVariant variant) =>
    '${storyId}_${variant.name}_quiz';

List<InteractiveQuiz> interactiveQuizForStory(
  String storyId, {
  QuizVariant variant = QuizVariant.story,
}) {
  if (storyId != 'sukumaraswami') return const [];
  final language = Get.locale?.languageCode ?? 'en';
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
