import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';
import 'sukumaraswami_translations.dart';

const sukumaraswamiProseArtFolder = 'assets/images/stories/sukumaraswami';
const sukumaraswamiIllustratedPages = {2, 3, 4, 6, 7, 8, 10};

Story sukumaraswamiStory() {
  final strings = sukumaraswamiTextFor(Get.locale?.languageCode ?? 'en');
  // The existing metadata requires minutes, but has no shared estimator.
  // Use the finalized English word count at 100 words/minute for ages 6–12.
  final words = List.generate(
    11,
    (i) => sukumaraswamiEN['suku_p${i + 1}']!,
  ).join(' ').split(RegExp(r'\s+')).length;
  return Story(
    id: 'sukumaraswami',
    title: strings['suku_title']!,
    description: strings['suku_card_description']!,
    coverImagePath: '$sukumaraswamiProseArtFolder/page_06.jpg',
    cardBannerPath: 'assets/images/story_banners/sukumara_swami_banner.jpg',
    language: Get.locale?.languageCode ?? 'en',
    readingTimeMinutes: (words / 100).ceil(),
    comicPageCount: 10,
    characters: const [
      'Sukumara',
      'Avanti Sukumara',
      'Sukumaraswami',
      'Atibala',
      'Somasharma',
      'Agnibhuti',
      'Vayubhuti',
      'Vrishabhanka',
      'Naimittika',
    ],
    virtues: const ['Detachment', 'Patience'],
    location: 'Kaushambi',
    pages: List.generate(11, (index) {
      final number = index + 1;
      final illustrated = sukumaraswamiIllustratedPages.contains(number);
      return StoryPage(
        imagePath: illustrated
            ? '$sukumaraswamiProseArtFolder/page_${number.toString().padLeft(2, '0')}.jpg'
            : '',
        title: '', // No additional headings or narration were approved.
        text: strings['suku_p$number']!,
        sceneDescription: '',
        layoutType: illustrated
            ? StoryPageLayout.illustrated
            : StoryPageLayout.textOnly,
        mood: number == 8 ? SceneMood.tense : SceneMood.stillness,
      );
    }),
  );
}
