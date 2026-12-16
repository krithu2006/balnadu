import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/widgets/in_app_notification_banner.dart';
import 'package:jain_stories_app/services/in_app_notifications.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount, snap;
import '../color_theme_test.dart' show initialize;
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/data/classic_review.dart';
import 'phase10b_pilot_test.dart' show waitImages;

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });
  testWidgets('Rapid Home Profile Search switches during motion', (t) async {
    await initialize();
    final inbox = Get.put(
      InAppNotifications(
        await SharedPreferences.getInstance(),
        Get.find<ProfileService>(),
      ),
    );
    await mount(t, GlobalKey(), HomeScreen(), width: 390);
    await waitImages(t);
    for (final ms in [60, 140, 350]) {
      if (ms == 140) {
        await inbox.publish(
          inbox.prepare(NoticeKind.badge, 'first_comic')!,
          showBanner: true,
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 45));
        expect(find.byType(LiquidNotificationBanner), findsOneWidget);
      }
      for (final i in [2, 1, 0]) {
        await t.tap(
          i == 1
              ? find.byKey(const ValueKey('nav_search_glass'))
              : find.descendant(
                  of: find.byType(GlassNavCluster),
                  matching: find.text((i == 2 ? 'profile' : 'home').tr),
                ),
        );
        await t.pump();
        await t.pump(Duration(milliseconds: ms));
        expect(Get.find<HomeController>().tabIndex.value, i);
        expect(t.takeException(), isNull);
      }
    }
    await waitImages(t);
  });
  testWidgets('Five neutral selections then score and ordered review', (
    t,
  ) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(t, boundary, QuizScreen(), width: 390, reduced: true);
    final interactive = find
        .byType(InteractiveQuizScreen)
        .evaluate()
        .isNotEmpty;
    final InteractiveQuizSession session = interactive
        ? (t.state(find.byType(InteractiveQuizScreen)) as dynamic).session
        : Get.find<QuizController>().session;
    final order = session.questions.map((q) => q.id).toList();
    expect(order.toSet(), hasLength(5));
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      if (find.byType(RawImage).evaluate().isNotEmpty) await waitImages(t);
      await snap(t, boundary, '10b2/$name');
    }

    for (var i = 0; i < 5; i++) {
      final q = session.question;
      final items = [...session.itemOrder];
      final id = i == 0
          ? items.firstWhere((id) => !q.correctIds.contains(id))
          : q.correctIds.single;
      await tap(
        find.byKey(
          ValueKey(
            interactive ? 'answer_$id' : 'q${i}_option${items.indexOf(id)}',
          ),
        ),
      );
      await t.pump(const Duration(seconds: 2));
      expect(session.index, i);
      expect(session.answer.ids, [id]);
      expect(session.itemOrder, items);
      expect(session.questions.map((q) => q.id), order);
      expect(session.submitted, isFalse);
      expect(find.text(q.incorrectFeedback), findsNothing);
      expect(find.text(q.correctFeedback), findsNothing);
      expect(find.text('iq_review'.tr), findsNothing);
      if (i == 0) await capture('selection');
      await tap(find.byKey(ValueKey(i == 4 ? 'quiz_submit' : 'quiz_next')));
    }
    expect(session.score, 40);
    expect(session.finished, isTrue);
    await capture('score');
    await tap(find.text('iq_review'.tr).first);
    await capture('review');
    final first = session.questions.first;
    expect(find.text(first.question), findsWidgets);
    expect(find.text(first.incorrectFeedback), findsWidgets);
    expect(
      find.text(answerText(first, session.answers[first.id]!)),
      findsWidgets,
    );
    expect(find.text(answerText(first, first.solution)), findsWidgets);
    session.restart();
    expect(session.questions.map((q) => q.id), isNot(orderedEquals(order)));
    expect(session.answers, isEmpty);
    if (!interactive) {
      for (final lang in ['en', 'hi', 'kn']) {
        Get.locale = Locale(lang);
        for (final story in ['bahubali', 'shravanabelagola', 'parshvanath']) {
          final questions = classicQuestions(story, QuizVariant.story);
          expect(questions, hasLength(5));
          for (final q in questions) {
            expect(q.correctFeedback.trim(), isNotEmpty, reason: q.id);
            expect(q.correctFeedback, isNot(contains('parsh_c')));
          }
        }
      }
    }
  });
}
