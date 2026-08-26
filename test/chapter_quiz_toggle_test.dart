import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

/// Coverage for making the chapter quiz an opt-in parent control instead of
/// a mandatory step of every chapter.
///
/// Drives the reader controllers directly rather than through the widget
/// tree — the same detour take_a_break_fix_test.dart uses, and for the same
/// reason: `flutter_test`'s `AutomatedTestWidgetsFlutterBinding` throws an
/// unrelated `'inTest': is not true` assertion the moment
/// `LanguageService.init()` runs, which blocks every widget test that opens
/// a reader screen.
///
/// The one case that needs the quiz screen to actually mount — proving it
/// still works when a parent turns the toggle back on — lives in
/// chapter_quiz_toggle_widget_test.dart instead, in its own file: mixing a
/// `testWidgets` into this file let leftover scheduler callbacks from the
/// plain `test()`s above it (each puts a controller but never pumps a frame
/// for it) all fire at once on the first frame the `testWidgets` *did* pump,
/// each reaching for a service `tearDown` had already torn down.
Future<void> _initServices() async {
  SharedPreferences.setMockInitialValues({});
  Get.reset();
  Get.testMode = true;
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => ParentService().init());
  await Get.putAsync(() => AudioPlayerService().init());
}

void main() {
  tearDown(Get.reset);

  test(
    'chapter quizzes are off by default: Story Reader',
    () async {
      await _initServices();
      final parent = Get.find<ParentService>();
      expect(
        parent.chapterQuizzesEnabled.value,
        isFalse,
        reason: 'the toggle must default to off',
      );

      final pageChapters = bahubaliStory().pages
          .map((p) => p.chapter)
          .toList(growable: false);
      final controller = Get.put(ReaderController('bahubali'));
      controller.pageChapters = pageChapters;

      final lastPageOfChapter1 = List.generate(
        pageChapters.length,
        (i) => i,
      ).firstWhere(controller.isChapterEnd);
      controller.currentPage.value = lastPageOfChapter1;
      controller.onForwardBlocked(lastPageOfChapter1);
      expect(controller.chapterJustCompleted.value, isNotNull);

      // With the toggle off, "Continue" must go straight through — no quiz
      // screen to wait on, so the chapter is acknowledged immediately.
      controller.continueAfterChapter();
      expect(
        controller.chapterJustCompleted.value,
        isNull,
        reason: 'no quiz screen was opened, so nothing is left pending',
      );
      expect(
        controller.canFlipForwardFrom(lastPageOfChapter1),
        isTrue,
        reason: 'the chapter was acknowledged, so forward is unblocked',
      );
      expect(
        controller.currentPage.value,
        lastPageOfChapter1,
        reason:
            'continueAfterChapter only acknowledges — advancing the page '
            'is still the flip controller\'s job',
      );
    },
  );

  test('chapter quizzes are off by default: Comic Reader', () async {
    await _initServices();
    expect(Get.find<ParentService>().chapterQuizzesEnabled.value, isFalse);

    final pageChapters = bahubaliStoryComicPages()
        .map((p) => p.chapter)
        .toList(growable: false);
    final controller = Get.put(ComicController('bahubali'));
    controller.pageChapters = pageChapters;

    final lastPageOfChapter1 = List.generate(
      pageChapters.length,
      (i) => i,
    ).firstWhere(controller.isChapterEnd);
    controller.currentPage.value = lastPageOfChapter1;
    controller.onForwardBlocked(lastPageOfChapter1);
    expect(controller.chapterJustCompleted.value, isNotNull);

    controller.continueAfterChapter();
    expect(controller.chapterJustCompleted.value, isNull);
    expect(controller.canFlipForwardFrom(lastPageOfChapter1), isTrue);
  });

  test(
    'the toggle is read fresh on every "Continue" tap, so flipping it off '
    'mid-session immediately stops gating the next chapter, with no crash',
    () async {
      await _initServices();
      final parent = Get.find<ParentService>();

      final pageChapters = bahubaliStory().pages
          .map((p) => p.chapter)
          .toList(growable: false);
      final controller = Get.put(ReaderController('bahubali'));
      controller.pageChapters = pageChapters;

      final boundaries = List.generate(
        pageChapters.length,
        (i) => i,
      ).where(controller.isChapterEnd).toList();
      final endOfChapter1 = boundaries[0];
      final endOfChapter2 = boundaries[1];

      // On: chapter 1 is *not* acknowledged by continueAfterChapter alone —
      // that now waits on the quiz screen's own onFinished callback, exactly
      // as it did before this toggle existed.
      await parent.setChapterQuizzesEnabled(true);
      controller.currentPage.value = endOfChapter1;
      controller.onForwardBlocked(endOfChapter1);
      controller.continueAfterChapter();
      expect(
        controller.chapterJustCompleted.value,
        isNotNull,
        reason: 'quiz on: acknowledgement waits for the quiz to finish',
      );

      // A parent flips the toggle off while chapter 1's card is still
      // showing. Tapping Continue again must not crash, and must fall back
      // to acknowledging immediately rather than staying stuck waiting on a
      // quiz that will no longer appear.
      await parent.setChapterQuizzesEnabled(false);
      expect(() => controller.continueAfterChapter(), returnsNormally);
      expect(controller.chapterJustCompleted.value, isNull);
      expect(controller.canFlipForwardFrom(endOfChapter1), isTrue);

      // Off, for a fresh chapter this time (2): must skip the gate cleanly,
      // the same as if the toggle had been off from the very start.
      controller.currentPage.value = endOfChapter2;
      controller.onForwardBlocked(endOfChapter2);
      expect(controller.chapterJustCompleted.value, isNotNull);
      controller.continueAfterChapter();
      expect(
        controller.chapterJustCompleted.value,
        isNull,
        reason: 'quiz off: chapter 2 must not wait on anything',
      );
      expect(controller.canFlipForwardFrom(endOfChapter2), isTrue);
    },
  );
}
