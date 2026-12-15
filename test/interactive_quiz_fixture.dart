import 'package:get/get.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/phase_09c_quiz_content.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';

const fixtureQuizStory = 'bhaktamara_stotra';

/// Keeps persistence and route testing independent of pending content approval.
class _FixtureQuizSource implements InteractiveQuizSource {
  @override
  List<InteractiveQuiz> questions(
    String storyId,
    QuizVariant variant,
    String language,
  ) => storyId == fixtureQuizStory
      ? fixtureQuestions(variant, language)
      : const [];
}

void installQuizFixture() =>
    Get.put<InteractiveQuizSource>(_FixtureQuizSource());

List<InteractiveQuiz> fixtureQuestions(QuizVariant variant, String language) =>
    [
      for (final record in phase09cQuizContent[fixtureQuizStory]!)
        _asFixture(
          record.localize(fixtureQuizStory, language, isPreview: false),
          variant,
          language,
        ),
    ];

InteractiveQuiz _asFixture(
  InteractiveQuiz original,
  QuizVariant variant,
  String language,
) => InteractiveQuiz(
  id: '${variant.name}_${original.id}',
  storyId: fixtureQuizStory,
  question: original.question,
  type: original.type,
  items: original.items,
  rightItems: original.rightItems,
  correctIds: original.correctIds,
  correctPairs: original.correctPairs,
  hint: switch (language) {
    'kn' => 'ಘಟನೆಗಳನ್ನು ನೆನಪಿಸಿಕೋ.',
    'hi' => 'घटनाओं को याद करो।',
    _ => 'Think back to the story.',
  },
  correctFeedback: original.correctFeedback,
  incorrectFeedback: original.incorrectFeedback,
  imagePath: original.imagePath == null
      ? null
      : 'assets/stories/bhaktamara_stotra/comic/03.jpg',
  itemArtwork: original.itemArtwork,
);
