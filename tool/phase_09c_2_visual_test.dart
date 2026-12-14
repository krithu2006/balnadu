import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/interactive_quiz_test.dart' show tapVisible;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart'
    show currentSession, key, mount, snap, decodeArtwork, readyToFinish;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(loadFonts);
  tearDown(Get.reset);
  const storyId = 'bhaktamara_stotra';

  for (final (language, width, scale, accessible) in [
    ('en', 390, 1.0, false),
    ('kn', 320, 2.3, true),
    ('hi', 430, 2.0, false),
    ('en', 820, 1.75, true),
  ]) {
    testWidgets('$language $width dp shows neutral choices and a full title', (
      tester,
    ) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        const InteractiveQuizScreen(
          storyId: storyId,
          variant: QuizVariant.comic,
        ),
        language: language,
        width: width,
        scale: scale,
        peacock: language == 'hi',
        dark: language == 'hi',
        reduced: language == 'hi',
        accessibleNavigation: accessible,
      );
      final session = currentSession(tester);
      final title = key('quiz_journey_header_text');
      expect(tester.widget<Text>(title).data, 'iq_header'.tr);
      final paragraph = tester.renderObject<RenderParagraph>(title);
      expect(paragraph.didExceedMaxLines, isFalse);
      final titleBox = tester.getRect(title);
      expect(titleBox.right, lessThan(double.parse('$width')));
      expect(titleBox.left, greaterThan(0));

      for (var i = 0; i < 2; i++) {
        await tapVisible(
          tester,
          key('answer_${session.question.correctIds.single}'),
        );
        await tapVisible(tester, key('quiz_submit'));
        await tapVisible(tester, key('quiz_next'));
      }
      expect(session.question.type, QuizQuestionType.trueFalse);
      final yes = key('answer_true');
      final no = key('answer_false');
      GlassSurface material(Finder target) => tester.widget<GlassSurface>(
        find.descendant(of: target, matching: find.byType(GlassSurface)).first,
      );
      (double, double) vertical() =>
          (tester.getTopLeft(yes).dy, tester.getTopLeft(no).dy);
      expect(material(yes).fill, material(no).fill);
      expect(material(yes).border, material(no).border);
      if (scale == 1) {
        expect(vertical().$1, vertical().$2);
      } else {
        expect(vertical().$1, isNot(vertical().$2));
      }
      if (accessible || language == 'hi') {
        final switcher = find.ancestor(
          of: key(session.question.id),
          matching: find.byType(AnimatedSwitcher),
        );
        expect(
          tester.widget<AnimatedSwitcher>(switcher.first).duration,
          Duration.zero,
        );
      }
      await snap(tester, boundary, 'screenshots/statement-$language-$width');
      final wrong = session.question.correctIds.single == 'true' ? no : yes;
      await tapVisible(tester, wrong);
      await snap(
        tester,
        boundary,
        'replays/statement/$language-$width-selected',
      );
      await tester.tap(key('quiz_submit'));
      await tester.tap(key('quiz_submit'));
      await tester.pumpAndSettle();
      expect(session.answers.length, 3);
      expect(session.submitted, isTrue);
      expect(session.score, 20);
      expect(find.text(session.question.incorrectFeedback), findsOneWidget);
      expect(key('quiz_next').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the eight-question Comic result shows 100% and 80 points', (
    tester,
  ) async {
    expect(phase09cQuizReview, isTrue);
    await initialize();
    final progress = Get.find<ProgressService>();
    progress.recordQuizResult(
      storyId: storyId,
      storyTitle: 'Bhaktamara Stotra',
      score: 90,
      total: 100,
    );
    final original = progress.all.single.toJson();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const InteractiveQuizScreen(storyId: storyId, variant: QuizVariant.comic),
      width: 390,
    );
    final session = readyToFinish(tester);
    // Interact through the mounted screen on the final transition.
    final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
    state.next();
    await tester.pumpAndSettle();
    expect(session.score, 80);
    expect(key('quiz_educational_percentage'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('iq_raw_points'.tr), findsOneWidget);
    expect(find.text('80 / 80'), findsOneWidget);
    expect(progress.all.single.toJson(), original);
    await decodeArtwork(tester);
    await snap(tester, boundary, 'screenshots/perfect-comic-en-390');
  });

  testWidgets(
    'Profile separates classic history, quiz percentages and Story points',
    (tester) async {
      await initialize();
      final progress = Get.find<ProgressService>();
      for (final (variant, score, total) in [
        (null, 90, 100),
        (QuizVariant.story, 80, 80),
        (QuizVariant.comic, 70, 90),
      ]) {
        progress.recordQuizResult(
          storyId: storyId,
          storyTitle: 'Bhaktamara Stotra',
          score: score,
          total: total,
          quizId: variant == null ? null : quizVariantId(storyId, variant),
        );
      }
      await mount(tester, GlobalKey(), const Scaffold(body: ProfileTab()));
      await tapVisible(tester, find.text('profile_history_title'.tr));
      expect(find.textContaining('Story points · 90/100'), findsOneWidget);
      expect(
        find.textContaining('Latest 90 / 100 · Best 90 / 100'),
        findsOneWidget,
      );
      expect(find.text('Latest 80 / 80 · Best 80 / 80'), findsOneWidget);
      expect(find.text('Latest result · 100%'), findsOneWidget);
      expect(find.text('Latest 70 / 90 · Best 70 / 90'), findsOneWidget);
      expect(find.text('Latest result · 78%'), findsOneWidget);
      expect(progress.totalPoints, 90);
    },
  );
}
