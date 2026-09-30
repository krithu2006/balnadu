import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';
import 'chilataputra_translations.dart';

const chilataputraStoryArtFolder = 'assets/images/stories/chilataputra';
const chilataputraIllustratedPages = {2, 3, 5, 7, 8};

Story chilataputraStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final strings = chilataputraTextFor(language);
  final words = List.generate(
    8,
    (i) => chilataputraEN['chila_p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'chilataputra',
    title: strings['chila_title']!,
    description: strings['chila_description']!,
    cardDescription: strings['chila_description']!,
    coverImagePath: 'assets/images/story_thumbnails/chilataputra_thumbnail.jpg',
    heroImagePath: '$chilataputraStoryArtFolder/page_02.jpg',
    cardBannerPath: 'assets/images/story_banners/chilataputra_banner.png',
    language: language,
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 9,
    characters: const [
      'Chilataputra',
      'Upashrenika',
      'Gunasaundari',
      'Mahakala',
    ],
    virtues: const [
      'Forgiveness',
      'Patience',
      'Equanimity',
      'Ratnatraya',
      'BhedaVijnana',
      'Aparigraha',
    ],
    location: 'Rajagriha and Suramya, Magadha',
    pages: List.generate(8, (index) {
      final number = index + 1;
      final illustrated = chilataputraIllustratedPages.contains(number);
      return StoryPage(
        imagePath: illustrated
            ? '$chilataputraStoryArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: '',
        text: strings['chila_p$number']!,
        sceneDescription: '',
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: number >= 4 && number <= 6
            ? SceneMood.tense
            : SceneMood.stillness,
      );
    }),
  );
}
