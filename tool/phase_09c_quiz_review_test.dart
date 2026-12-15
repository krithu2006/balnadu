import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/phase_09c_quiz_content.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/learning_game_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/quiz_profile_changed.dart';
import 'package:jain_stories_app/widgets/reader_completion.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/auth/fake_auth_backend.dart';
import '../test/interactive_quiz_test.dart' show solve, tapVisible;
import '../test/interactive_quiz_fixture.dart';
import 'comic_floating_review_test.dart' show loadFonts;

const output = String.fromEnvironment(
  'PHASE_09C_REVIEW_ROOT',
  defaultValue: '.codex-review/phase-09c',
);
const baseline = bool.fromEnvironment('PHASE_09C_BASELINE');
const capture = bool.fromEnvironment('PHASE_09C_CAPTURE', defaultValue: true);

Finder key(String id) => find.byKey(ValueKey(id));
InteractiveQuizSession currentSession(WidgetTester tester) {
  final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
  return state.session as InteractiveQuizSession;
}

InteractiveQuizSession readyToFinish(WidgetTester tester) {
  final session = currentSession(tester);
  for (var i = 0; i < session.questions.length; i++) {
    solve(session);
    session.submit();
    if (i < session.questions.length - 1) session.next();
  }
  return session;
}

Future<void> mount(
  WidgetTester tester,
  GlobalKey boundary,
  Widget home, {
  String language = 'en',
  int width = 360,
  double scale = 1,
  bool dark = false,
  bool reduced = false,
  bool accessibleNavigation = false,
  bool peacock = false,
}) async {
  final locale = Locale(language);
  final theme = Get.find<AppThemeService>();
  if (peacock) theme.setColorTheme(AppColorTheme.peacock);
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  Get.find<ProgressService>().earnedBadgeIds.addAll(allBadges.map((b) => b.id));
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width.toDouble(), width == 320 ? 760 : 860);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => RepaintBoundary(
        key: boundary,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 24, bottom: 16),
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduced,
            accessibleNavigation: accessibleNavigation,
          ),
          child: child!,
        ),
      ),
      home: home,
    ),
  );
  // Reader image loading can paint continuously until the decode completes.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 250)),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> snap(WidgetTester tester, GlobalKey boundary, String path) async {
  if (!capture) return;
  final target =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final file = File('$output/$path.png');
    await file.parent.create(recursive: true);
    final image = await target.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

Future<void> decodeArtwork(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    if (tester
        .widgetList<RawImage>(find.byType(RawImage))
        .any((raw) => raw.image != null && raw.image!.width > 40)) {
      return;
    }
  }
  fail('Expected decoded bundled artwork in the captured Flutter frame');
}

Future<void> atTop(WidgetTester tester) async {
  final scroll = find.byType(Scrollable).first;
  tester.state<ScrollableState>(scroll).position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> reach(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await atTop(tester);
    await tester.scrollUntilVisible(
      target,
      160,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 35,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('approved fixture comparison', (tester) async {
    await initialize();
    installQuizFixture();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const InteractiveQuizScreen(
        storyId: fixtureQuizStory,
        variant: QuizVariant.story,
      ),
    );
    final session = currentSession(tester);
    final path = 'comparison/${baseline ? 'before' : 'after'}';
    await snap(tester, boundary, '$path/approved-initial');
    await tapVisible(
      tester,
      key('answer_${session.question.correctIds.first}'),
    );
    await tapVisible(tester, key('quiz_submit'));
    await snap(tester, boundary, '$path/approved-feedback');
    expect(tester.takeException(), isNull);
  });

  if (baseline) return;

  test(
    'export the exact rendered draft bank and registered source references',
    () async {
      if (!capture) return;
      Get.locale = const Locale('en');
      Get.addTranslations(AppTranslations().keys);
      final root = Directory('$output/quizzes');
      await root.create(recursive: true);
      for (final entry in phase09cQuizContent.entries) {
        final id = entry.key;
        final text = StringBuffer('# ${storyForId(id).title}\n\n')
          ..writeln(
            'Owner review. These questions are inactive in the default build. Option order below is for editorial review. The app shuffles by stable IDs.\n',
          );
        for (final question in entry.value) {
          text.writeln('## ${id}_09c_${question.id}\n');
          text.writeln('- Format ${question.type.name}');
          text.writeln('- Storybook ${question.storySource}');
          text.writeln(
            '- Comic Book ${question.comicSource ?? 'Storybook only'}',
          );
          if (question.scene != null) {
            text.writeln('- Scene artwork `${question.scene}`');
          }
          for (final item in question.artwork.entries) {
            text.writeln('- `${item.key}` artwork `${item.value}`');
          }
          for (final lang in ['en', 'kn', 'hi']) {
            final q = question.localize(id, lang);
            text.writeln('\n### ${lang.toUpperCase()}\n');
            text.writeln('${q.question}\n');
            if (q.sceneLabel != null) {
              text.writeln('Image description — ${q.sceneLabel}\n');
            }
            for (final item in {...q.items, ...q.rightItems}.entries) {
              text.writeln('- `${item.key}` — ${item.value}');
            }
            text.writeln('\n**Solution**\n');
            text.writeln(answerText(q, q.solution).split('\n').join('  \n'));
            text.writeln('\n**Correct feedback** — ${q.correctFeedback}');
            text.writeln('\n**Explanation** — ${q.incorrectFeedback}\n');
          }
        }
        await File('${root.path}/$id.md').writeAsString(text.toString());
      }
    },
  );

  testWidgets(
    'English story reader, real completion and full mixed-format flow',
    (tester) async {
      expect(phase09cQuizReview, isTrue);
      await initialize();
      const id = 'bhaktamara_stotra';
      final boundary = GlobalKey();
      final progress = Get.find<ProgressService>();
      Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
      progress.saveReaderPosition(id, storyForId(id).pages.length - 1);
      await mount(tester, boundary, StoryReaderScreen(storyId: id));
      await tester.tap(find.bySemanticsLabel('take_quiz'.tr));
      await tester.pumpAndSettle();
      final dialog = find.byType(ReaderCompletion);
      expect(dialog, findsOneWidget);
      await snap(
        tester,
        boundary,
        'screenshots/01-en-360-light-story-completion',
      );
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('take_quiz'.tr)),
      );
      await tester.pumpAndSettle();
      await tester.tap(key('quiz_start'));
      await tester.pumpAndSettle();
      final quiz = tester.widget<InteractiveQuizScreen>(
        find.byType(InteractiveQuizScreen),
      );
      expect((quiz.storyId, quiz.variant), (id, QuizVariant.story));
      final session = currentSession(tester);
      final badges = progress.earnedBadgeIds.toSet();
      for (var i = 0; i < session.questions.length; i++) {
        final q = session.question;
        expect(session.index, i);
        if (q.itemArtwork.isNotEmpty || q.imagePath != null) {
          await reach(
            tester,
            q.type == QuizQuestionType.ordering
                ? find.byType(ReorderableDelayedDragStartListener).first
                : find.byType(Image).first,
          );
          expect(find.byType(Image), findsWidgets);
          for (final path in {...q.itemArtwork.values, ?q.imagePath}) {
            final bytes = await tester.runAsync(() => rootBundle.load(path));
            expect(bytes?.lengthInBytes, greaterThan(0));
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 600)),
          );
          await tester.pump();
          // The cover is also an Image; wait for all visible answer artwork,
          // not merely the first decoded image, before recording evidence.
          if (q.itemArtwork.isNotEmpty) {
            for (var attempt = 0; attempt < 50; attempt++) {
              final decoded = tester
                  .widgetList<RawImage>(find.byType(RawImage))
                  .where((image) => image.image != null)
                  .length;
              if (decoded >= q.itemArtwork.length + 1) break;
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 100)),
              );
              await tester.pump(const Duration(milliseconds: 100));
            }
          }
          await atTop(tester);
        }
        switch (q.id) {
          case '${id}_09c_hymn_picture':
            await snap(tester, boundary, 'replays/picture/00-before');
            await tapVisible(tester, key('answer_manatunga'));
            await snap(tester, boundary, 'replays/picture/01-selected');
          case '${id}_09c_namamala':
            await snap(
              tester,
              boundary,
              'screenshots/03-en-360-light-multiple-choice',
            );
            await tapVisible(tester, key('answer_kalidasa'));
          case '${id}_09c_pardon':
            await snap(
              tester,
              boundary,
              'screenshots/04-en-360-light-true-false',
            );
            await tapVisible(tester, key('answer_true'));
          case '${id}_09c_pairs':
            await snap(tester, boundary, 'replays/matching/00-before');
            var pair = 0;
            for (final entry in q.correctPairs.entries) {
              await tapVisible(tester, key('answer_${entry.key}'));
              if (pair == 0) {
                await snap(
                  tester,
                  boundary,
                  'replays/matching/01-source-selected',
                );
              }
              await tapVisible(tester, key('answer_right_${entry.value}'));
              if (pair == 0) {
                await reach(tester, key('answer_${entry.key}'));
                await snap(tester, boundary, 'replays/matching/02-first-pair');
              }
              pair++;
            }
            await atTop(tester);
            await snap(tester, boundary, 'replays/matching/03-completed');
          case '${id}_09c_timeline':
            await snap(tester, boundary, 'replays/ordering/00-shuffled');
            final beforeDrag = [...session.answer.ids];
            final handles = find.byType(ReorderableDelayedDragStartListener);
            expect(handles.first.hitTestable(), findsOneWidget);
            final firstHandle = tester.getCenter(handles.at(0));
            final secondHandle = tester.getCenter(handles.at(1));
            final drag = await tester.startGesture(firstHandle);
            await tester.pump(const Duration(milliseconds: 600));
            await drag.moveBy(const Offset(0, 25));
            await tester.pump(const Duration(milliseconds: 120));
            // Move the dragged card into the lower half of the next slot.
            await drag.moveTo(Offset.lerp(firstHandle, secondHandle, .76)!);
            await tester.pump(const Duration(milliseconds: 180));
            await snap(tester, boundary, 'replays/ordering/00b-dragged-card');
            await drag.up();
            await tester.pumpAndSettle();
            expect(session.answer.ids, isNot(beforeDrag));
            await snap(tester, boundary, 'replays/ordering/01-after-drag');
            if (q.accepts(session.answer)) {
              await tapVisible(tester, key('down_${session.answer.ids.first}'));
            }
            for (final event in q.correctIds) {
              final destination = q.correctIds.indexOf(event);
              while (session.answer.ids.indexOf(event) > destination) {
                await tapVisible(tester, key('up_$event'));
              }
            }
            await atTop(tester);
            await snap(
              tester,
              boundary,
              'replays/ordering/02-ordered-with-arrows',
            );
          default:
            for (final id in q.correctIds) {
              await tapVisible(tester, key('answer_$id'));
            }
        }
        await tapVisible(tester, key('quiz_submit'));
        if (i < 2) {
          await reach(
            tester,
            find.text(i == 0 ? q.correctFeedback : q.incorrectFeedback),
          );
          await snap(
            tester,
            boundary,
            i == 0
                ? 'replays/picture/02-correct-feedback'
                : 'screenshots/05-en-360-light-incorrect-explanation',
          );
        }
        expect(session.submitted, isTrue);
        await tapVisible(tester, key('quiz_next'));
        if (find.byType(LearningGameScreen).evaluate().isNotEmpty) {
          await tester.tap(find.text('Skip and return to the quiz'));
          await tester.pumpAndSettle();
        }
      }
      expect(session.score, 90);
      expect(progress.all.where((p) => p.storyId == id), isEmpty);
      expect(progress.earnedBadgeIds, badges);
      await decodeArtwork(tester);
      await snap(tester, boundary, 'screenshots/06-en-360-light-result');
      await tapVisible(tester, find.text('iq_review'.tr));
      expect(find.byType(QuizReviewScreen), findsOneWidget);
      await snap(tester, boundary, 'screenshots/07-en-360-light-answer-review');
      Get.back<void>();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('iq_retry'.tr));
      expect(session.finished, isFalse);
      expect(session.answers, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final takeQuiz in [true, false]) {
    testWidgets(
      'Hindi Comic Book completion with ${takeQuiz ? 'Take Quiz' : 'Finish'}',
      (tester) async {
        expect(phase09cQuizReview, isTrue);
        await initialize();
        const id = 'danthikumara';
        final boundary = GlobalKey();
        Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
        Get.find<ProgressService>().saveComicPosition(
          id,
          comicPagesForStory(id).length - 1,
        );
        await mount(
          tester,
          boundary,
          ComicReaderScreen(storyId: id),
          language: 'hi',
          width: 390,
          scale: 1.35,
          dark: true,
          peacock: true,
        );
        await decodeArtwork(tester);
        await tester.tap(find.bySemanticsLabel('take_quiz'.tr));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final dialog = find.byType(ReaderCompletion);
        expect(dialog, findsOneWidget);
        if (takeQuiz) {
          await snap(
            tester,
            boundary,
            'screenshots/08-hi-390-dark-comic-completion',
          );
        }
        await tester.tap(
          find.descendant(
            of: dialog,
            matching: find.text(
              (takeQuiz ? 'take_quiz' : 'reader_completion_return').tr,
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (takeQuiz) {
          await tester.tap(key('quiz_start'));
        } else {
          await tester.pump(const Duration(seconds: 2));
        }
        await tester.pumpAndSettle();
        if (takeQuiz) {
          final quiz = tester.widget<InteractiveQuizScreen>(
            find.byType(InteractiveQuizScreen),
          );
          expect((quiz.storyId, quiz.variant), (id, QuizVariant.comic));
          await decodeArtwork(tester);
          await snap(tester, boundary, 'screenshots/09-hi-390-dark-picture');
        } else {
          expect(find.byType(ReaderCompletion), findsNothing);
          expect(find.byType(InteractiveQuizScreen), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final config in [('kn', 320, true, 2.3), ('hi', 430, false, 2.0)]) {
    testWidgets(
      '${config.$1} ${config.$2}dp large text and static reduced motion',
      (tester) async {
        await initialize();
        const id = 'maharakshasa_vidyadhara';
        final boundary = GlobalKey();
        await mount(
          tester,
          boundary,
          const InteractiveQuizScreen(storyId: id, variant: QuizVariant.comic),
          language: config.$1,
          width: config.$2,
          dark: config.$3,
          scale: config.$4,
          reduced: true,
        );
        final session = currentSession(tester);
        final q = session.question;
        final switcher = tester.widget<AnimatedSwitcher>(
          find
              .ancestor(of: key(q.id), matching: find.byType(AnimatedSwitcher))
              .first,
        );
        expect(switcher.duration, Duration.zero);
        await snap(
          tester,
          boundary,
          'screenshots/10-${config.$1}-${config.$2}-large-question',
        );
        final answer = key('answer_${q.correctIds.single}');
        await reach(tester, answer);
        await decodeArtwork(tester);
        expect(answer.hitTestable(), findsOneWidget);
        await snap(
          tester,
          boundary,
          'screenshots/11-${config.$1}-${config.$2}-large-answer',
        );
        await tapVisible(tester, answer);
        await tapVisible(tester, key('quiz_submit'));
        await reach(tester, find.text(q.correctFeedback));
        await snap(
          tester,
          boundary,
          'screenshots/12-${config.$1}-${config.$2}-large-feedback',
        );
        expect(session.score, 10);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'approved pending result retires after a round-trip child switch',
    (tester) async {
      await initialize();
      installQuizFixture();
      final profiles = Get.find<ProfileService>();
      final original = profiles.activeProfileId.value;
      final second = await profiles.createProfile(
        name: 'Review Child',
        avatarId: 'lotus',
      );
      await profiles.switchProfile(original);
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        const InteractiveQuizScreen(
          storyId: fixtureQuizStory,
          variant: QuizVariant.story,
        ),
      );
      final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
      readyToFinish(tester);
      await profiles.switchProfile(second!.id);
      await profiles.switchProfile(original);
      state.next();
      await tester.pumpAndSettle();
      expect(find.byType(QuizProfileChanged), findsOneWidget);
      expect(Get.find<ProgressService>().all, isEmpty);
    },
  );

  testWidgets('sign-out invalidates an approved final answer before saving', (
    tester,
  ) async {
    await initialize();
    installQuizFixture();
    final backend = FakeAuthBackend()
      ..initialAccount = const ParentAccount(uid: 'phase-09c-test-parent');
    final auth = await Get.putAsync(() => AuthService(backend: backend).init());
    backend.resolve();
    expect(auth.account.value?.uid, 'phase-09c-test-parent');
    await mount(
      tester,
      GlobalKey(),
      const InteractiveQuizScreen(
        storyId: fixtureQuizStory,
        variant: QuizVariant.story,
      ),
    );
    final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
    final session = readyToFinish(tester);
    await auth.signOut();
    await auth.continueAsGuest();
    expect(auth.account.value, isNull);
    expect(auth.guest.value, isTrue);
    state.next();
    await tester.pumpAndSettle();
    expect(find.byType(QuizProfileChanged), findsOneWidget);
    expect(session.finished, isFalse);
    expect(Get.find<ProgressService>().all, isEmpty);
  });

  testWidgets(
    'paused or obscured route cannot commit, resumed active route commits once',
    (tester) async {
      await initialize();
      installQuizFixture();
      final progress = Get.find<ProgressService>();
      await mount(
        tester,
        GlobalKey(),
        const InteractiveQuizScreen(
          storyId: fixtureQuizStory,
          variant: QuizVariant.comic,
        ),
      );
      final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
      final session = readyToFinish(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      state.next();
      expect(progress.all, isEmpty);
      expect(session.finished, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      Get.to<void>(() => const Scaffold(body: Text('Route above the quiz')));
      await tester.pumpAndSettle();
      state.next();
      expect(progress.all, isEmpty);
      Get.back<void>();
      await tester.pumpAndSettle();
      state.next();
      state.next();
      await tester.pumpAndSettle();
      if (phase09cQuizReview) {
        expect(progress.all, isEmpty);
        expect(progress.perfectScoreCount.value, 0);
        expect(session.finished, isTrue);
        return;
      }
      final saved = progress.all.single;
      expect(saved.quizVariants.keys, [
        quizVariantId(fixtureQuizStory, QuizVariant.comic),
      ]);
      expect(saved.score, 100);
      expect(progress.perfectScoreCount.value, 1);
      expect(session.finished, isTrue);
    },
  );
}
