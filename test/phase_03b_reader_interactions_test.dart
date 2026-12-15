import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/reader_completion.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import '../tool/home_all_stories_spring_review_test.dart' show waitAssets;
import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;
import 'comic_text_magnifier_test.dart' show mount, settle, target;

const passage = ValueKey('comic_reading_passage');
const closePassage = ValueKey('comic_reading_close');

class _BadgeNotifications extends LocalNotificationService {
  final alerts = <String>[];

  @override
  Future<void> notifyBadgeUnlocked(String badgeName) async {
    alerts.add(badgeName);
  }
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final (code, speaker, text) in [
    ('kn', 'ಆಸ್ಥಾನದವನು', 'ಎಷ್ಟು ಸುಂದರ ನೃತ್ಯಗಾರ್ತಿ!'),
    ('en', 'Courtier', 'What a graceful dancer!'),
    ('hi', 'दरबारी', 'कितनी सुंदर नर्तकी है!'),
  ]) {
    testWidgets(
      'tap reads the existing $code dialogue and preserves the page',
      (tester) async {
        await mount(tester, code: code, dark: code == 'kn');
        await waitAssets(tester);
        final source = target(ComicTextKind.dialogue);
        await tester.tap(source);
        await settle(tester);
        final panel = find.byKey(passage);
        expect(
          find.descendant(of: panel, matching: find.text(text)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: panel, matching: find.text(speaker)),
          findsOneWidget,
        );
        expect(Get.find<ComicController>().currentPage.value, 1);
        await tester.tap(find.byKey(closePassage));
        await settle(tester);
        expect(panel, findsNothing);
        expect(Get.find<ProgressService>().comicPosition('bahubali'), 1);
      },
    );
  }

  testWidgets(
    'rapid selection replaces text and a page change clears the lens',
    (tester) async {
      await mount(tester, width: 320, textScale: 2, reduced: true);
      await waitAssets(tester);
      final first = target(ComicTextKind.dialogue);
      final second = target(ComicTextKind.caption);
      await tester.tap(first);
      await tester.tap(second);
      await tester.pump();
      final panel = find.byKey(passage);
      final expected = tester.widget<ComicMagnifierTarget>(second);
      expect(
        find.descendant(of: panel, matching: find.text(expected.text)),
        findsOneWidget,
      );
      final bounds = tester.getRect(panel);
      expect(bounds.left, greaterThanOrEqualTo(0));
      expect(bounds.right, lessThanOrEqualTo(320));
      Get.find<ComicController>().jumpToPage(2);
      await tester.pump();
      expect(panel, findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keyboard activation and Escape keep the saved page', (
    tester,
  ) async {
    await mount(tester);
    await waitAssets(tester);
    final gesture = find
        .descendant(
          of: target(ComicTextKind.dialogue),
          matching: find.byType(GestureDetector),
        )
        .first;
    Focus.of(tester.element(gesture)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(find.byKey(passage), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.byKey(passage), findsNothing);
    expect(Get.find<ProgressService>().comicPosition('bahubali'), 1);
  });

  testWidgets('the floating Back control dismisses the lens first', (
    tester,
  ) async {
    await mount(tester);
    await waitAssets(tester);
    await tester.tap(target(ComicTextKind.dialogue));
    await settle(tester);
    final back = find.byKey(const ValueKey('comic_header_back'));
    final press = await tester.startGesture(tester.getCenter(back));
    await tester.pump(const Duration(milliseconds: 60));
    await press.up();
    await settle(tester);
    expect(find.byKey(passage), findsNothing);
    expect(Get.find<ComicController>().currentPage.value, 1);
  });

  testWidgets('one reader finish clears only its own mode and awards once', (
    tester,
  ) async {
    await mount(tester);
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition('bahubali', 3);
    // Pre-earn the original badge to isolate the completion surface.
    progress.earnedBadgeIds.add('first_comic');
    final comic = Get.find<ComicController>();
    comic.jumpToPage(comic.pageCount - 1);
    await settle(tester);
    comic.finishComic();
    comic.finishComic();
    await settle(tester);
    expect(progress.comicsCompleted.value, 1);
    expect(progress.comicPosition('bahubali'), 0);
    expect(progress.readerPosition('bahubali'), 3);
    expect(find.text('You completed this comic.'), findsOneWidget);

    final story = Get.put(ReaderController('bahubali'));
    var callbacks = 0;
    story.onStoryFinished = () => callbacks++;
    story.finishStory();
    story.finishStory();
    expect(callbacks, 1);
    expect(progress.readerPosition('bahubali'), 0);
    expect(progress.comicsCompleted.value, 1);
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'a stale reader cannot finish on a newly active child profile',
    () async {
      await initialize();
      final profiles = Get.find<ProfileService>();
      final progress = Get.find<ProgressService>();
      progress.saveComicPosition('bahubali', 1);
      final original = profiles.activeProfileId.value;
      final reader = Get.put(ComicController('bahubali'));
      final second = await profiles.createProfile(
        name: 'Review child',
        avatarId: 'lotus',
      );
      expect(second, isNotNull);
      progress.saveComicPosition('bahubali', 2);
      reader.finishComic();
      expect(progress.comicPosition('bahubali'), 2);
      expect(progress.comicsCompleted.value, 0);
      await profiles.switchProfile(original);
      expect(progress.comicPosition('bahubali'), 1);
      Get.delete<ComicController>();
    },
  );

  testWidgets('a cancelled overscroll on the last comic page cannot finish', (
    tester,
  ) async {
    await mount(tester, style: ReaderStyle.verticalFlow, page: 13);
    final progress = Get.find<ProgressService>();
    progress.earnedBadgeIds.add('first_comic');
    final area = tester.getRect(find.byType(VerticalFlowView));
    final gesture = await tester.startGesture(area.center);
    await gesture.moveBy(const Offset(0, -38));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -180));
    await tester.pump();
    await gesture.cancel();
    await settle(tester);
    expect(progress.comicsCompleted.value, 0);
    expect(progress.comicPosition('bahubali'), 13);
    expect(find.text('You completed this comic.'), findsNothing);
  });

  testWidgets(
    'the existing first comic badge owns one alert before completion',
    (tester) async {
      await mount(tester, page: 13);
      final notifications =
          Get.put<LocalNotificationService>(_BadgeNotifications())
              as _BadgeNotifications;
      final progress = Get.find<ProgressService>();
      final reader = Get.find<ComicController>();
      reader.finishComic();
      reader.finishComic();
      await settle(tester);
      expect(notifications.alerts, ['First Comic']);
      expect(progress.earnedBadgeIds, contains('first_comic'));
      expect(find.text('You completed this comic.'), findsNothing);
      await tester.tap(find.text('Close'));
      await settle(tester);
      await settle(tester);
      expect(find.text('You completed this comic.'), findsOneWidget);
      expect(notifications.alerts, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      Get.delete<ComicController>();
      final reopened = Get.put(ComicController('bahubali'));
      await tester.pump();
      expect(reopened.initialPage, 0);
      expect(progress.comicsCompleted.value, 1);
      expect(notifications.alerts, hasLength(1));
    },
  );

  for (final disableAnimations in [true, false]) {
    testWidgets('storybook with no quiz can exit immediately with '
        '${disableAnimations ? 'disableAnimations' : 'accessibleNavigation'}', (
      tester,
    ) async {
      final theme = await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('chanakya_muni', 999);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en'),
          theme: theme.themeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: disableAnimations,
              accessibleNavigation: !disableAnimations,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: TextButton(
              onPressed: () =>
                  Get.to(() => StoryReaderScreen(storyId: 'chanakya_muni')),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await settle(tester);
      final reader = Get.find<ReaderController>();
      expect(reader.initialPage, reader.pageCount - 1);
      await tester.tap(
        find.byIcon(Icons.auto_awesome_rounded).hitTestable().last,
      );
      await tester.pump();
      final completion = find.byType(ReaderCompletion);
      expect(completion, findsOneWidget);
      expect(find.text('You completed this story.'), findsOneWidget);
      expect(
        find.descendant(
          of: completion,
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      expect(find.text('Take the Quiz'), findsNothing);
      await tester.tap(find.text('Back to stories'));
      await settle(tester);
      expect(find.text('Open'), findsOneWidget);
      expect(find.byType(QuizIntroScreen), findsNothing);
      expect(progress.readerPosition('chanakya_muni'), 0);
    });
  }
}
