import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';
import 'vidyucchora_translations.dart';
import 'vidyucchora_art_direction.dart';

const vidyucchoraArtFolder = 'assets/stories/vidyucchora';
const vidyucchoraPageCount = 20;
const vidyucchoraIllustratedPages = {11, 12, 20};

Story vidyucchoraStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final strings = vidyucchoraTextFor(language);
  final words = List.generate(
    vidyucchoraPageCount,
    (i) => vidyucchoraEN['p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'vidyucchora',
    title: strings['title']!,
    description: strings['summary']!,
    cardDescription: strings['description']!,
    coverImagePath: '$vidyucchoraArtFolder/cover.png',
    heroImagePath: '$vidyucchoraArtFolder/moral.png',
    cardBannerPath: '$vidyucchoraArtFolder/moral.png',
    language: language,
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: vidyucchoraPageCount,
    characters: const [
      'Vidyucchora',
      'Yamadanda',
      'Vamaratha',
      'Shivagupta',
      'Gunadhara',
      'Vidyudanga',
      'Varangayi',
    ],
    virtues: const [
      'Truth',
      'SelfRestraint',
      'Forgiveness',
      'Vairagya',
      'Ahimsa',
      'SpiritualTransformation',
    ],
    location: 'Venatata, Mithila, Sahasrakuta, Tamralipti',
    pages: List.generate(vidyucchoraPageCount, (index) {
      final number = index + 1;
      final illustrated = vidyucchoraIllustratedPages.contains(number);
      return StoryPage(
        imagePath: number == 20
            ? '$vidyucchoraArtFolder/moral.png'
            : illustrated
            ? '$vidyucchoraArtFolder/story/story_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: strings['p${number}_title']!,
        text: strings['p$number']!,
        sceneDescription: vidyucchoraStoryPrompt(index),
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: [8, 9, 10, 11, 12, 18].contains(number)
            ? SceneMood.tense
            : SceneMood.stillness,
      );
    }),
  );
}
