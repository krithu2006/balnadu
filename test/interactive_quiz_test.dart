import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/data/sukumaraswami_quiz_data.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/models/story_progress.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/comic_panel_view.dart';
import 'color_theme_test.dart' show initialize;

const storyId = 'sukumaraswami';
List<InteractiveQuiz> questions(QuizVariant variant) =>
    interactiveQuizForStory(storyId, variant: variant);
void solve(InteractiveQuizSession session) {
  final q = session.question;
  if (q.type == QuizQuestionType.matching) {
    q.correctPairs.forEach(session.match);
  } else if (q.type == QuizQuestionType.ordering) {
    for (var i = 0; i < q.correctIds.length; i++) {
      session.reorder(session.answer.ids.indexOf(q.correctIds[i]), i);
    }
  } else {
    for (final id in q.correctIds) {
      session.choose(id);
    }
  }
}

Future<void> setup() async {
  await initialize();
  await Get.find<LanguageService>().init();
  Get.find<ProgressService>().earnedBadgeIds.addAll(allBadges.map((b) => b.id));
  Get.addTranslations(AppTranslations().keys);
  Get.locale = LanguageService.english;
}

Widget app(Widget child, Locale locale, {bool dark = false}) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: LanguageService.english,
  theme: AppTheme.forLocale(locale, dark ? AppPalette.dark : AppPalette.light),
  home: child,
);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  final outer = find.byType(Scrollable).first;
  if (finder.evaluate().isEmpty) {
    tester.state<ScrollableState>(outer).position.jumpTo(0);
    await tester.pump();
  }
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: outer,
      maxScrolls: 60,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('approved fixture retains all twenty exact finalized records', () {
    expect(
      sukumaraswamiQuizData,
      jsonDecode(
        File('test/fixtures/sukumaraswami_quizzes.json').readAsStringSync(),
      ),
    );
    final story = questions(QuizVariant.story),
        comic = questions(QuizVariant.comic);
    expect(story, hasLength(10));
    expect(comic, hasLength(10));
    expect(
      story
          .map((q) => q.id)
          .toSet()
          .intersection(comic.map((q) => q.id).toSet()),
      isEmpty,
    );
    expect(
      story
          .map((q) => q.question)
          .toSet()
          .intersection(comic.map((q) => q.question).toSet()),
      isEmpty,
    );
    expect(
      [...story, ...comic].map((q) => q.type).toSet(),
      QuizQuestionType.values.toSet(),
    );
  });

  for (final language in ['en', 'kn', 'hi']) {
    test('$language complete question, answer, hint and feedback content', () {
      Get.addTranslations(AppTranslations().keys);
      Get.locale = Locale(language);
      for (final variant in QuizVariant.values) {
        for (final q in questions(variant)) {
          final raw = sukumaraswamiQuizData.firstWhere((r) => r['id'] == q.id);
          expect(
            q.question,
            (raw['question'] as Map? ?? raw['statement'] as Map)[language],
          );
          expect(q.hint, (raw['hint'] as Map)[language]);
          expect(q.correctFeedback, (raw['correctFeedback'] as Map)[language]);
          expect(
            q.incorrectFeedback,
            (raw['incorrectFeedback'] as Map)[language],
          );
          expect(
            [
              q.question,
              q.hint,
              q.correctFeedback,
              q.incorrectFeedback,
              ...q.items.values,
              ...q.rightItems.values,
            ].every((s) => s.isNotEmpty),
            isTrue,
          );
          expect(q.accepts(q.solution), isTrue);
          expect(q.items.keys.toSet().containsAll(q.correctIds), isTrue);
          expect(q.items.keys.toSet().containsAll(q.correctPairs.keys), isTrue);
          expect(
            q.rightItems.keys.toSet().containsAll(q.correctPairs.values),
            isTrue,
          );
        }
      }
    });
  }

  for (final variant in QuizVariant.values) {
    for (var index = 0; index < 10; index++) {
      test(
        '${variant.name} question ${index + 1}: edit, hint, submit, lock, advance',
        () {
          final q = questions(variant)[index];
          final session = InteractiveQuizSession([
            q,
            questions(variant)[(index + 1) % 10],
          ]);
          expect(session.hintVisible, isFalse);
          session.revealHint();
          expect(session.submitted, isFalse);
          expect(session.score, 0);
          if (q.type == QuizQuestionType.matching) {
            session.match(q.items.keys.first, q.rightItems.keys.first);
            session.match(q.items.keys.first, q.rightItems.keys.last);
            expect(
              session.answer.pairs[q.items.keys.first],
              q.rightItems.keys.last,
            );
          } else if (q.type == QuizQuestionType.ordering) {
            final before = session.answer.ids;
            session.reorder(0, 1);
            expect(session.answer.ids, isNot(before));
          } else {
            session.choose(q.items.keys.last);
            session.choose(q.items.keys.first);
            if (q.type == QuizQuestionType.multiSelect) {
              expect(session.answer.ids, hasLength(2));
              for (final id in [...session.answer.ids]) {
                session.choose(id);
              }
            } else {
              expect(session.answer.ids, [q.items.keys.first]);
            }
          }
          solve(session);
          expect(session.score, 0);
          session.submit();
          session.submit();
          expect(session.score, 10);
          final answer = session.answer.toJson();
          session.choose(q.items.keys.last);
          session.reorder(0, 1);
          session.match(q.items.keys.first, 'A');
          expect(session.answer.toJson(), answer);
          session.next();
          session.next();
          expect(session.index, 1);
          expect(session.hintVisible, isFalse);
          expect(session.submitted, isFalse);
          session.dispose();
        },
      );
    }
  }

  test('wrong sets, orders and pairs are not partially scored', () {
    for (final variant in QuizVariant.values) {
      for (final q in questions(variant)) {
        expect(q.accepts(QuizAnswer()), isFalse);
        if (q.type == QuizQuestionType.multiSelect) {
          expect(q.accepts(QuizAnswer(ids: q.items.keys.toList())), isFalse);
        }
        if (q.type == QuizQuestionType.ordering) {
          expect(
            q.accepts(QuizAnswer(ids: q.correctIds.reversed.toList())),
            isFalse,
          );
        }
        if (q.type == QuizQuestionType.matching) {
          expect(
            q.accepts(
              QuizAnswer(pairs: {q.items.keys.first: q.rightItems.keys.first}),
            ),
            isFalse,
          );
        }
      }
    }
  });

  test(
    'variants preserve history, max best contribution and one perfect completion',
    () async {
      await setup();
      final p = Get.find<ProgressService>();
      void save(QuizVariant v, int score) => p.recordQuizResult(
        storyId: storyId,
        storyTitle: 'Sukumara Swami',
        score: score,
        total: 100,
        quizId: quizVariantId(storyId, v),
        answers: {questions(v).first.id: questions(v).first.solution},
      );
      save(QuizVariant.story, 70);
      save(QuizVariant.comic, 90);
      expect(p.totalPoints, 90);
      expect(p.storiesCompleted, 1);
      save(QuizVariant.story, 30);
      expect(p.totalPoints, 90);
      var variants = p.all.single.quizVariants;
      expect(
        variants[quizVariantId(storyId, QuizVariant.story)]!.latestScore,
        30,
      );
      expect(
        variants[quizVariantId(storyId, QuizVariant.story)]!.bestScore,
        70,
      );
      expect(
        variants[quizVariantId(storyId, QuizVariant.comic)]!.latestScore,
        90,
      );
      save(QuizVariant.story, 100);
      expect(p.totalPoints, 100);
      for (var i = 0; i < 5; i++) {
        save(QuizVariant.comic, 100);
        save(QuizVariant.story, 0);
      }
      expect(p.totalPoints, 100);
      expect(p.perfectScoreCount.value, 1);
      expect(p.storiesCompleted, 1);
      final reloaded = await ProgressService().init();
      expect(reloaded.all.single.toJson(), p.all.single.toJson());
      reloaded.onClose();
    },
  );

  test(
    'variant backup/restore/reset round trip and old schema remains readable',
    () async {
      await setup();
      final p = Get.find<ProgressService>();
      for (final v in QuizVariant.values) {
        p.recordQuizResult(
          storyId: storyId,
          storyTitle: 'Sukumara Swami',
          score: v == QuizVariant.story ? 70 : 90,
          total: 100,
          quizId: quizVariantId(storyId, v),
          answers: {for (final q in questions(v)) q.id: q.solution},
        );
      }
      p.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 50,
        total: 100,
      );
      final backup = BackupService().createBackup();
      final before = p.all.map((r) => r.toJson()).toList();
      final encoded = jsonEncode(backup);
      expect(encoded, isNot(contains('security')));
      expect(encoded, isNot(contains('pinHash')));
      final validated = BackupService.decodeAndValidate(encoded);
      await p.resetProgress();
      expect(p.all, isEmpty);
      expect(p.totalPoints, 0);
      await BackupService().restore(validated);
      expect(p.all.map((r) => r.toJson()).toList(), before);
      expect(p.totalPoints, 140);
      await p.resetProgress();
      final reloaded = await ProgressService().init();
      expect(reloaded.all, isEmpty);
      reloaded.onClose();
      final old = StoryProgress(
        storyId: 'bahubali',
        storyTitle: 'Old',
        score: 7,
        total: 10,
        stars: 2,
        completedAt: DateTime.utc(2020),
      );
      expect(StoryProgress.fromJson(old.toJson()).quizVariants, isEmpty);
    },
  );

  test('legacy quizzes still contain ten ordinary MCQs', () {
    for (final id in ['bahubali', 'shravanabelagola', 'parshvanath']) {
      final quiz = quizForStory(id);
      expect(quiz, hasLength(10));
      expect(quiz.whereType<InteractiveQuiz>(), isEmpty);
      for (final q in quiz) {
        expect(q.isCorrect(q.correctOptionIndex), isTrue);
      }
    }
  });

  for (final locale in LanguageService.supported) {
    for (final variant in QuizVariant.values) {
      testWidgets(
        '${locale.languageCode} ${variant.name} full small-phone quiz, review and retry',
        (tester) async {
          await setup();
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 640);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          await tester.pumpWidget(
            app(
              QuizScreen(storyId: storyId, variant: variant),
              locale,
              dark: variant == QuizVariant.comic,
            ),
          );
          await tester.pumpAndSettle();
          final qs = questions(variant);
          for (var index = 0; index < qs.length; index++) {
            final q = qs[index];
            tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position
                .jumpTo(0);
            await tester.pump();
            expect(find.text(q.question), findsOneWidget);
            expect(
              find.text(
                'iq_progress'.trParams({
                  'current': '${index + 1}',
                  'total': '10',
                }),
              ),
              findsOneWidget,
            );
            expect(find.text(q.hint), findsNothing);
            if (q.imagePath != null) {
              expect(
                tester
                    .widget<ComicPanelView>(find.byType(ComicPanelView))
                    .asset,
                q.imagePath,
              );
            }
            if (q.type == QuizQuestionType.ordering) {
              final order = q.items.keys.toList();
              for (var target = 0; target < q.correctIds.length; target++) {
                final id = q.correctIds[target];
                while (order.indexOf(id) > target) {
                  final from = order.indexOf(id);
                  order.insert(from - 1, order.removeAt(from));
                  await tapVisible(tester, find.byKey(ValueKey('up_$id')));
                }
              }
            } else if (q.type == QuizQuestionType.matching) {
              for (final pair in q.correctPairs.entries) {
                await tapVisible(
                  tester,
                  find.byKey(ValueKey('answer_${pair.key}')),
                );
                await tapVisible(
                  tester,
                  find.byKey(ValueKey('answer_right_${pair.value}')),
                );
              }
            } else {
              for (final id in q.correctIds) {
                await tapVisible(tester, find.byKey(ValueKey('answer_$id')));
              }
            }
            await tapVisible(tester, find.byKey(const ValueKey('quiz_hint')));
            expect(find.text(q.hint), findsOneWidget);
            expect(find.text(q.correctFeedback), findsNothing);
            await tapVisible(tester, find.byKey(const ValueKey('quiz_submit')));
            expect(find.text(q.correctFeedback), findsOneWidget);
            await tapVisible(tester, find.byKey(const ValueKey('quiz_next')));
            expect(tester.takeException(), isNull);
          }
          final p = Get.find<ProgressService>();
          expect(p.totalPoints, 100);
          expect(find.text('10 / 10'), findsOneWidget);
          await tapVisible(tester, find.text('iq_review'.tr));
          expect(find.byType(QuizReviewScreen), findsOneWidget);
          expect(find.text('iq_yours'.tr), findsWidgets);
          expect(p.totalPoints, 100);
          Get.back();
          await tester.pumpAndSettle();
          expect(p.totalPoints, 100);
          await tapVisible(tester, find.text('iq_retry'.tr));
          expect(find.text(qs.first.question), findsOneWidget);
          expect(p.totalPoints, 100);
          expect(find.text(qs.first.hint), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets('profile reading history reopens persisted variant reviews', (
    tester,
  ) async {
    await setup();
    final p = Get.find<ProgressService>();
    for (final variant in QuizVariant.values) {
      p.recordQuizResult(
        storyId: storyId,
        storyTitle: 'Sukumara Swami',
        score: variant == QuizVariant.story ? 70 : 90,
        total: 100,
        quizId: quizVariantId(storyId, variant),
        answers: {
          questions(variant).first.id: questions(variant).first.solution,
        },
      );
    }
    await tester.pumpWidget(app(const Scaffold(body: ProfileTab()), LanguageService.english));
    await tester.pump(const Duration(milliseconds: 500));
    await tapVisible(tester, find.text('profile_history_title'.tr));
    for (final variant in QuizVariant.values) {
      expect(find.text('iq_${variant.name}'.tr), findsOneWidget);
      expect(
        find.text(
          'iq_latest_best'.trParams({
            'latest': variant == QuizVariant.story ? '70' : '90',
            'best': variant == QuizVariant.story ? '70' : '90',
          }),
        ),
        findsOneWidget,
      );
    }
    await tapVisible(tester, find.text('iq_review'.tr).first);
    expect(find.byType(QuizReviewScreen), findsOneWidget);
    expect(
      find.text(questions(QuizVariant.story).first.question),
      findsOneWidget,
    );
    expect(p.totalPoints, 90);
    Get.back();
    await tester.pump(const Duration(milliseconds: 500));
    expect(p.totalPoints, 90);
  });

  testWidgets('intro tap and timer open only one interactive quiz', (
    tester,
  ) async {
    await setup();
    await tester.pumpWidget(
      app(
        const QuizIntroScreen(storyId: storyId, variant: QuizVariant.comic),
        LanguageService.english,
      ),
    );
    await tester.tap(find.text('iq_comic'.tr));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(InteractiveQuizScreen), findsOneWidget);
    expect(
      tester
          .widget<InteractiveQuizScreen>(find.byType(InteractiveQuizScreen))
          .variant,
      QuizVariant.comic,
    );
  });

  for (final destination in ['story', 'comic', 'home']) {
    testWidgets('result returns to $destination', (tester) async {
      await setup();
      final variant = destination == 'comic'
          ? QuizVariant.comic
          : QuizVariant.story;
      await tester.pumpWidget(
        app(
          InteractiveQuizScreen(storyId: storyId, variant: variant),
          LanguageService.english,
        ),
      );
      await tester.pumpAndSettle();
      // Complete through the shared session, then let the final Next perform the
      // screen's single persistence write. Other tests exercise each UI control.
      final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
      final session = state.session as InteractiveQuizSession;
      for (var i = 0; i < 10; i++) {
        solve(session);
        session.submit();
        if (i < 9) session.next();
      }
      state.next();
      await tester.pumpAndSettle();
      if (destination == 'comic') {
        await tester.ensureVisible(find.text('iq_back_comic'.tr));
        await tester.tap(find.text('iq_back_comic'.tr));
      } else {
        await tapVisible(
          tester,
          find.text(
            destination == 'home'
                ? 'back_to_home'.tr
                : 'iq_back_$destination'.tr,
          ),
        );
      }
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byType(switch (destination) {
          'story' => BahubaliDetailScreen,
          'comic' => ComicReaderScreen,
          _ => HomeScreen,
        }),
        findsOneWidget,
      );
      expect(Get.find<ProgressService>().totalPoints, 100);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
