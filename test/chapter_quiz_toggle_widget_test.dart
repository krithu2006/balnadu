import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/chapter_quiz_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

/// The one piece of the chapter-quiz-toggle feature (see
/// chapter_quiz_toggle_test.dart) that needs a real widget tree: proving the
/// quiz screen still mounts when a parent turns the toggle back on. Kept in
/// its own file rather than alongside the plain `test()`s there — mixing a
/// `testWidgets` into that file let leftover scheduler callbacks from
/// earlier controllers (each `test()` puts one but never pumps a frame for
/// it) all fire at once on the first frame this test *does* pump, each
/// reaching for a service that test's own `tearDown` had already torn down.
void main() {
  tearDown(Get.reset);

  testWidgets(
    'turning the toggle on brings the chapter quiz screen back exactly as '
    'before',
    (tester) async {
      // Not AudioPlayerService: registering it with a real `.init()` probe
      // and awaiting that inside a `testWidgets` body hangs indefinitely in
      // this environment — its internal `Future.timeout` never fires
      // without a `tester.pump()` in between to service it (confirmed in
      // isolation; unrelated to anything this feature touches). Nothing
      // exercised below needs it, so it is simply left unregistered; for the
      // same reason, chapterJustCompleted is set directly rather than via
      // onForwardBlocked, which is the one path that would call into it.
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      Get.testMode = true;
      await Get.putAsync(() => ProfileService().init());
      await Get.putAsync(() => SettingsService().init());
      await Get.putAsync(() => ProgressService().init());
      final parent = await Get.putAsync(() => ParentService().init());
      // No LanguageService.init() either: that ends in `Get.updateLocale`,
      // which trips flutter_test's own unrelated `'inTest'` assertion (see
      // chapter_quiz_toggle_test.dart's doc comment). Skipping it still
      // leaves the service resolvable via `Get.find`, which is all
      // ChapterQuizScreen needs — it never calls init() itself.
      Get.put(LanguageService());
      await parent.setChapterQuizzesEnabled(true);

      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));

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
      controller.chapterJustCompleted.value = pageChapters[lastPageOfChapter1];

      controller.continueAfterChapter();
      // Bounded pumps rather than pumpAndSettle: ChapterQuizScreen never
      // reaches a quiescent frame under this bare-bones setup (translations
      // were never registered, so `.tr` and google_fonts keep retrying),
      // and pumpAndSettle would just run out the test's timeout waiting for
      // that to settle.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(ChapterQuizScreen), findsOneWidget);
      expect(
        controller.chapterJustCompleted.value,
        isNotNull,
        reason: 'still waiting on the quiz screen\'s own onFinished',
      );
    },
  );
}
