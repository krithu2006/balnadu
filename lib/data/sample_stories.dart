import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_chapter.dart';
import '../models/story_page.dart';

/// Folder illustrations live in — drop scene_1.jpg .. scene_17.jpg here.
/// See assets/images/stories/bahubali/README.md for exact specs.
const String _bahubaliArt = 'assets/images/stories/bahubali';

/// Folder narration lives in — scene_1_en.mp3 .. scene_17_kn.mp3 (51 files).
const String _bahubaliAudio = 'assets/audio/stories/bahubali';
const String _parshvanathArt = 'assets/images/comics/Parshvanath';

/// Flip to true once the narration mp3s are actually in the bundle.
///
/// Until then every page reports "no audio", so the reader's audio button
/// shows its unavailable state and explains itself on tap, rather than
/// looking playable and doing nothing. The paths below are already final —
/// this is the only line that needs to change when the files land.
const bool narrationAssetsAvailable = false;

/// Narration file for [scene] (1-based) in the currently selected language.
String? _audioFor(int scene) {
  if (!narrationAssetsAvailable) return null;
  final code = Get.locale?.languageCode ?? 'en';
  return '$_bahubaliAudio/scene_${scene}_$code.mp3';
}

/// The combined source chapter labels, resolved for the current locale.
/// The public story builders below expose the two-story chapter structures;
/// scene→chapter mapping lives on each [StoryPage.chapter].
List<StoryChapter> _bahubaliChapters() => [
  for (var n = 1; n <= 6; n++)
    StoryChapter(number: n, title: 'chapter${n}_title'.tr),
];

/// Builds a fresh [Story] with strings resolved for the *current* locale.
/// Call this again after a language change (e.g. inside an [Obx]) so the
/// text stays in sync — the returned object is a plain snapshot, not
/// reactive on its own.
///
/// `sceneDescription` holds the illustrator's art-direction brief; it also
/// doubles as alt-text until real illustrations replace the placeholders.
Story _combinedStory() {
  return Story(
    id: 'bahubali_shravanabelagola',
    title: 'bahubali_title'.tr,
    description: 'bahubali_desc'.tr,
    // Scene 2 (the kingdom being divided) is the strongest cover frame —
    // every main character is in it.
    coverImagePath: '$_bahubaliArt/scene_2.jpg',
    chapters: _bahubaliChapters(),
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
      'Chavundaraya',
      'Kalaladevi',
      'Gullakayajji',
      'Padmavati',
    ],
    virtues: const [
      'Ahimsa',
      'Humility',
      'Forgiveness',
      'Aparigraha',
      'Peace',
      'EgoConquest',
    ],
    festivals: const ['Mahamastakabhisheka'],
    location: 'Shravanabelagola, Hassan District, Karnataka',
    pages: [
      // ── Chapter 1 — The Kingdom Divided ──────────────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_1.jpg',
        audioPath: _audioFor(1),
        chapter: 1,
        title: 'scene1_title'.tr,
        text: 'bahubali_scene1'.tr,
        mood: SceneMood.majestic,
        sceneDescription:
            'A grand ancient Indian palace court with tall carved pillars and '
            'hanging oil lamps. Elderly King Rishabhadeva sits on a golden '
            'throne, shocked and saddened. A young dancer in red and gold has '
            'just collapsed on the marble floor. Mood: sudden stillness, the '
            'moment everything changes.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_2.jpg',
        audioPath: _audioFor(2),
        chapter: 1,
        title: 'scene2_title'.tr,
        text: 'bahubali_scene2'.tr,
        mood: SceneMood.majestic,
        sceneDescription:
            'A bright palace courtyard. Rishabhadeva in plain white cloth '
            'stands centre, hands raised in blessing, a rolled map at his '
            'feet. Bharata in red and gold to his left, tall Bahubali in blue '
            'and silver to his right, Brahmi and Sundari in cream at the '
            'side. Mood: ceremonial, bittersweet farewell.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_3.jpg',
        audioPath: _audioFor(3),
        chapter: 1,
        title: 'scene3_title'.tr,
        text: 'bahubali_scene3'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'The tall arched gateway of an ancient Indian palace. Bharata in '
            'red and gold armour on a war elephant returns in triumph. A '
            'glowing golden discus hovers motionless in front of the gate. '
            'Mood: triumphant procession halted by something mysterious.',
      ),

      // ── Chapter 2 — Two Brothers, One Choice ─────────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_4.jpg',
        audioPath: _audioFor(4),
        chapter: 2,
        title: 'scene4_title'.tr,
        text: 'bahubali_scene4'.tr,
        mood: SceneMood.stillness,
        sceneDescription:
            'A forest clearing at golden hour. Young princes remove their '
            'crowns and jewellery, placing them on the ground, and walk '
            'toward an elderly monk seated under a tree. One holds an '
            'unrolled message scroll. Mood: quiet renunciation, letting go.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_5.jpg',
        audioPath: _audioFor(5),
        chapter: 2,
        title: 'scene5_title'.tr,
        text: 'bahubali_scene5'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'A vast open plain. Tall Bahubali in blue and silver stands firm '
            'holding an open scroll, his army behind him; far across the '
            'plain, Bharata\'s much larger army with elephants and red '
            'banners. Mood: tense standoff, quiet courage, not anger.',
      ),

      // ── Chapter 3 — The Three Peaceful Contests ──────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_6.jpg',
        audioPath: _audioFor(6),
        chapter: 3,
        title: 'scene6_title'.tr,
        text: 'bahubali_scene6'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'An open arena of packed earth ringed by soldiers and '
            'white-bearded ministers. Bharata and Bahubali stand face to '
            'face, staring without blinking. No weapons anywhere. Mood: '
            'silent, intense concentration, held breath.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_7.jpg',
        audioPath: _audioFor(7),
        chapter: 3,
        title: 'scene7_title'.tr,
        text: 'bahubali_scene7'.tr,
        mood: SceneMood.playful,
        sceneDescription:
            'A wide blue lake ringed by green trees. The brothers stand '
            'chest-deep, splashing great sheets of water at each other, '
            'droplets catching the sunlight. Bharata is off balance. Mood: '
            'energetic, playful, non-violent contest.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_8.jpg',
        audioPath: _audioFor(8),
        chapter: 3,
        title: 'scene8_title'.tr,
        text: 'bahubali_scene8'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'A grassy wrestling ground. Bahubali holds his elder brother high '
            'above his head with both arms; Bharata looks shocked. A huge '
            'crowd watches with hands over their mouths under a dramatic '
            'orange and purple sky. Mood: the peak of the contest.',
      ),

      // ── Chapter 4 — The Change of Heart ──────────────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_9.jpg',
        audioPath: _audioFor(9),
        chapter: 4,
        title: 'scene9_title'.tr,
        text: 'bahubali_scene9'.tr,
        mood: SceneMood.epiphany,
        sceneDescription:
            'The same wrestling ground, quieter. Bahubali gently lowers '
            'Bharata onto the grass, both hands supporting him with great '
            'care, his face soft and sorrowful with sudden understanding. A '
            'soft golden glow surrounds him; the crowd is silent. Mood: the '
            'turning point of the whole story. Give this the most emotional '
            'weight of all.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_10.jpg',
        audioPath: _audioFor(10),
        chapter: 4,
        title: 'scene10_title'.tr,
        text: 'bahubali_scene10'.tr,
        mood: SceneMood.epiphany,
        sceneDescription:
            'The wrestling ground. Bahubali stands motionless, eyes lowered, '
            'while a glowing golden discus circles him peacefully, trailing '
            'light. Nearby Bharata kneels, head bowed, his crown on the '
            'ground before him. Mood: awe, humility, forgiveness.',
      ),

      // ── Chapter 5 — The Path to Peace ────────────────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_11.jpg',
        audioPath: _audioFor(11),
        chapter: 5,
        title: 'scene11_title'.tr,
        text: 'bahubali_scene11'.tr,
        mood: SceneMood.stillness,
        sceneDescription:
            'A deep sunlit forest. Bahubali stands upright and motionless in '
            'meditation, eyes closed, in a simple plain loincloth, arms '
            'straight at his sides. Thick flowering creepers wind up his legs '
            'and arms; anthills have risen around his feet; birds perch on '
            'his shoulders. Mood: total stillness, deep time passing.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_12.jpg',
        audioPath: _audioFor(12),
        chapter: 5,
        title: 'scene12_title'.tr,
        text: 'bahubali_scene12'.tr,
        mood: SceneMood.joyful,
        sceneDescription:
            'The same forest, glowing with warm golden light. Bahubali, in a '
            'simple loincloth with vines around his legs, opens his eyes and '
            'begins to smile. Below him Brahmi and Sundari look up with '
            'folded hands. Behind him a faint translucent elephant dissolves '
            'into golden light. Mood: joyful release, enlightenment.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_13.jpg',
        audioPath: _audioFor(13),
        chapter: 5,
        title: 'scene13_title'.tr,
        text: 'bahubali_scene13'.tr,
        mood: SceneMood.epiphany,
        sceneDescription:
            'An ornate royal dressing chamber with a large polished mirror. '
            'An older Bharata sits alone looking at his own bare hand, '
            'thoughtful and melancholy. A gold ring lies on the floor; his '
            'necklaces, armlets and crown are laid aside. Mood: quiet '
            'self-realisation, a life re-examined.',
      ),

      // ── Chapter 6 — The Giant of Shravanabelagola ────────────────────
      StoryPage(
        imagePath: '$_bahubaliArt/scene_14.jpg',
        audioPath: _audioFor(14),
        chapter: 6,
        title: 'scene14_title'.tr,
        text: 'bahubali_scene14'.tr,
        mood: SceneMood.majestic,
        sceneDescription:
            'A rocky Karnataka landscape at dusk with two prominent hills and '
            'a small white pond in the valley between them. A travelling camp '
            'in the foreground; Chavundaraya in green and gold sits beside '
            'his elderly mother Kalaladevi, both looking up at the hills. '
            'Mood: hopeful journey, a mother\'s wish.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_15.jpg',
        audioPath: _audioFor(15),
        chapter: 6,
        title: 'scene15_title'.tr,
        text: 'bahubali_scene15'.tr,
        mood: SceneMood.majestic,
        sceneDescription:
            'Early morning on a hilltop. Chavundaraya stands with a bow, an '
            'arrow streaking across the valley trailing light toward the '
            'great hill of Vindhyagiri, where a faint glowing outline of a '
            'tall standing figure appears in the rock face. Mood: divine '
            'guidance, wonder, destiny revealed.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_16.jpg',
        audioPath: _audioFor(16),
        chapter: 6,
        title: 'scene16_title'.tr,
        text: 'bahubali_scene16'.tr,
        mood: SceneMood.stillness,
        sceneDescription:
            'A massive hillside carving site. Sculptors with hammers and '
            'chisels work on scaffolding around a colossal half-finished '
            'standing figure in a simple loincloth with carved vines around '
            'its legs. Chavundaraya and the master sculptor Arishtanemi stand '
            'below, looking up. Mood: immense human effort, patience.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_17.jpg',
        audioPath: _audioFor(17),
        chapter: 6,
        title: 'scene17_title'.tr,
        text: 'bahubali_scene17'.tr,
        mood: SceneMood.joyful,
        sceneDescription:
            'The completed colossal Gomateshwara statue seen from below, '
            'scaffolding around it and a large festival crowd. In the '
            'foreground a small frail old woman in a faded orange sari holds '
            'up a tiny silver pot; a brilliant white cascade of milk flows '
            'down the whole statue to its feet. Chavundaraya kneels nearby, '
            'head bowed. Mood: miraculous, humbling, joyful.',
      ),
    ],
  );
}

StoryPage _withChapter(StoryPage page, int chapter) => StoryPage(
  imagePath: page.imagePath,
  title: page.title,
  text: page.text,
  sceneDescription: page.sceneDescription,
  mood: page.mood,
  audioPath: page.audioPath,
  chapter: chapter,
);

/// The first narrative: Rishabhadeva's renunciation through Bahubali's
/// enlightenment and Bharata's later renunciation (scenes 1–13).
Story bahubaliStory() {
  final all = _combinedStory();
  return Story(
    id: 'bahubali',
    title: 'bahubali_short_title'.tr,
    subtitle: 'bahubali_subtitle'.tr,
    description: 'bahubali_story_desc'.tr,
    coverImagePath: 'assets/images/comics/bahubali/comic_page_7.jpeg',
    pages: all.pages.take(13).toList(growable: false),
    language: all.language,
    chapters: all.chapters.take(5).toList(growable: false),
    readingTimeMinutes: 9,
    comicPageCount: 14,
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
    festivals: const [],
    location: 'Ayodhya and Podanapura',
  );
}

/// The later narrative: Chavundaraya's search and the creation and blessing
/// of the Gomateshwara statue (scenes 14–17).
Story shravanabelagolaStory() {
  final all = _combinedStory();
  final pages = all.pages.skip(13).toList(growable: false);
  final rechaptered = [
    for (var i = 0; i < pages.length; i++)
      _withChapter(pages[i], i < 3 ? 1 : 2),
  ];
  return Story(
    id: 'shravanabelagola',
    title: 'shravanabelagola_title'.tr,
    subtitle: 'shravanabelagola_subtitle'.tr,
    description: 'shravanabelagola_desc'.tr,
    coverImagePath: 'assets/images/comics/bahubali/comic_page_22.jpeg',
    pages: rechaptered,
    language: all.language,
    chapters: [
      StoryChapter(number: 1, title: 'shravanabelagola_chapter1_title'.tr),
      StoryChapter(number: 2, title: 'shravanabelagola_chapter2_title'.tr),
    ],
    readingTimeMinutes: 3,
    comicPageCount: 10,
    characters: const [
      'Chavundaraya',
      'Kalaladevi',
      'Gullakayajji',
      'Padmavati',
    ],
    virtues: const ['Humility', 'Aparigraha', 'Peace'],
    festivals: const ['Mahamastakabhisheka'],
    location: 'Shravanabelagola, Hassan District, Karnataka',
  );
}

Story parshvanathStory() {
  const chapters = [
    StoryChapter(number: 1, title: ''),
    StoryChapter(number: 2, title: ''),
    StoryChapter(number: 3, title: ''),
    StoryChapter(number: 4, title: ''),
    StoryChapter(number: 5, title: ''),
    StoryChapter(number: 6, title: ''),
    StoryChapter(number: 7, title: ''),
  ];
  final localizedChapters = [
    for (var i = 1; i <= chapters.length; i++)
      StoryChapter(number: i, title: 'parsh_ch$i'.tr),
  ];
  const chapterByScene = [1, 1, 2, 2, 2, 2, 3, 4, 4, 5, 5, 5, 6, 6, 6, 7];
  const artByScene = [1, 1, 2, 2, 3, 4, 4, 5, 6, 7, 7, 7, 7, 7, 7, 7];
  const moods = [
    SceneMood.joyful,
    SceneMood.joyful,
    SceneMood.tense,
    SceneMood.tense,
    SceneMood.epiphany,
    SceneMood.tense,
    SceneMood.stillness,
    SceneMood.tense,
    SceneMood.tense,
    SceneMood.epiphany,
    SceneMood.epiphany,
    SceneMood.stillness,
    SceneMood.epiphany,
    SceneMood.majestic,
    SceneMood.stillness,
    SceneMood.stillness,
  ];
  return Story(
    id: 'parshvanath',
    title: 'parshvanath_title'.tr,
    subtitle: 'parshvanath_subtitle'.tr,
    description: 'parshvanath_desc'.tr,
    coverImagePath: '$_parshvanathArt/comic_page_7.jpeg',
    chapters: localizedChapters,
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
    pages: [
      for (var i = 0; i < 16; i++)
        StoryPage(
          imagePath: '$_parshvanathArt/comic_page_${artByScene[i]}.jpeg',
          chapter: chapterByScene[i],
          title: 'parsh_s${i + 1}_title'.tr,
          text: 'parsh_s${i + 1}'.tr,
          mood: moods[i],
          sceneDescription: 'parsh_s${i + 1}'.tr,
        ),
    ],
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
