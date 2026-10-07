import 'package:get/get.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'chanakya_translations.dart';

const chanakyaStoryArtFolder = 'assets/stories/chanakya_muni/story';
const chanakyaIllustratedPages = {2, 3, 4, 7, 8, 9, 11, 12, 14};

Story chanakyaMuniStory() {
  final strings = chanakyaTextFor(Get.locale?.languageCode ?? 'en');
  final words = List.generate(
    15,
    (i) => chanakyaEN['chanakya_p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'chanakya_muni',
    title: strings['chanakya_title']!,
    description: strings['chanakya_description']!,
    cardDescription: strings['chanakya_description']!,
    coverImagePath: 'assets/stories/chanakya_muni/thumbnail.jpg',
    heroImagePath: 'assets/stories/chanakya_muni/hero.jpg',
    cardBannerPath: 'assets/stories/chanakya_muni/banner.jpg',
    language: Get.locale?.languageCode ?? 'en',
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 11,
    characters: const [
      'Chanakya',
      'ChandraguptaMaurya',
      'Nanda',
      'Bindusara',
      'Subandhu',
    ],
    virtues: const ['Forgiveness', 'Vairagya', 'InnerPeace', 'Tapas'],
    location: 'Champanagara, Magadha',
    pages: List.generate(15, (index) {
      final number = index + 1;
      final illustrated = chanakyaIllustratedPages.contains(number);
      return StoryPage(
        imagePath: illustrated
            ? '$chanakyaStoryArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: '',
        text: strings['chanakya_p$number']!,
        sceneDescription: '',
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: number == 11 ? SceneMood.tense : SceneMood.stillness,
      );
    }),
  );
}
