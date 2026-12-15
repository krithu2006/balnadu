import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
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
import 'package:jain_stories_app/data/badges.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_03a_reader_review_test.dart' show capture, phase, root;

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 90)),
    );
    await tester.pump(const Duration(milliseconds: 220));
  }
}

void main() {
  if (root.isEmpty || !{'before', 'after'}.contains(phase)) {
    throw StateError('Set BALNADU review flags.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final name in [
    'profile',
    'badge',
    'avatar',
    'evolution',
    'quiz-correct',
    'quiz-incorrect',
    'quiz-result',
    'interactive-hi-large',
  ]) {
    testWidgets('$phase $name production capture', (tester) async {
      final theme = await initialize();
      final locale = switch (name) {
        'badge' || 'quiz-incorrect' => LanguageService.kannada,
        'interactive-hi-large' => LanguageService.hindi,
        _ => LanguageService.english,
      };
      final dark = name == 'badge' || name == 'interactive-hi-large';
      final reduced = name == 'interactive-hi-large';
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      final progress = Get.find<ProgressService>();
      progress.earnedBadgeIds.addAll(['first_story', 'first_comic']);
      if (name == 'profile') {
        progress.currentStreak.value = 2;
        progress.longestStreak.value = 2;
      }
      if (name == 'evolution') {
        progress.earnedBadgeIds.add('perfect_score');
        for (final id in ['bahubali', 'shravanabelagola']) {
          progress.recordQuizResult(
            storyId: id,
            storyTitle: 'Review',
            score: 100,
            total: 100,
          );
        }
      }
      final boundary = GlobalKey();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(reduced ? 320 : 390, 844);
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
              textScaler: TextScaler.linear(reduced ? 1.5 : 1),
              accessibleNavigation: reduced,
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: switch (name) {
            'profile' || 'badge' => const Scaffold(body: ProfileTab()),
            'avatar' || 'evolution' => const MyAvatarScreen(),
            'interactive-hi-large' => QuizScreen(
              storyId: 'bhaktamara_stotra',
              variant: QuizVariant.comic,
            ),
            _ => QuizScreen(),
          },
        ),
      );
      await settle(tester);

      Future<void> image(String id) =>
          capture(tester, boundary, 'screenshots/$phase/$id.png');
      Future<void> replay(String sequence, List<int> milliseconds) async {
        for (final (i, ms) in milliseconds.indexed) {
          await tester.pump(Duration(milliseconds: ms));
          if (phase == 'after') {
            await capture(
              tester,
              boundary,
              'frames/$sequence/${i.toString().padLeft(2, '0')}.png',
            );
          }
        }
      }

      if (name == 'profile') {
        await image('reading-progress');
        final all = find.byTooltip('view_all'.tr);
        await tester.scrollUntilVisible(
          all,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(all);
        await settle(tester);
        expect(find.text('badge_first_comic_title'.tr), findsWidgets);
        await image('achievements');
      } else if (name == 'badge') {
        final dialog = showBadgeUnlockedDialog(
          allBadges.firstWhere((b) => b.id == 'first_comic'),
        );
        await replay('badge', [0, 100, 110, 120, 160, 180, 230, 200]);
        await image('badge-unlock');
        await tester.tap(find.text('close'.tr));
        await settle(tester);
        await dialog;
      } else if (name == 'avatar') {
        final rabbit = key('collection-rabbit');
        await tester.scrollUntilVisible(
          rabbit,
          155,
          scrollable: find.byType(Scrollable).first,
        );
        await settle(tester);
        await image('avatar-collection');
        await tester.tap(rabbit);
        await replay('avatar', [0, 40, 45, 50, 50, 90]);
        expect(progress.avatarId.value, 'rabbit');
        await image('avatar-selected');
      } else if (name == 'evolution') {
        expect(key('avatar_evolution_glass'), findsOneWidget);
        await image('avatar-evolution');
      } else if (name == 'interactive-hi-large') {
        await image(name);
      } else {
        final controller = Get.find<QuizController>();
        final questions = quizForStory('bahubali');
        final result = name == 'quiz-result';
        if (result) {
          controller.currentIndex.value = questions.length - 1;
          controller.score.value = (questions.length - 2) * pointsPerQuestion;
          await settle(tester);
        }
        final q = questions[controller.currentIndex.value];
        if (name == 'quiz-correct') await image('quiz-question');
        final correct = q.correctOptionIndex;
        final option = name == 'quiz-incorrect'
            ? (correct + 1) % q.options.length
            : correct;
        final answer = key('q${controller.currentIndex.value}_option$option');
        await tester.ensureVisible(answer);
        await tester.tap(answer);
        if (result) {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1100));
          await replay('quiz-result', [0, 55, 65, 80, 100, 120, 140, 160]);
          expect(find.text('40 / 50'), findsOneWidget);
        } else if (name == 'quiz-correct') {
          await replay('quiz-answer', [0, 32, 45, 50, 60, 80, 100]);
        } else {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 620));
        }
        await image(name);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
