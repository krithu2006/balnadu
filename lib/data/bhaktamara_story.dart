import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'bhaktamara_kannada.dart';
import 'bhaktamara_translations.dart';
import 'story_artwork_dimensions.dart';

const bhaktamaraId = 'bhaktamara_stotra';
const _art = 'assets/stories/$bhaktamaraId';
const _cover = '$_art/cover.jpg';
const _illustrations = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, null, 12, 13, null];

String _asset(String folder, int number) =>
    '$_art/$folder/${number.toString().padLeft(2, '0')}.jpg';

const _titles = {
  'kn': (
    'ಭಕ್ತಾಮರ ಸ್ತೋತ್ರದ ಮಹಿಮೆ',
    'ಭಕ್ತಾಮರ ಸ್ತೋತ್ರ',
    'ಆಚಾರ್ಯ ಶ್ರೀ ಮಾನತುಂಗರ ಜಿನಭಕ್ತಿ ಮತ್ತು ಚಕ್ರೇಶ್ವರಿ ಮಾತೆಯ ಮಹಿಮೆ',
  ),
  'hi': (
    'भक्तामर स्तोत्र की महिमा',
    'भक्तामर स्तोत्र',
    'आचार्य श्री मानतुंग की जिनभक्ति और चक्रेश्वरी माता की महिमा',
  ),
  'en': (
    'The Glory of the Bhaktamara Stotra',
    'Bhaktamara Stotra',
    'Acharya Shri Manatunga’s devotion to the Jinas and the glory of Chakreshwari Mathe',
  ),
};

const _credits = {
  'kn': (
    'ಮೂಲಗ್ರಂಥ ಮತ್ತು ಕೃತಜ್ಞತೆ',
    'ಮೂಲ ಸ್ತೋತ್ರ ರಚನೆ: ಆಚಾರ್ಯ ಶ್ರೀ ಮಾನತುಂಗರು\nಆಧಾರ ಗ್ರಂಥ: ಭಕ್ತಾಮರಾದಿ ಪಂಚಸ್ತೋತ್ರ ಭಾವಪ್ರಕಾಶಿಕಾ\nಲೇಖಕರು: ಪಂಡಿತರತ್ನ ಎರ್ತೂರು ಎ. ಶಾಂತಿರಾಜ ಶಾಸ್ತ್ರಿಗಳು\nಮೂಲ ಸಂಸ್ಕೃತ ಟೀಕಾಕಾರರು: ಶ್ರೀ ವಿಶ್ವಭೂಷಣರು (ಶ್ರೀ ಜಗಭೂಷಣ ಭಟ್ಟಾರಕರ ಶಿಷ್ಯರು)\nಪ್ರಥಮ ಮುದ್ರಣ: 1913 | ದ್ವಿತೀಯ ಮುದ್ರಣ: 1989\nಕಥೆಯ ಸರಳೀಕರಣ, ಚಿತ್ರಣ ಮತ್ತು ವಿನ್ಯಾಸ: BALNADU\nಮೂಲ ಕಥೆ: https://jainqq.org/explore/035334/6 (ಡಿಜಿಟಲ್ ಪುಟಗಳು 6–9).\nದಿಗಂಬರ ಜೈನ ಪರಂಪರೆಯ ಕಥೆ. ಮಕ್ಕಳಿಗಾಗಿ ಸರಳ ರೂಪಾಂತರ, ಪದಶಃ ಪ್ರತಿಲಿಪಿಯಲ್ಲ. ಪುಟ 14 ಮತ್ತು 15 ಮಕ್ಕಳಿಗಾಗಿ ಸೇರಿಸಿದ ಸಮಾರೋಪ ಮತ್ತು ನೀತಿ.',
  ),
  'hi': (
    'स्रोत और आभार',
    'मूल स्तोत्र: आचार्य श्री मानतुंग। आधार ग्रंथ: भक्तामरादि पंचस्तोत्र भावप्रकाशिका। लेखक: पंडितरत्न एर्तूरु ए. शांतिराज शास्त्री। मूल संस्कृत टीकाकार: श्री विश्वभूषण, श्री जगभूषण भट्टारक के शिष्य। प्रथम मुद्रण 1913, द्वितीय मुद्रण 1989। बाल रूपांतर, चित्रण और प्रस्तुति: BALNADU। स्रोत: https://jainqq.org/explore/035334/6 (डिजिटल पृष्ठ 6–9)। दिगंबर जैन परंपरा पर आधारित सरल रूपांतर। पृष्ठ 14 और 15 बच्चों के लिए जोड़े गए समापन और सीख हैं।',
  ),
  'en': (
    'Sources and credits',
    'Original hymn: Acharya Shri Manatunga. Source work: Bhaktamaradi Panchastotra Bhavaprakashika, by Panditaratna Erturu A. Shantiraja Shastri. Original Sanskrit commentary: Shri Vishvabhushana, disciple of Shri Jagabhushana Bhattaraka. First printing 1913, second printing 1989. Adaptation, illustrations and presentation: BALNADU. Digital source: https://jainqq.org/explore/035334/6 (pages 6–9). A simplified children’s adaptation of a Digambara Jain traditional account. Sections 14 and 15 are the added conclusion and moral.',
  ),
};

Story bhaktamaraStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final (title, shortTitle, subtitle) = _titles[language] ?? _titles['en']!;
  final prose = switch (language) {
    'kn' => bhaktamaraKannada,
    'hi' => bhaktamaraHindi,
    _ => bhaktamaraEnglish,
  };
  final (creditTitle, creditText) = _credits[language] ?? _credits['en']!;
  return Story(
    id: bhaktamaraId,
    title: title,
    shortTitle: shortTitle,
    subtitle: subtitle,
    description: subtitle,
    coverImagePath: _cover,
    heroImagePath: _asset('story', 13),
    cardBannerPath: _asset('story', 6),
    comicPageCount: _dividers.length,
    readingTimeMinutes: 12,
    language: language,
    characters: const [
      'Manatunga',
      'Raja Bhoja',
      'Kalidasa',
      'Dhananjaya',
      'Chakreshwari Mathe',
      'Mahakali',
    ],
    virtues: const [
      'Ahimsa',
      'Forgiveness',
      'Humility',
      'Equanimity',
      'SelfRestraint',
    ],
    location: 'Ujjayini',
    pages: [
      StoryPage(
        imagePath: _cover,
        title: title,
        text: subtitle,
        sceneDescription: title,
        layoutType: StoryPageLayout.cover,
        imageAspectRatio: 2 / 3,
      ),
      for (final (index, (heading, text)) in prose.indexed)
        _scene(heading, text, _illustrations[index]),
      _scene(creditTitle, creditText, null),
    ],
  );
}

StoryPage _scene(String title, String text, int? image) {
  final path = image == null ? '' : _asset('story', image);
  return StoryPage(
    imagePath: path,
    title: title,
    text: text,
    sceneDescription: title,
    layoutType: image == null
        ? StoryPageLayout.textOnly
        : StoryPageLayout.illustrated,
    imageAspectRatio: storyArtworkAspectRatio(path),
  );
}

List<ComicPage> bhaktamaraComicPages() {
  final language = Get.locale?.languageCode ?? 'en';
  final lettering = _lettering[language] ?? _lettering['en']!;
  ComicPanel panel(int height, int slot) {
    final zone = _pockets[slot];
    if (slot == 3) {
      final speaker = switch (language) {
        'kn' => 'ಆಚಾರ್ಯ ಮಾನತುಂಗರು',
        'hi' => 'आचार्य मानतुंग',
        _ => 'Acharya Manatunga',
      };
      return ComicPanel(
        heightWeight: height,
        speechBubbles: [
          SpeechBubble(
            character: speaker,
            line: lettering[slot],
            position: PanelAnchor.topLeft,
            tail: BubbleTail.bottomLeft,
            tailTipFraction: .48,
            safeZone: zone,
          ),
        ],
      );
    }
    return ComicPanel(
      heightWeight: height,
      captions: [lettering[slot]],
      captionSafeZone: zone,
    );
  }

  return [
    for (final (index, divider) in _dividers.indexed)
      ComicPage.twoPanels(
        imagePath: _asset('comic', index + 1),
        chapter: 1,
        aspectRatio: storyArtworkAspectRatio(_asset('comic', index + 1))!,
        integratedLettering: true,
        top: panel(divider, index * 2),
        bottom: panel(1000 - divider, index * 2 + 1),
      ),
  ];
}

// Divider positions measured from the top of each supplied raster.
const _dividers = [495, 499, 465, 477, 493, 506, 470];

// Panel-relative x, y, width and height. Every entry has its own art review.
const _pockets = [
  ComicOverlayZone(.265, .715, .53, .166), // Court stairs.
  ComicOverlayZone(.386, .803, .490, .173), // Empty stair and rug.
  ComicOverlayZone(.349, .014, .480, .164), // Canopy above the debate.
  ComicOverlayZone(.016, .015, .490, .210), // Foliage above Manatunga.
  ComicOverlayZone(.478, .013, .402, .180), // Upper courtyard background.
  ComicOverlayZone(.258, .015, .437, .203), // Masonry above the cell.
  ComicOverlayZone(.018, .323, .281, .229), // Empty wall left of the ascetic.
  ComicOverlayZone(.534, .019, .348, .172), // Above the open prison passage.
  ComicOverlayZone(.230, .824, .420, .157), // Floor below the throne.
  ComicOverlayZone(
    .178,
    .009,
    .308,
    .139,
  ), // Sky above the court, left of the deity's weapon.
  ComicOverlayZone(.698, .009, .288, .112), // Canopy above Mahakali.
  ComicOverlayZone(.685, .011, .287, .171), // Canopy above the vow scene.
  ComicOverlayZone(.267, .866, .507, .126), // Floor below the mat.
  ComicOverlayZone(.012, .008, .354, .140), // Outer ceiling, left of the idol.
];

const _lettering = {
  'en': [
    'Bhoja’s court of scholars.',
    'Manohara recited Namamala.',
    'Dhananjaya defended his work.',
    'Why does the king call me?',
    'Silent, the Acharya was jailed.',
    'Forty-eight gates were locked.',
    'He praised Adinatha.',
    'The locks broke, the story says.',
    'Bhoja’s throne trembled.',
    'Mahakali came',
    'Chakreshwari',
    'Kalika vowed ahimsa.',
    'Bhoja sought pardon.',
    'We still recite the hymn.',
  ],
  'kn': [
    'ಭೋಜರಾಜನ ವಿದ್ವತ್ಸಭೆ.',
    'ಮನೋಹರನು ನಾಮಮಾಲೆ ಪಠಿಸಿದನು.',
    'ಧನಂಜಯನ ವಾದ.',
    'ರಾಜನು ನಮ್ಮನ್ನು ಏಕೆ ಕರೆಯುತ್ತಿದ್ದಾನೆ?',
    'ಆಚಾರ್ಯರಿಗೆ ಬಂಧನ.',
    'ನಲವತ್ತೆಂಟು ಬೀಗಗಳು.',
    'ಅವರು ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸಿದರು.',
    'ಬೀಗಗಳು ಒಡೆದವು.',
    'ಸಿಂಹಾಸನ ಕಂಪಿಸಿತು.',
    'ಮಹಾಕಾಳಿ',
    'ಚಕ್ರೇಶ್ವರಿ',
    'ಕಾಳಿಕೆಯ ಅಹಿಂಸಾ ವ್ರತ',
    'ಭೋಜನು ಕ್ಷಮೆ ಕೇಳಿದ.',
    'ಭಕ್ತಿಯ ಪಠಣ',
  ],
  'hi': [
    'भोज ने कवियों और विद्वानों का स्वागत किया।',
    'मनोहर ने नाममाला के श्लोक सुनाए।',
    'धनंजय ने अपनी रचना का पक्ष रखा।',
    'राजा हमें क्यों बुला रहे हैं?',
    'मौन आचार्य बंदी बनाए गए।',
    'अड़तालीस द्वारों पर ताले लगे।',
    'उन्होंने आदिनाथ की स्तुति की।',
    'कथा के अनुसार ताले टूट गए।',
    'भोज का सिंहासन काँप उठा।',
    'महाकाली आईं।',
    'चक्रेश्वरी आईं।',
    'कालिका ने अहिंसा अपनाई।',
    'भोज ने क्षमा माँगी और व्रत लिए।',
    'आज भी स्तोत्र का पाठ होता है।',
  ],
};
