import 'package:flutter/material.dart';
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

/// Regression coverage for the "Take a Break" bug: taking a break used to
/// save the resume position one page past the chapter that was just
/// finished, without ever marking that chapter acknowledged. Since
/// acknowledgement only lives in memory on the controller (recreated fresh
/// every time a reader screen opens), a resumed session landed inside the
/// next chapter having never taken the previous chapter's quiz.
///
/// These drive the controllers directly rather than through the widget
/// tree — `flutter_test`'s `AutomatedTestWidgetsFlutterBinding` currently
/// throws an unrelated `'inTest': is not true` assertion the moment
/// `LanguageService.init()` runs (it calls `Get.updateLocale`, which
/// reassembles the whole app before any widget has been pumped), which
/// blocks every widget test that opens a reader screen. Working at the
/// controller level sidesteps that pre-existing, unrelated infrastructure
/// issue while still exercising the exact code path the bug was in.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    // Must come after reset() — reset() replaces the underlying GetX
    // controller, which discards any testMode set before it.
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    Get.locale = const Locale('en', 'US');
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    await Get.putAsync(() => ParentService().init());
    await Get.putAsync(() => AudioPlayerService().init());
  });

  tearDown(Get.reset);

  test(
    'Story Reader: Take a Break saves the current page, not the next '
    "chapter's — so the quiz gate still re-blocks on resume",
    () async {
      final pageChapters = bahubaliStory().pages
          .map((p) => p.chapter)
          .toList(growable: false);
      final controller = Get.put(ReaderController('bahubali'));
      controller.pageChapters = pageChapters;

      // Find the boundary the same way the real reader does, rather than
      // hard-coding a scene index that content changes could silently stale.
      final lastPageOfChapter1 = List.generate(
        pageChapters.length,
        (i) => i,
      ).firstWhere(controller.isChapterEnd);
      controller.currentPage.value = lastPageOfChapter1;
      controller.onForwardBlocked(lastPageOfChapter1);
      expect(controller.chapterJustCompleted.value, isNotNull);

      controller.takeABreak();

      final saved = Get.find<ProgressService>().readerPosition('bahubali');
      expect(
        saved,
        lastPageOfChapter1,
        reason:
            'must resume on the page the break was taken on, not '
            '${lastPageOfChapter1 + 1} (the next chapter\'s first page)',
      );
      expect(controller.chapterJustCompleted.value, isNull);

      // A reopened reader gets a brand-new controller, exactly like the
      // real app (Get.put(ReaderController(...)) in StoryReaderScreen's
      // constructor) — acknowledgement must not have survived from above.
      Get.delete<ReaderController>();
      final resumed = Get.put(ReaderController('bahubali'));
      resumed.pageChapters = pageChapters;
      expect(
        resumed.initialPage,
        lastPageOfChapter1,
        reason: 'reopening must resume where the break was taken',
      );
      expect(
        resumed.canFlipForwardFrom(lastPageOfChapter1),
        isFalse,
        reason:
            "chapter 1's quiz was never taken — forward must still be "
            'blocked, not silently skipped into chapter 2',
      );
    },
  );

  test(
    'Comic Reader: Take a Break saves the current page, not the next '
    "chapter's — so the quiz gate still re-blocks on resume",
    () async {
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

      controller.takeABreak();

      final saved = Get.find<ProgressService>().comicPosition('bahubali');
      expect(
        saved,
        lastPageOfChapter1,
        reason:
            'must resume on the page the break was taken on, not '
            '${lastPageOfChapter1 + 1} (the next chapter\'s first page)',
      );
      expect(controller.chapterJustCompleted.value, isNull);

      Get.delete<ComicController>();
      final resumed = Get.put(ComicController('bahubali'));
      resumed.pageChapters = pageChapters;
      expect(resumed.initialPage, lastPageOfChapter1);
      expect(
        resumed.canFlipForwardFrom(lastPageOfChapter1),
        isFalse,
        reason:
            "chapter 1's quiz was never taken — forward must still be "
            'blocked, not silently skipped into chapter 2',
      );
    },
  );
}
