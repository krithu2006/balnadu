import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/quiet_hours_blocker.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

const _notice = ValueKey('daily_reading_limit_notice');

Future<void> _open(
  WidgetTester tester, {
  required bool comic,
  bool enforce = true,
  bool used = true,
  int secondsUsed = 0,
  Map<String, Object> stored = const {},
}) async {
  final theme = await initialize({
    'profile_profile_1_parent_daily_limit_minutes': 10,
    if (enforce) 'profile_profile_1_parent_daily_limit_enforced': true,
    ...stored,
  });
  if (used) {
    Get.find<ProgressService>().addReadingTime(const Duration(minutes: 10));
  } else if (secondsUsed > 0) {
    Get.find<ProgressService>().addReadingTime(Duration(seconds: secondsUsed));
  }
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: LanguageService.english,
      theme: theme.themeData,
      home: Builder(
        builder: (_) => comic ? ComicReaderScreen() : StoryReaderScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final comic in [false, true]) {
    final reader = comic ? 'comic' : 'storybook';
    testWidgets('a direct $reader route applies the exhausted daily limit', (
      tester,
    ) async {
      await _open(tester, comic: comic);
      expect(find.byKey(_notice), findsOneWidget);
      expect(
        find.byKey(
          ValueKey(comic ? 'comic_header_title' : 'story_reader_header_title'),
        ),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('an open $reader is blocked when the child uses the limit', (
      tester,
    ) async {
      await _open(tester, comic: comic, used: false);
      expect(find.byKey(_notice), findsNothing);
      Get.find<ProgressService>().addReadingTime(const Duration(minutes: 10));
      await tester.pump();
      expect(find.byKey(_notice), findsOneWidget);
      // Saved callbacks from the previous build cannot turn pages while blocked.
      final progress = Get.find<ProgressService>();
      if (comic) {
        Get.find<ComicController>().onPageChanged(1);
        expect(progress.comicPosition('bahubali'), 0);
      } else {
        Get.find<ReaderController>().onPageChanged(1);
        expect(progress.readerPosition('bahubali'), 0);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('a pre-existing daily target remains a voluntary goal', (
    tester,
  ) async {
    await _open(tester, comic: false, enforce: false);
    expect(find.byKey(_notice), findsNothing);
    expect(
      find.byKey(const ValueKey('story_reader_header_title')),
      findsOneWidget,
    );
  });

  testWidgets('a persisted active slice prevents reset-by-restart at the cap', (
    tester,
  ) async {
    final now = DateTime.now();
    final date = '${now.year}-${now.month}-${now.day}';
    await _open(
      tester,
      comic: false,
      used: false,
      stored: {
        'profile_profile_1_progress_daily_reading_date': date,
        'profile_profile_1_progress_daily_reading_seconds': 595,
        'profile_profile_1_progress_reading_cap_checkpoint_v1': '$date:600',
      },
    );
    expect(find.byKey(_notice), findsOneWidget);
    expect(Get.find<ProgressService>().todayReadingSeconds.value, 595);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the quiet-hours blocker removes keyboard and semantics access', (
    tester,
  ) async {
    final theme = await initialize();
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var activated = 0;
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        theme: theme.themeData,
        home: QuietHoursAccessGate(
          child: Scaffold(
            body: TextButton(
              focusNode: focus,
              onPressed: () => activated++,
              child: const Text('Private reader control'),
            ),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(find.semantics.byLabel('Private reader control'), findsOne);
    Get.find<ParentService>().quietHoursActive.value = true;
    await tester.pump();
    await tester.pump();
    expect(find.semantics.byLabel('Private reader control'), findsNothing);
    expect(focus.canRequestFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(activated, 0);
    semantics.dispose();
  });

  testWidgets('only a foreground reader consumes the final live second', (
    tester,
  ) async {
    await _open(tester, comic: false, used: false, secondsUsed: 599);
    final progress = Get.find<ProgressService>();
    expect(find.byKey(_notice), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1050)),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(progress.todayReadingSeconds.value, 599);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1050)),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(progress.todayReadingSeconds.value, 600);
    expect(find.byKey(_notice), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('legacy preferences and changed civil time stay safe on resume', (
    tester,
  ) async {
    await initialize({
      'quietHoursEnabled': true,
      'quietHoursStart': 'invalid',
      'quietHoursEnd': 1499,
      'profile_profile_1_parent_daily_limit_minutes': -5,
    });
    await Get.delete<ParentService>(force: true);
    var now = DateTime(2026, 12, 5, 12);
    final parent = await Get.putAsync(
      () => ParentService(now: () => now).init(),
    );
    expect(parent.quietHoursStart.value, 20 * 60);
    expect(parent.quietHoursEnd.value, 7 * 60);
    expect(parent.dailyLimitMinutes.value, 0);
    expect(parent.quietHoursActive.value, isFalse);
    now = DateTime(2026, 12, 6, 3);
    parent.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(parent.quietHoursActive.value, isTrue);
  });

  testWidgets('quiet hours block final submission until access resumes', (
    tester,
  ) async {
    await initialize();
    final parent = Get.find<ParentService>();
    final quiz = Get.put(QuizController('bahubali'));
    for (var i = 0; i < 4; i++) {
      quiz.selectAnswer(
        quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
      );
      quiz.advance();
    }
    quiz.selectAnswer(
      quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
    );
    parent.quietHoursActive.value = true;
    quiz.advance();
    await tester.pump(const Duration(milliseconds: 1100));
    expect(quiz.finished.value, isFalse);
    expect(quiz.score.value, 0);
    expect(quiz.session.answers.length, 4);
    parent.quietHoursActive.value = false;
    quiz.advance();
    await tester.pump(const Duration(milliseconds: 1100));
    expect(quiz.finished.value, isTrue);
    expect(quiz.score.value, 5 * pointsPerQuestion);
  });

  testWidgets('round-trip profile switching retires a pending quiz result', (
    tester,
  ) async {
    await initialize();
    final profiles = Get.find<ProfileService>();
    final first = profiles.activeProfileId.value;
    final second = (await profiles.createProfile(
      name: 'Review Child B',
      avatarId: 'cat',
    ))!;
    await profiles.switchProfile(first);
    final quiz = Get.put(QuizController('bahubali'));
    for (var i = 0; i < 4; i++) {
      quiz.selectAnswer(
        quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
      );
      quiz.advance();
    }
    quiz.selectAnswer(
      quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
    );
    await profiles.switchProfile(second.id);
    await profiles.switchProfile(first);
    await tester.pump(const Duration(milliseconds: 1100));
    quiz.advance();
    expect(quiz.ownsRun, isFalse);
    expect(quiz.finished.value, isFalse);
  });

  testWidgets('an open reader loses access after switching the active child', (
    tester,
  ) async {
    await _open(tester, comic: false, used: false);
    await Get.find<ProfileService>().createProfile(
      name: 'Review Child B',
      avatarId: 'cat',
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('story_reader_header_title')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('reading_profile_changed_notice')),
      findsOneWidget,
    );
  });

  testWidgets('quiet hours update when the boundary passes in the foreground', (
    tester,
  ) async {
    await initialize();
    await Get.delete<ParentService>(force: true);
    var now = DateTime(2026, 12, 5, 19, 59, 59);
    final parent = await Get.putAsync(
      () => ParentService(now: () => now).init(),
    );
    parent.monitorQuietHours();
    await parent.setQuietHoursRange(start: 20 * 60, end: 21 * 60);
    await parent.setQuietHoursEnabled(true);
    expect(parent.quietHoursActive.value, isFalse);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(parent.quietHoursActive.value, isTrue);
    now = now.add(const Duration(hours: 1));
    await tester.pump(const Duration(hours: 1));
    expect(parent.quietHoursActive.value, isFalse);
    await Get.delete<ParentService>(force: true);
  });
}
