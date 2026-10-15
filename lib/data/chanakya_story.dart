import 'package:get/get.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'chanakya_art_metadata.dart';
import 'chanakya_translations.dart';

const chanakyaStoryArtFolder = 'assets/stories/chanakya_muni/story';
final chanakyaIllustratedPages = Set<int>.from(List.generate(41, (i) => i + 1));

Story chanakyaMuniStory() {
  final strings = chanakyaTextFor(Get.locale?.languageCode ?? 'en');
  final words = List.generate(
    42,
    (i) => chanakyaEN['chanakya_p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'chanakya_muni',
    title: strings['chanakya_title']!,
    description: strings['chanakya_description']!,
    cardDescription: strings['chanakya_description']!,
    coverImagePath: chanakyaThumbnailPath,
    heroImagePath: chanakyaHeroPath,
    cardBannerPath: chanakyaBannerPath,
    language: Get.locale?.languageCode ?? 'en',
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 41,
    characters: const [
      'Chanakya',
      'Chandrabhukta',
      'Padma',
      'Mahapadma',
      'Bindusagara',
      'Kapi',
      'Subandhu',
      'AcharyaMativara',
      'Chandramati',
      'Yashomati',
    ],
    virtues: const ['Forgiveness', 'Vairagya', 'InnerPeace', 'Tapas'],
    location: 'Shalmali, Pataliputra, Magadha',
    pages: List.generate(42, (index) {
      final number = index + 1;
      return StoryPage(
        imagePath: number == 42
            ? chanakyaMoralPath
            : chanakyaStoryImages[index],
        title: strings['chanakya_p${number}_title']!,
        text: strings['chanakya_p$number']!,
        sceneDescription: number == 42
            ? 'The greater inner victory over resentment.'
            : chanakyaStoryScenes[index],
        layoutType: StoryPageLayout.illustrated,
        mood: [3, 6, 16, 24, 33, 39].contains(number)
            ? SceneMood.tense
            : SceneMood.stillness,
      );
    }),
  );
}
