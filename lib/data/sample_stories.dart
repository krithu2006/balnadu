import 'package:get/get.dart';

import '../models/story.dart';
import 'bahubali_story.dart';
import 'parshvanath_story.dart';
import 'parshvanath_translations.dart';
import 'shravanabelagola_story.dart';
import 'sukumaraswami_story.dart';
import 'chanakya_story.dart';
import 'gajakumara_story.dart';
import 'chilataputra_story.dart';
import 'vidyucchora_story.dart';
import 'padmavathi_hombucha_story.dart';
import 'namokara_mantra_mahime_story.dart';
import 'bhaktamara_story.dart';
import 'danthikumara_story.dart';
import 'maharakshasa_story.dart';

export 'sukumaraswami_story.dart' show sukumaraswamiStory;
export 'chanakya_story.dart' show chanakyaMuniStory;
export 'gajakumara_story.dart' show gajakumaraMuniStory;
export 'chilataputra_story.dart' show chilataputraStory;

/// Builds the Bahubali library entry from its one, localized prose source.
Story bahubaliStory() => Story(
  id: 'bahubali',
  title: 'bahubali_short_title'.tr,
  subtitle: 'bahubali_subtitle'.tr,
  description: 'bahubali_story_desc'.tr,
  coverImagePath: 'assets/stories/bahubali/cover.jpg',
  heroImagePath: 'assets/stories/bahubali/hero.png',
  cardBannerPath: 'assets/stories/bahubali/banner.jpg',
  cardDescription: 'home_bahubali_caption'.tr,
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
  coverImagePath: 'assets/stories/shravanabelagola/cover.jpg',
  heroImagePath: 'assets/stories/shravanabelagola/hero.jpg',
  cardBannerPath: 'assets/stories/shravanabelagola/banner.jpg',
  cardDescription: 'home_shravanabelagola_caption'.tr,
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
    coverImagePath: 'assets/stories/parshvanath/cover.png',
    heroImagePath: 'assets/stories/parshvanath/hero.png',
    cardBannerPath: 'assets/stories/parshvanath/banner.jpg',
    cardDescription: 'home_parshvanath_caption'.tr,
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
  sukumaraswamiStory(),
  chanakyaMuniStory(),
  gajakumaraMuniStory(),
  chilataputraStory(),
  vidyucchoraStory(),
  padmavathiHombuchaStory(),
  namokaraMantraMahimeStory(),
  bhaktamaraStory(),
  danthikumaraStory(),
  maharakshasaStory(),
];

Story storyForId(String id) => switch (id) {
  'shravanabelagola' => shravanabelagolaStory(),
  'parshvanath' => parshvanathStory(),
  'sukumaraswami' => sukumaraswamiStory(),
  'chanakya_muni' => chanakyaMuniStory(),
  'gajakumara_muni' => gajakumaraMuniStory(),
  'chilataputra' => chilataputraStory(),
  'vidyucchora' => vidyucchoraStory(),
  padmavathiHombuchaId => padmavathiHombuchaStory(),
  namokaraMantraMahimeId => namokaraMantraMahimeStory(),
  bhaktamaraId => bhaktamaraStory(),
  danthikumaraId => danthikumaraStory(),
  maharakshasaId => maharakshasaStory(),
  _ => bahubaliStory(),
};
