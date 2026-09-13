import 'package:get/get.dart';

import '../models/story.dart';
import 'bahubali_story.dart';
import 'parshvanath_story.dart';
import 'parshvanath_translations.dart';
import 'shravanabelagola_story.dart';

/// Builds the Bahubali library entry from its one, localized prose source.
Story bahubaliStory() => Story(
  id: 'bahubali',
  title: 'bahubali_short_title'.tr,
  subtitle: 'bahubali_subtitle'.tr,
  description: 'bahubali_story_desc'.tr,
  coverImagePath: 'assets/images/comics/bahubali/BBproflie.jpg',
  pages: bahubaliProsePages(),
  readingTimeMinutes: 12,
  comicPageCount: 24,
  characters: const [
    'Bahubali',
    'Bharata',
    'Rishabhadeva',
    'Rishabhanatha',
    'Brahmi',
    'Sundari',
    'Neelanjana',
  ],
  virtues: const [
    'Ahimsa',
    'Humility',
    'Forgiveness',
    'Aparigraha',
    'Peace',
    'EgoConquest',
  ],
  location: 'Ayodhya and Podanapura',
);

/// Builds the Shravanabelagola library entry from its one, localized prose
/// source. It deliberately does not borrow pages from the Bahubali story.
Story shravanabelagolaStory() => Story(
  id: 'shravanabelagola',
  title: 'shravanabelagola_title'.tr,
  subtitle: 'shravanabelagola_subtitle'.tr,
  description: 'shravanabelagola_desc'.tr,
  coverImagePath: 'assets/images/comics/bahubali/Bahubaliproflie.jpg',
  pages: shravanabelagolaProsePages(),
  readingTimeMinutes: 8,
  comicPageCount: 10,
  characters: const ['Chavundaraya', 'Kalaladevi', 'Gullakayajji', 'Padmavati'],
  virtues: const ['Humility', 'Aparigraha', 'Peace'],
  festivals: const ['Mahamastakabhisheka'],
  location: 'Shravanabelagola, Hassan District, Karnataka',
);

Story parshvanathStory() {
  final strings = parshvanathTextFor(Get.locale?.languageCode ?? 'en');
  return Story(
    id: 'parshvanath',
    title: strings['parsh_prose_story_title']!,
    subtitle: strings['parsh_prose_story_subtitle']!,
    description: strings['parsh_prose_story_subtitle']!,
    coverImagePath: 'assets/images/template/parshvanath/1.png',
    readingTimeMinutes: 11,
    comicPageCount: 10,
    characters: const [
      'ParshvaKumar',
      'Ashvasen',
      'Vamadevi',
      'Prabhavati',
      'Kamath',
      'Meghamali',
      'Dharanendra',
    ],
    virtues: const [
      'Ahimsa',
      'Compassion',
      'Detachment',
      'Equanimity',
      'Forgiveness',
      'Patience',
    ],
    location: 'Varanasi, River Ganga, and Sametshikhar, Bihar',
    pages: parshvanathProsePages(),
  );
}

/// All stories in the library, for Home and Search.
List<Story> allStories() => [
  bahubaliStory(),
  shravanabelagolaStory(),
  parshvanathStory(),
];

Story storyForId(String id) => switch (id) {
  'shravanabelagola' => shravanabelagolaStory(),
  'parshvanath' => parshvanathStory(),
  _ => bahubaliStory(),
};
