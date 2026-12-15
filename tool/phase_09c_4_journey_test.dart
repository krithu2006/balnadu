import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/learning_game_screen.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/interactive_quiz_test.dart' show solve, tapVisible;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart' show currentSession, mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('memory interlude returns to the exact quiz session', (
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
    for (var i = 0; i < 2; i++) {
      solve(session);
      session.submit();
      quizState.setState(() {});
      await tester.pump();
      quizState.next(userInitiated: true);
      await tester.pumpAndSettle();
    }
    expect(find.byType(LearningGameScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);
    expect(session.index, 2);
    expect(session.answers, hasLength(2));
    expect(Get.find<ProgressService>().totalPoints, 0);
    await tapVisible(tester, find.text('Skip and return to the quiz'));
    await tester.pumpAndSettle();
    expect(find.byType(LearningGameScreen), findsNothing);
    expect(currentSession(tester).index, 2);
    expect(currentSession(tester).answers, hasLength(2));
    expect(Get.find<ProgressService>().totalPoints, 0);
  });
}
