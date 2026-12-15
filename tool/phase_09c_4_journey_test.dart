import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/learning_game_screen.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/interactive_quiz_test.dart' show solve;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart' show currentSession, mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('five practice questions finish without leaving the quiz', (
    tester,
  ) async {
    await initialize();
    await mount(
      tester,
      GlobalKey(),
      const InteractiveQuizScreen(
        storyId: 'bhaktamara_stotra',
        variant: QuizVariant.story,
      ),
    );
    final session = currentSession(tester);
    final dynamic quizState = tester.state(find.byType(InteractiveQuizScreen));
    for (var i = 0; i < 5; i++) {
      solve(session);
      session.submit();
      quizState.setState(() {});
      await tester.pump();
      quizState.next();
      await tester.pumpAndSettle();
      expect(find.byType(LearningGameScreen), findsNothing);
      expect(find.byKey(const ValueKey('learning_games_entry')), findsNothing);
    }
    expect(session.finished, isTrue);
    expect(currentSession(tester).answers, hasLength(5));
    expect(Get.find<ProgressService>().totalPoints, 0);
  });
}
