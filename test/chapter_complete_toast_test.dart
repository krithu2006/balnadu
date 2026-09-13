import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

/// Covers the Comic Reader's chapter transition — the blocking "Chapter
/// Complete" card replaced by a non-blocking toast plus auto-continue — and
/// the parts of the Story Reader's flow that outlived prose chapters.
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
  // ReaderController watches the active locale so narration stops when the
  // language changes, so the service has to be registered. It is `put` and
  // not `init`ed on purpose: `init()` is what trips the binding assertion
  // described above, while `currentLocale` is initialised inline and is all
  // the controller actually reads here.
  Get.put(LanguageService());
  Get.locale = const Locale('en', 'US');
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => AudioPlayerService().init());
}

/// Indices where the chapter changes on the next page, found the same way
/// the reader does rather than hard-coded against content that can shift.
List<int> _boundaries(List<int> chapters) => [
  for (var i = 0; i < chapters.length - 1; i++)
    if (chapters[i] != chapters[i + 1]) i,
];

void main() {
  // `onPageChanged` kicks off narration work that outlives the test body.
  // Resetting GetX the instant the body returns pulls SettingsService out
  // from under that still-running continuation, which then throws into an
  // unawaited future and fails the test for a reason unrelated to what it
  // asserts. Draining the event queue first lets the work finish.
  tearDown(() async {
    await pumpEventQueue();
    Get.reset();
  });

  // The prose stories are chapterless by design — they read straight
  // through, with no chapter indicator and no completion toast — so the
  // announcement tests that used to live here have been retired along with
  // the feature. What survives is the part of the reading flow that never
  // depended on chapters: finishing, and backing out mid-read. The Comic
  // Reader keeps its own chapters and is still covered at the end of this
  // file.

  test('finishing the story hands off to the quiz and clears resume', () async {
    await _initServices();
    final controller = Get.put(ReaderController('bahubali'));

    var finished = 0;
    controller.onStoryFinished = () => finished++;

    controller.onPageChanged(3);
    controller.finishStory();

    expect(finished, 1, reason: 'hands off to the final quiz');
    expect(
      Get.find<ProgressService>().hasResumePoint('bahubali'),
      isFalse,
      reason: 'a finished story stops offering a resume point',
    );
  });

  test('leaving mid-read keeps the reading position', () async {
    await _initServices();
    final controller = Get.put(ReaderController('bahubali'));

    controller.onPageChanged(5);

    // Backing out (what the back button does) must not cost the page just
    // reached.
    expect(Get.find<ProgressService>().readerPosition('bahubali'), 5);

    Get.delete<ReaderController>();
    final resumed = Get.put(ReaderController('bahubali'));
    expect(resumed.initialPage, 5);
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
