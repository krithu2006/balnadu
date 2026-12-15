import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/retired_story_history.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import 'color_theme_test.dart' show initialize;
import 'interactive_quiz_test.dart' show app;

void main() {
  tearDown(Get.reset);

  test(
    'old backups retain earned quiz points while hiding retired stories',
    () async {
      await initialize();
      await Get.find<LanguageService>().init();
      final progress = Get.find<ProgressService>();
      final retired = retiredStoryPageCounts.keys.first;
      final pages = retiredStoryPageCounts[retired]!;
      for (final (id, score) in [(retired, 90), ('bahubali', 80)]) {
        progress.recordQuizResult(
          storyId: id,
          storyTitle: id,
          score: score,
          total: 100,
        );
      }
      progress.saveReaderPosition(retired, pages.story - 1);
      progress.saveComicPosition(retired, pages.comic - 1);
      progress.addReadingTime(const Duration(seconds: 60), storyId: retired);
      final backup = BackupService.decodeAndValidate(
        jsonEncode(BackupService().createBackup()),
      );
      await progress.resetProgress();
      await BackupService().restore(backup);
      expect(progress.all.map((result) => result.storyId), ['bahubali']);
      expect(progress.totalPoints, 170);
      expect(progress.readerPosition(retired), pages.story - 1);
      expect(progress.comicPosition(retired), pages.comic - 1);
      expect(progress.readingSecondsFor(retired), 60);
      final reopened = await ProgressService().init();
      expect(reopened.totalPoints, 170);
      expect(reopened.all.map((result) => result.storyId), ['bahubali']);
      reopened.onClose();
    },
  );

  testWidgets('retired reader destinations never render fallback artwork', (
    tester,
  ) async {
    await initialize();
    expect(allStories().map((story) => story.id), hasLength(10));
    for (final id in retiredStoryPageCounts.keys) {
      expect(comicPagesForStory(id), isEmpty);
      expect(quizForStory(id), isEmpty);
      for (final reader in [
        StoryReaderScreen(storyId: id),
        ComicReaderScreen(storyId: id),
      ]) {
        await tester.pumpWidget(app(reader, LanguageService.english));
        await tester.pumpAndSettle();
        expect(find.text('This story is no longer available.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}
