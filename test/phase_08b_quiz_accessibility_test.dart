import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'interactive_quiz_fixture.dart';
import 'color_theme_test.dart' show initialize;
import 'interactive_quiz_test.dart' show solve, tapVisible;

Future<void> mountHindiQuiz(WidgetTester tester, Widget Function() home) async {
  final theme = await initialize();
  installQuizFixture();
  final locale = LanguageService.hindi;
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  Get.find<ProgressService>().earnedBadgeIds.addAll(
    allBadges.map((badge) => badge.id),
  );
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 700);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2.3),
          accessibleNavigation: true,
        ),
        child: child!,
      ),
      home: home(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets(
    'narrow Hindi quiz preserves the full heading and exposes result actions',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await mountHindiQuiz(tester, QuizScreen.new);
        final heading = 'quiz_title'.tr;
        expect(heading, 'कहानी प्रश्नोत्तरी');
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(heading),
        );
        expect(paragraph.didExceedMaxLines, isTrue);
        expect(find.bySemanticsLabel(heading), findsOneWidget);

        final quiz = Get.find<QuizController>();
        quiz.score.value = 40;
        quiz.finished.value = true;
        await tester.pumpAndSettle();
        expect(find.text('40 / 50'), findsOneWidget);

        final title = find.text(storyForId('bahubali').title);
        expect(title, findsOneWidget);
        for (final label in [
          'share_button',
          'back_to_home',
          'iq_back_story',
          'quiz_play_again',
        ]) {
          final action = find.text(label.tr);
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget, reason: label);
        }
        await tester.tap(find.text('quiz_play_again'.tr));
        await tester.pumpAndSettle();
        expect(quiz.finished.value, isFalse);
        expect(find.bySemanticsLabel(heading), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'narrow Hindi illustrated quiz can reach review and result actions',
    (tester) async {
      const storyId = fixtureQuizStory;
      final semantics = tester.ensureSemantics();
      try {
        await mountHindiQuiz(
          tester,
          () => const InteractiveQuizScreen(
            storyId: storyId,
            variant: QuizVariant.comic,
          ),
        );
        final heading = storyForId(storyId).title;
        expect(find.bySemanticsLabel(heading), findsOneWidget);

        // The existing interaction suite exercises the inputs for every question.
        // Move the session to the final Next to exercise the real result route.
        final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
        final session = state.session as InteractiveQuizSession;
        for (var index = 0; index < session.questions.length; index++) {
          solve(session);
          session.submit();
          if (index < session.questions.length - 1) session.next();
        }
        state.next();
        await tester.pumpAndSettle();
        expect(
          find.text('${session.score} / ${session.questions.length * 10}'),
          findsOneWidget,
        );
        await tapVisible(tester, find.text('iq_review'.tr));
        expect(find.byType(QuizReviewScreen), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        final scroll = find.byType(Scrollable).first;
        for (final label in ['iq_retry', 'iq_back_comic', 'back_to_home']) {
          final action = find.text(label.tr);
          if (action.evaluate().isEmpty) {
            tester.state<ScrollableState>(scroll).position.jumpTo(0);
            await tester.pump();
            await tester.scrollUntilVisible(action, 170, scrollable: scroll);
          }
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget, reason: label);
        }
        await tapVisible(tester, find.text('iq_retry'.tr));
        expect(session.finished, isFalse);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}
