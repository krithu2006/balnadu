import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';
import 'vidyucchora_translations.dart';

const vidyucchoraArtFolder = 'assets/stories/vidyucchora';
const vidyucchoraIllustratedPages = {2, 7, 10, 12};

Story vidyucchoraStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final strings = vidyucchoraTextFor(language);
  final words = List.generate(
    12,
    (i) => vidyucchoraEN['p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'vidyucchora',
    title: strings['title']!,
    description: strings['summary']!,
    cardDescription: strings['description']!,
    coverImagePath: '$vidyucchoraArtFolder/thumbnail.jpg',
    heroImagePath: '$vidyucchoraArtFolder/thumbnail.jpg',
    cardBannerPath: '$vidyucchoraArtFolder/story/story_07.jpg',
    language: language,
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 8,
    characters: const ['Vidyucchora', 'Jayandhara'],
    virtues: const [
      'Truth',
      'SelfRestraint',
      'KeepingWord',
      'Ahimsa',
      'SpiritualTransformation',
    ],
    location: 'Rajagriha',
    pages: List.generate(12, (index) {
      final number = index + 1;
      final illustrated = vidyucchoraIllustratedPages.contains(number);
      return StoryPage(
        imagePath: illustrated
            ? '$vidyucchoraArtFolder/story/story_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: strings['p${number}_title']!,
        text: strings['p$number']!,
        sceneDescription: strings['p${number}_title']!,
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: number == 2 || number == 9
            ? SceneMood.tense
            : SceneMood.stillness,
      );
    }),
  );
}
