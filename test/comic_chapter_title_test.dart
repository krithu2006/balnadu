import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/data/parshvanath_translations.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/chapter_complete_toast.dart';

void main() {
  tearDown(Get.reset);

  test('comic chapter toast titles are localized for every story', () {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);

    final expected = <String, List<String>>{
      'en': [
        'The Kingdom Divided',
        'The Dream and the Hill',
        'Compassion for Two Snakes',
      ],
      'hi': ['बँटा हुआ राज्य', 'सपना और पहाड़ी', 'दो सर्पों के प्रति करुणा'],
      'kn': ['ಹಂಚಿಹೋದ ರಾಜ್ಯ', 'ಕನಸು ಮತ್ತು ಬೆಟ್ಟ', 'ಎರಡು ಸರ್ಪಗಳ ಮೇಲಿನ ಕರುಣೆ'],
    };

    for (final entry in expected.entries) {
      Get.locale = Locale(entry.key);
      final stories = [
        bahubaliStory(),
        shravanabelagolaStory(),
        parshvanathStory(),
      ];
      final chapterNumbers = [1, 1, 2];

      for (var i = 0; i < stories.length; i++) {
        expect(
          comicChapterTitleFor(stories[i], chapterNumbers[i]),
          entry.value[i],
          reason: '${entry.key} ${stories[i].id}',
        );
      }

      for (final story in stories.take(2)) {
        for (final chapter in story.chapters) {
          expect(
            comicChapterTitleFor(story, chapter.number),
            isNotEmpty,
            reason: '${entry.key} ${story.id} chapter ${chapter.number}',
          );
        }
      }
      for (var chapter = 1; chapter <= 7; chapter++) {
        expect(
          comicChapterTitleFor(stories[2], chapter),
          isNotEmpty,
          reason: '${entry.key} parshvanath chapter $chapter',
        );
      }
    }
  });

  testWidgets('the shared toast renders its completed chapter title', (
    tester,
  ) async {
    Get.testMode = true;
    Get.locale = const Locale('en');
    Get.addTranslations(AppTranslations().keys);
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: ChapterCompleteToast(
            chapterTitle: parshvanathEnglish['parsh_comic_chapter2_title'],
          ),
        ),
      ),
    );

    expect(find.text('Chapter Complete!'), findsOneWidget);
    expect(find.text('Compassion for Two Snakes'), findsOneWidget);
  });
}
