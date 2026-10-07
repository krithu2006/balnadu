import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';
import 'gajakumara_translations.dart';

const gajakumaraStoryArtFolder = 'assets/stories/gajakumara_muni/story';
const gajakumaraIllustratedPages = {1, 2, 3, 5, 7, 9};

Story gajakumaraMuniStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final strings = gajakumaraTextFor(language);
  final words = List.generate(
    10,
    (i) => gajakumaraEN['gaja_p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'gajakumara_muni',
    title: strings['gaja_title']!,
    description: strings['gaja_description']!,
    cardDescription: strings['gaja_description']!,
    coverImagePath: 'assets/stories/gajakumara_muni/thumbnail.jpg',
    heroImagePath: 'assets/stories/gajakumara_muni/hero.jpg',
    cardBannerPath: 'assets/stories/gajakumara_muni/banner.jpg',
    language: language,
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 8,
    characters: const [
      'Gajakumara',
      'Vasudeva',
      'Devaki',
      'Somasharma',
      'Somashri',
      'Arishtanemi',
    ],
    virtues: const [
      'Forgiveness',
      'Patience',
      'Detachment',
      'InnerPeace',
      'FreedomFromAnger',
      'AtmaKalyana',
    ],
    location: 'Dwarakavati',
    pages: List.generate(10, (index) {
      final number = index + 1;
      final illustrated = gajakumaraIllustratedPages.contains(number);
      return StoryPage(
        imagePath: illustrated
            ? '$gajakumaraStoryArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: '',
        text: strings['gaja_p$number']!,
        sceneDescription: '',
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: number >= 5 && number <= 7
            ? SceneMood.tense
            : SceneMood.stillness,
      );
    }),
  );
}
