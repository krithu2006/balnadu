import '../models/interactive_quiz.dart';

typedef QuizCopy = (String, String, String);

String quizCopy(QuizCopy copy, String language) => switch (language) {
  'kn' => copy.$2,
  'hi' => copy.$3,
  _ => copy.$1,
};

/// Owner-review content. Each question declares its narrative source. Shared
/// questions have both references and use one set of localized IDs and answers.
class ReviewQuizQuestion {
  const ReviewQuizQuestion(
    this.id,
    this.type,
    this.prompt,
    this.explanation, {
    required this.storySource,
    this.comicSource,
    this.items = const {},
    this.rightItems = const {},
    this.answer = const [],
    this.pairs = const {},
    this.artwork = const {},
    this.scene,
    this.sceneLabel,
  });

  final String id, storySource;
  final String? comicSource, scene;
  final QuizQuestionType type;
  final QuizCopy prompt, explanation;
  final QuizCopy? sceneLabel;
  final Map<String, QuizCopy> items, rightItems;
  final List<String> answer;
  final Map<String, String> pairs, artwork;

  InteractiveQuiz localize(
    String storyId,
    String language, {
    bool isPreview = true,
  }) {
    String copy(QuizCopy value) => quizCopy(value, language);
    return InteractiveQuiz(
      id: '${storyId}_09c_$id',
      storyId: storyId,
      type: type,
      question: copy(prompt),
      items: type == QuizQuestionType.trueFalse
          ? {
              'true': copy(('True', 'ಸರಿ', 'सही')),
              'false': copy(('False', 'ತಪ್ಪು', 'गलत')),
            }
          : items.map((id, label) => MapEntry(id, copy(label))),
      rightItems: rightItems.map((id, label) => MapEntry(id, copy(label))),
      correctIds: answer,
      correctPairs: pairs,
      hint: '',
      correctFeedback:
          '${copy(('Well done!', 'ಬಹಳ ಚೆನ್ನಾಗಿದೆ!', 'बहुत अच्छे!'))} ${copy(explanation)}',
      incorrectFeedback: copy(explanation),
      imagePath: scene,
      sceneLabel: sceneLabel == null ? null : copy(sceneLabel!),
      itemArtwork: artwork,
      fullScene: scene != null,
      shuffleItems: type != QuizQuestionType.trueFalse,
      isPreview: isPreview,
    );
  }
}

ReviewQuizQuestion choice(
  String id,
  String storySource,
  String? comicSource,
  QuizCopy prompt,
  QuizCopy explanation,
  Map<String, QuizCopy> items,
  String correct, {
  QuizQuestionType type = QuizQuestionType.singleChoice,
  Map<String, String> artwork = const {},
  String? scene,
  QuizCopy? sceneLabel,
}) => ReviewQuizQuestion(
  id,
  type,
  prompt,
  explanation,
  storySource: storySource,
  comicSource: comicSource,
  items: items,
  answer: [correct],
  artwork: artwork,
  scene: scene,
  sceneLabel: sceneLabel,
);

ReviewQuizQuestion statement(
  String id,
  String storySource,
  String? comicSource,
  QuizCopy prompt,
  QuizCopy explanation,
  bool correct,
) => ReviewQuizQuestion(
  id,
  QuizQuestionType.trueFalse,
  prompt,
  explanation,
  storySource: storySource,
  comicSource: comicSource,
  answer: [correct.toString()],
);

ReviewQuizQuestion chronology(
  String storySource,
  String? comicSource,
  QuizCopy explanation,
  Map<String, QuizCopy> events,
  Map<String, String> artwork,
) => ReviewQuizQuestion(
  'timeline',
  QuizQuestionType.ordering,
  (
    'Put these events in story order.',
    'ಈ ಘಟನೆಗಳನ್ನು ಕಥೆಯ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸು.',
    'इन घटनाओं को कहानी के क्रम में लगाओ।',
  ),
  explanation,
  storySource: storySource,
  comicSource: comicSource,
  items: events,
  answer: events.keys.toList(),
  artwork: artwork,
);

ReviewQuizQuestion matching(
  String storySource,
  String? comicSource,
  QuizCopy prompt,
  QuizCopy explanation,
  Map<String, QuizCopy> left,
  Map<String, QuizCopy> right,
  Map<String, String> pairs, {
  Map<String, String> artwork = const {},
}) => ReviewQuizQuestion(
  'pairs',
  QuizQuestionType.matching,
  prompt,
  explanation,
  storySource: storySource,
  comicSource: comicSource,
  items: left,
  rightItems: right,
  pairs: pairs,
  artwork: artwork,
);

const matchPeople = (
  'Match each person with what they did.',
  'ಪ್ರತಿಯೊಬ್ಬರನ್ನು ಅವರು ಮಾಡಿದ ಕೆಲಸದೊಂದಿಗೆ ಹೊಂದಿಸು.',
  'हर व्यक्ति को उसके काम से मिलाओ।',
);
