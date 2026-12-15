import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/widgets/quiz_connection_board.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/interactive_quiz_test.dart' show solve, tapVisible;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_09c_quiz_review_test.dart'
    show currentSession, key, mount, snap, reach, atTop;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final (language, width, scale) in [('en', 390, 1.0), ('kn', 320, 2.3)]) {
    testWidgets(
      'pair identity and chronological feedback at $language $width',
      (tester) async {
        await initialize();
        final boundary = GlobalKey();
        await mount(
          tester,
          boundary,
          const InteractiveQuizScreen(
            storyId: 'bhaktamara_stotra',
            variant: QuizVariant.comic,
          ),
          language: language,
          width: width,
          scale: scale,
        );
        final session = currentSession(tester);
        final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
        while (session.question.type != QuizQuestionType.matching) {
          solve(session);
          session.submit();
          state.next();
          await tester.pumpAndSettle();
        }
        final q = session.question;
        final left = session.itemOrder.first;
        final height = tester.getSize(key('answer_$left')).height;
        final partner = q.correctPairs[left]!;
        await tapVisible(tester, key('answer_$left'));
        await tapVisible(tester, key('answer_right_$partner'));
        await reach(tester, key('answer_$left'));
        await waitAssets(tester);
        expect(tester.getSize(key('answer_$left')).height, height);
        expect(session.answer.pairs[left], partner);
        final board = tester.widget<QuizConnectionBoard>(
          find.byType(QuizConnectionBoard),
        );
        expect(board.links, hasLength(1));
        final number = find.descendant(
          of: key('answer_$left'),
          matching: find.text('1'),
        );
        expect(number, findsOneWidget);
        await snap(tester, boundary, 'interactions/$language-pair-linked');
        for (final pair in q.correctPairs.entries) {
          await tapVisible(tester, key('answer_${pair.key}'));
          await tapVisible(tester, key('answer_right_${pair.value}'));
        }
        await atTop(tester);
        await snap(tester, boundary, 'interactions/$language-pairs-complete');
        await tapVisible(tester, key('quiz_submit'));
        await tapVisible(tester, key('quiz_next'));
        final ordering = session.question;
        expect(ordering.type, QuizQuestionType.ordering);
        await waitAssets(tester);
        if (ordering.accepts(session.answer)) session.reorder(0, 1);
        await snap(tester, boundary, 'interactions/$language-order-input');
        await tapVisible(tester, key('quiz_submit'));
        expect(ordering.accepts(session.answer), isFalse);
        await waitAssets(tester);
        final sequences = tester
            .widgetList<QuizIllustratedOrder>(find.byType(QuizIllustratedOrder))
            .toList();
        expect(sequences.map((s) => s.answer.ids), [
          session.answer.ids,
          ordering.correctIds,
        ]);
        await snap(tester, boundary, 'interactions/$language-order-feedback');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
