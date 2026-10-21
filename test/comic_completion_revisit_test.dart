import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/chapter_complete_toast.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);
  testWidgets(
    'first chapter crossing celebrates once, including backward revisits',
    (tester) async {
      await initialize();
      final controller = Get.put(ComicController('bahubali'));
      final boundary = List.generate(controller.pageCount - 1, (i) => i)
          .firstWhere(
            (i) => controller.pageChapters[i] != controller.pageChapters[i + 1],
          );
      controller.jumpToPage(boundary);
      expect(controller.chapterCompleteToast.value, isNull);
      controller.jumpToPage(boundary + 1);
      expect(
        controller.chapterCompleteToast.value,
        controller.pageChapters[boundary],
      );
      await tester.pump(ChapterCompleteToast.visibleDuration);
      expect(controller.chapterCompleteToast.value, isNull);
      controller.jumpToPage(boundary);
      controller.jumpToPage(boundary + 1);
      expect(controller.chapterCompleteToast.value, isNull);
      expect(
        Get.find<ProgressService>().comicPosition('bahubali'),
        boundary + 1,
      );
    },
  );
  testWidgets(
    'restored furthest progress suppresses old celebrations without changing saved data',
    (tester) async {
      await initialize();
      final chapters = comicPagesForStory(
        'bahubali',
      ).map((p) => p.chapter).toList();
      final boundaries = [
        for (var i = 0; i < chapters.length - 1; i++)
          if (chapters[i] != chapters[i + 1]) i,
      ];
      final progress = Get.find<ProgressService>();
      progress.saveComicPosition('bahubali', boundaries.first + 1);
      final badges = Set.of(progress.earnedBadgeIds);
      var controller = Get.put(ComicController('bahubali'));
      expect(controller.chapterCompleteToast.value, isNull);
      controller.jumpToPage(boundaries.first);
      controller.jumpToPage(boundaries.first + 1);
      expect(controller.chapterCompleteToast.value, isNull);
      Get.delete<ComicController>();
      controller = Get.put(ComicController('bahubali'));
      controller.jumpToPage(boundaries.first);
      controller.jumpToPage(boundaries.first + 1);
      expect(controller.chapterCompleteToast.value, isNull);
      controller.jumpToPage(boundaries[1]);
      controller.jumpToPage(boundaries[1] + 1);
      expect(controller.chapterCompleteToast.value, chapters[boundaries[1]]);
      expect(progress.earnedBadgeIds, badges);
      Get.delete<ComicController>();
    },
  );
}
