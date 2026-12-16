import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/achievement_reveal.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

class BadgeAlerts extends LocalNotificationService {
  final names = <String>[];

  @override
  Future<void> notifyBadgeUnlocked(String badgeName) async =>
      names.add(badgeName);
}

class _HapticDriver implements HapticDriver {
  final signals = <HapticSignal>[];

  @override
  Future<void> play(HapticSignal signal) async => signals.add(signal);
}

Future<void> pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> mount(
  WidgetTester tester,
  Widget Function() home, {
  bool reduced = false,
}) async {
  final appTheme = await initialize();
  Get.locale = const Locale('en');
  await tester.pumpWidget(
    GetMaterialApp(
      theme: appTheme.themeData,
      translations: AppTranslations(),
      locale: const Locale('en'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(accessibleNavigation: reduced),
        child: child!,
      ),
      home: home(),
    ),
  );
  await pumpFrames(tester);
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('concurrent real unlocks queue and each sends one badge alert', (
    tester,
  ) async {
    await mount(tester, () => const Scaffold(body: Text('Reader')));
    final alerts = BadgeAlerts();
    Get.put<LocalNotificationService>(alerts);
    final progress = Get.find<ProgressService>();
    progress.recordComicCompleted();
    progress.recordQuizResult(
      storyId: 'bahubali',
      storyTitle: 'Bahubali',
      score: 40,
      total: 100,
    );
    await pumpFrames(tester);
    expect(find.text('First Comic'), findsOneWidget);
    expect(alerts.names, ['First Comic']);
    await tester.tap(find.text('Close'));
    await pumpFrames(tester);
    await pumpFrames(tester);
    expect(find.text('First Story'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await pumpFrames(tester);
    await pumpFrames(tester);
    expect(alerts.names, ['First Comic', 'First Story']);
    expect(find.byType(Dialog), findsNothing);
    expect(
      progress.earnedBadgeIds,
      containsAll(['first_comic', 'first_story']),
    );
  });

  testWidgets('a delayed classic final answer cannot save into another child', (
    tester,
  ) async {
    await mount(tester, () => QuizScreen(), reduced: true);
    final profiles = Get.find<ProfileService>();
    final progress = Get.find<ProgressService>();
    final original = profiles.activeProfileId.value;
    final quiz = Get.find<QuizController>();
    for (var i = 0; i < 4; i++) {
      quiz.selectAnswer(
        quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
      );
      quiz.advance();
    }
    quiz.selectAnswer(
      quiz.session.itemOrder.indexOf(quiz.session.question.correctIds.single),
    );
    expect(quiz.score.value, 0);
    expect(quiz.session.answers.length, 4);
    await profiles.createProfile(name: 'Second reader', avatarId: 'cat');
    quiz.advance();
    await tester.pump(const Duration(milliseconds: 1150));
    expect(progress.all, isEmpty);
    await profiles.switchProfile(original);
    expect(progress.all, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a child switch closes and drops the outgoing badge presentations',
    (tester) async {
      await mount(
        tester,
        () => const Scaffold(body: Text('Reader')),
        reduced: true,
      );
      final profiles = Get.find<ProfileService>();
      final original = profiles.activeProfileId.value;
      final progress = Get.find<ProgressService>();
      final alerts = BadgeAlerts();
      Get.put<LocalNotificationService>(alerts);
      progress.recordComicCompleted();
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 40,
        total: 100,
      );
      await pumpFrames(tester);
      final badge = find.byType(Dialog);
      expect(badge, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AchievementReveal),
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      await profiles.createProfile(name: 'Another reader', avatarId: 'cat');
      await pumpFrames(tester);
      expect(badge, findsNothing);
      expect(progress.earnedBadgeIds, isNot(contains('first_comic')));
      expect(alerts.names, ['First Comic']);
      await profiles.switchProfile(original);
      await pumpFrames(tester);
      expect(
        progress.earnedBadgeIds,
        containsAll(['first_comic', 'first_story']),
      );
      expect(badge, findsNothing);
    },
  );

  testWidgets(
    'accepted avatar selection is scoped and feedback respects preference',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, () => const MyAvatarScreen(), reduced: true);
      final settings = Get.find<SettingsService>();
      await settings.setAppTouchFeedbackEnabled(true);
      final driver = _HapticDriver();
      Get.put(
        BalnaduHapticService(
          enabled: settings.appTouchFeedbackEnabled,
          driver: driver,
          platform: TargetPlatform.android,
          isWeb: false,
        ),
      );
      final profiles = Get.find<ProfileService>();
      final original = profiles.activeProfileId.value;
      final progress = Get.find<ProgressService>();
      final rabbit = find.byKey(const ValueKey('collection-rabbit'));
      await tester.scrollUntilVisible(
        rabbit,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await pumpFrames(tester);
      await tester.tap(rabbit);
      await tester.tap(rabbit);
      expect(progress.avatarId.value, 'rabbit');
      expect(driver.signals, [HapticSignal.selection]);
      await profiles.createProfile(
        name: 'Second avatar owner',
        avatarId: 'cat',
      );
      await pumpFrames(tester);
      expect(progress.avatarId.value, 'cat');
      await settings.setAppTouchFeedbackEnabled(false);
      await tester.ensureVisible(rabbit);
      await pumpFrames(tester);
      await tester.tap(rabbit);
      expect(progress.avatarId.value, 'rabbit');
      expect(driver.signals, [HapticSignal.selection]);
      final cat = find.byKey(const ValueKey('collection-cat')).last;
      await tester.tap(cat);
      expect(progress.avatarId.value, 'cat');
      await profiles.switchProfile(original);
      await pumpFrames(tester);
      expect(progress.avatarId.value, 'rabbit');
    },
  );
}
