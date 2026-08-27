import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/chapter_complete_toast.dart';

/// Covers the chapter transition after the blocking "Chapter Complete" card
/// was replaced by a non-blocking toast plus auto-continue.
///
/// Drives the reader controllers directly rather than through the widget
/// tree: `flutter_test`'s `AutomatedTestWidgetsFlutterBinding` throws an
/// unrelated `'inTest': is not true` assertion the moment
/// `LanguageService.init()` runs, which blocks every widget test that opens
/// a reader screen (the whole of story_reader_flip_test.dart fails on it,
/// before and after this change). Working at the controller level sidesteps
/// that pre-existing infrastructure issue while still exercising the exact
/// code the transition lives in.
Future<void> _initServices() async {
  SharedPreferences.setMockInitialValues({});
  Get.reset();
  Get.testMode = true;
  await Get.putAsync(() => ProfileService().init());
  Get.locale = const Locale('en', 'US');
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => AudioPlayerService().init());
}

List<int> _bahubaliChapters() =>
    bahubaliStory().pages.map((p) => p.chapter).toList(growable: false);

/// Indices where the chapter changes on the next page, found the same way
/// the reader does rather than hard-coded against content that can shift.
List<int> _boundaries(List<int> chapters) => [
  for (var i = 0; i < chapters.length - 1; i++)
    if (chapters[i] != chapters[i + 1]) i,
];

void main() {
  tearDown(Get.reset);

  test('crossing a chapter boundary announces the chapter just finished', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1;
    expect(controller.chapterCompleteToast.value, isNull);

    // The page turn itself is what fires the announcement — there is no
    // gate to clear first, and the reader is already on the next chapter.
    controller.onPageChanged(endOfChapter1 + 1);

    expect(
      controller.chapterCompleteToast.value,
      chapters[endOfChapter1],
      reason: 'names the chapter left behind, not the one just entered',
    );
    expect(controller.currentPage.value, endOfChapter1 + 1);
  });

  test('the toast clears itself with no interaction', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1;
    controller.onPageChanged(endOfChapter1 + 1);
    expect(controller.chapterCompleteToast.value, isNotNull);

    await Future<void>.delayed(
      ChapterCompleteToast.visibleDuration + const Duration(milliseconds: 250),
    );
    expect(controller.chapterCompleteToast.value, isNull);
  });

  test('turning pages inside a chapter announces nothing', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    // Chapter 1 spans more than one scene, so this stays inside it.
    expect(chapters[0], chapters[1]);
    controller.currentPage.value = 0;
    controller.onPageChanged(1);
    expect(controller.chapterCompleteToast.value, isNull);
  });

  test('reading backwards over a boundary announces nothing', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1 + 1;
    controller.onPageChanged(endOfChapter1);
    expect(
      controller.chapterCompleteToast.value,
      isNull,
      reason: 'going back to re-read is not finishing a chapter',
    );
  });

  test('re-crossing the same boundary does not re-announce', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1;
    controller.onPageChanged(endOfChapter1 + 1);
    expect(controller.chapterCompleteToast.value, isNotNull);
    controller.chapterCompleteToast.value = null;

    // Flip back, then forward across the same boundary again.
    controller.onPageChanged(endOfChapter1);
    controller.onPageChanged(endOfChapter1 + 1);
    expect(controller.chapterCompleteToast.value, isNull);
  });

  test(
    'finishing the story goes to the quiz without a lingering toast',
    () async {
      await _initServices();
      final chapters = _bahubaliChapters();
      final controller = Get.put(ReaderController('bahubali'));
      controller.pageChapters = chapters;

      var finished = 0;
      controller.onStoryFinished = () => finished++;

      // Land on the last scene the way a reader would, having just been
      // told the previous chapter ended.
      final lastBoundary = _boundaries(chapters).last;
      controller.currentPage.value = lastBoundary;
      controller.onPageChanged(lastBoundary + 1);
      expect(controller.chapterCompleteToast.value, isNotNull);

      controller.finishStory();

      expect(finished, 1, reason: 'hands off to the final quiz');
      expect(
        controller.chapterCompleteToast.value,
        isNull,
        reason: 'no toast should follow the reader into the quiz',
      );
      expect(
        Get.find<ProgressService>().hasResumePoint('bahubali'),
        isFalse,
        reason: 'a finished story stops offering a resume point',
      );
    },
  );

  test('leaving mid-transition keeps the reading position', () async {
    await _initServices();
    final chapters = _bahubaliChapters();
    final controller = Get.put(ReaderController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1;
    controller.onPageChanged(endOfChapter1 + 1);
    expect(controller.chapterCompleteToast.value, isNotNull);

    // Backing out while the toast is still up (what the back button does)
    // must not cost the page just reached.
    expect(
      Get.find<ProgressService>().readerPosition('bahubali'),
      endOfChapter1 + 1,
    );

    Get.delete<ReaderController>();
    final resumed = Get.put(ReaderController('bahubali'));
    resumed.pageChapters = chapters;
    expect(resumed.initialPage, endOfChapter1 + 1);
  });

  test('the removed chapter-quiz badge is gone from the catalog', () {
    expect(
      allBadges.map((b) => b.id),
      isNot(contains('chapter_champion')),
      reason: 'the badge cannot be earned once chapter quizzes are gone',
    );
    expect(allBadges, hasLength(12));
    expect(
      allBadges.map((b) => b.id).toSet(),
      hasLength(allBadges.length),
      reason: 'ids stay unique',
    );
  });

  test('the final story quizzes are untouched by the removal', () {
    Get.locale = const Locale('en', 'US');
    Get.addTranslations(AppTranslations().keys);
    for (final storyId in ['bahubali', 'shravanabelagola', 'parshvanath']) {
      final quiz = quizForStory(storyId);
      expect(quiz, hasLength(10), reason: '$storyId final quiz');
      expect(quiz.every((q) => q.options.length == 4), isTrue);
      expect(
        quiz.every((q) => !q.question.startsWith('quiz_q')),
        isTrue,
        reason: '$storyId questions still resolve through translations',
      );
    }
  });

  test('the Comic Reader announces chapters the same way', () async {
    await _initServices();
    final chapters = bahubaliStoryComicPages()
        .map((p) => p.chapter)
        .toList(growable: false);
    final controller = Get.put(ComicController('bahubali'));
    controller.pageChapters = chapters;

    final endOfChapter1 = _boundaries(chapters).first;
    controller.currentPage.value = endOfChapter1;
    controller.onPageChanged(endOfChapter1 + 1);

    expect(controller.chapterCompleteToast.value, chapters[endOfChapter1]);
    expect(controller.currentPage.value, endOfChapter1 + 1);
  });
}
