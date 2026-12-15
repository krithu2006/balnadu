import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/badge_unlock_dialog.dart';
import 'package:jain_stories_app/widgets/comic_panel_view.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root;

Finder key(String id) => find.byKey(ValueKey(id));

Future<void> painted(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final fixture in [
    'quiz-hi',
    'interactive-hi',
    'avatar',
    'achievements',
  ]) {
    testWidgets('matched $fixture evidence', (tester) async {
      final theme = await initialize();
      final hindi = fixture.endsWith('-hi');
      final locale = hindi ? LanguageService.hindi : LanguageService.english;
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(hindi ? AppThemeMode.dark : AppThemeMode.light);
      final progress = Get.find<ProgressService>();
      progress.earnedBadgeIds.addAll(['first_story', 'first_comic']);
      final boundary = GlobalKey();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(hindi ? 320 : 390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(hindi ? 2.3 : 1),
              disableAnimations: hindi,
              accessibleNavigation: hindi,
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: switch (fixture) {
            'quiz-hi' => QuizScreen(),
            'interactive-hi' => QuizScreen(
              storyId: 'bhaktamara_stotra',
              variant: QuizVariant.comic,
            ),
            'avatar' => const MyAvatarScreen(),
            _ => const Scaffold(body: ProfileTab()),
          },
        ),
      );
      await painted(tester);

      Future<void> image(String name) =>
          capture(tester, boundary, 'screenshots/rewards/$name.png');

      if (fixture == 'quiz-hi') {
        final controller = Get.find<QuizController>();
        final questions = quizForStory('bahubali');
        final question = key('question_0');
        final firstAnswer = key('q0_option0');
        expect(question, findsOneWidget);
        expect(firstAnswer, findsOneWidget);
        final gap =
            tester.getTopLeft(firstAnswer).dy -
            tester.getBottomLeft(question).dy;
        debugPrint('Hindi classic quiz question-to-answer space: $gap dp');
        await image('quiz-question-hi-230');
        controller.currentIndex.value = questions.length - 1;
        controller.score.value = (questions.length - 2) * pointsPerQuestion;
        await painted(tester);
        final option = key(
          'q${questions.length - 1}_option${questions.last.correctOptionIndex}',
        );
        await tester.scrollUntilVisible(
          option,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(option);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await painted(tester);
        expect(find.text('40 / 50'), findsOneWidget);
        await image('quiz-result-hi-230');
      } else if (fixture == 'interactive-hi') {
        final q = interactiveQuizForStory(
          'bhaktamara_stotra',
          variant: QuizVariant.comic,
        ).first;
        expect(key(q.id), findsOneWidget);
        if (q.imagePath != null) {
          final panel = find.byType(ComicPanelView);
          expect(panel, findsOneWidget);
          await waitAssets(tester);
          debugPrint('Hindi illustrated quiz panel: ${tester.getSize(panel)}');
        }
        await image('interactive-quiz-hi-230');
        final scrollable = find.byType(Scrollable).first;
        await tester.drag(scrollable, const Offset(0, -480));
        await tester.pumpAndSettle();
        await waitAssets(tester);
        await image('interactive-quiz-hi-230-scrolled');
      } else if (fixture == 'avatar') {
        final rabbit = key('collection-rabbit');
        await tester.scrollUntilVisible(
          rabbit,
          155,
          scrollable: find.byType(Scrollable).first,
        );
        await painted(tester);
        await image('avatar-selection');
        await tester.tap(rabbit);
        await painted(tester);
        expect(progress.avatarId.value, 'rabbit');
        await image('avatar-selected');
      } else {
        final all = find.byTooltip('view_all'.tr);
        await tester.scrollUntilVisible(
          all,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(all);
        await painted(tester);
        expect(find.text('badge_first_comic_title'.tr), findsWidgets);
        await image('achievements');
        final dialog = showBadgeUnlockedDialog(
          allBadges.firstWhere((badge) => badge.id == 'first_comic'),
        );
        await painted(tester);
        await image('badge-dialog');
        await tester.tap(find.text('close'.tr));
        await painted(tester);
        await dialog;
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
