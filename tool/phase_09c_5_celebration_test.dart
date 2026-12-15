import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart' show mount, snap, readyToFinish;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);
  for (final perfect in [true, false]) {
    testWidgets('result animation ${perfect ? 'perfect' : 'partial'}', (
      tester,
    ) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        const InteractiveQuizScreen(
          storyId: 'bhaktamara_stotra',
          variant: QuizVariant.story,
        ),
      );
      final session = readyToFinish(tester);
      if (!perfect) {
        for (final q in session.questions.take(session.questions.length ~/ 2)) {
          session.answers[q.id] = QuizAnswer();
        }
      }
      final expected = session.score;
      final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
      state.next();
      await tester.pump();
      for (var i = 0; i < 60; i++) {
        if (tester
            .widgetList<RawImage>(find.byType(RawImage))
            .any((raw) => raw.image != null)) {
          break;
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      expect(
        tester
            .widgetList<RawImage>(find.byType(RawImage))
            .any((raw) => raw.image != null),
        isTrue,
      );
      final name = perfect ? 'perfect' : 'partial';
      await snap(tester, boundary, 'celebration/$name-00');
      for (final (i, delay) in [(1, 250), (2, 350), (3, 600)]) {
        await tester.pump(Duration(milliseconds: delay));
        await snap(tester, boundary, 'celebration/$name-0$i');
      }
      await tester.pumpAndSettle();
      expect(session.score, expected);
      expect(
        find.byKey(const ValueKey('quiz_educational_percentage')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
