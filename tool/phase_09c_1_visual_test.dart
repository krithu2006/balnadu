import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart'
    show currentSession, decodeArtwork, key, mount, snap;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('Bhaktamara introduction at 360 dp', (tester) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const QuizIntroScreen(
        storyId: 'bhaktamara_stotra',
        variant: QuizVariant.story,
      ),
    );
    await decodeArtwork(tester);
    await snap(tester, boundary, 'screenshots/00-en-360-introduction');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tablet picture options accept keyboard focus and keep the action reachable',
    (tester) async {
      await initialize();
      const storyId = 'maharakshasa_vidyadhara';
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        const InteractiveQuizScreen(
          storyId: storyId,
          variant: QuizVariant.story,
        ),
        width: 820,
        language: 'kn',
        dark: true,
        peacock: true,
      );
      await decodeArtwork(tester);
      final session = currentSession(tester);
      final options = session.itemOrder;
      final left = key('answer_${options.first}');
      final right = key('answer_${options.last}');
      expect(tester.getRect(left).top, tester.getRect(right).top);
      expect(tester.getRect(left).left, lessThan(tester.getRect(right).left));
      await snap(tester, boundary, 'screenshots/13-kn-820-dark-tablet');
      for (var i = 0; i < 9 && session.answer.ids.isEmpty; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        var inAnswer = false;
        focused?.visitAncestorElements((element) {
          inAnswer = [
            ValueKey('answer_${options.first}'),
            ValueKey('answer_${options.last}'),
          ].contains(element.widget.key);
          return !inAnswer;
        });
        if (inAnswer) {
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
        }
      }
      expect(session.answer.ids, hasLength(1));
      expect(key('quiz_submit').hitTestable(), findsOneWidget);
      final semantics = tester.ensureSemantics();
      try {
        expect(
          find.bySemanticsLabel(
            'iq_progress'.trParams({
              'current': '1',
              'total': '${session.questions.length}',
            }),
          ),
          findsOneWidget,
        );
      } finally {
        semantics.dispose();
      }
      expect(tester.takeException(), isNull);
    },
  );
}
