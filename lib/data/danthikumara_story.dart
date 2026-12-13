import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'danthikumara_prose.dart';
import 'story_artwork_dimensions.dart';

const danthikumaraId = 'danthikumara';
const _art = 'assets/stories/$danthikumaraId';
const _cover = '$_art/cover.jpg';
const _conclusion = '$_art/conclusion.jpg';

// Scene index is shared across languages. The closing lives have no supplied
// Storybook illustrations.
const _sceneArt = [1, 2, 3, 4, 5, 6, null, null, null, null, null, null];
const _dividers = [500, 498, 484, 481, 477];

String _image(String folder, int number) => '$_art/$folder/0$number.jpg';

const _titles = {
  'kn': (
    'ದಂತಿಕುಮಾರನ ಪೂರ್ವಭವ',
    'ದಂತಿಕುಮಾರ',
    'ಹಿಂದಿನ ಜನ್ಮಗಳ ಮೂಲಕ ಪಶ್ಚಾತ್ತಾಪ ಮತ್ತು ಧರ್ಮದ ಕಥೆ',
  ),
  'en': (
    'Danthikumara’s Previous Births',
    'Danthikumara',
    'A story of remorse and Dharma across several lives',
  ),
  'hi': (
    'दंतिकुमार के पूर्वजन्म',
    'दंतिकुमार',
    'कई जन्मों में पश्चात्ताप और धर्म की कहानी',
  ),
};

Story danthikumaraStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final (title, shortTitle, summary) = _titles[language] ?? _titles['en']!;
  final prose = danthikumaraProse[language] ?? danthikumaraProse['en']!;

  return Story(
    id: danthikumaraId,
    title: title,
    shortTitle: shortTitle,
    subtitle: summary,
    description: summary,
    coverImagePath: _cover,
    heroImagePath: _image('story', 6),
    cardBannerPath: _image('story', 6),
    comicPageCount: _dividers.length + 2,
    readingTimeMinutes: 5,
    language: language,
    characters: const ['Danthikumara', 'Sudharma', 'Darunavila', 'Shrenika'],
    virtues: const ['Repentance', 'Equanimity', 'SelfRestraint'],
    location: 'Daruna Forest',
    pages: [
      _storyPage(title, summary, _cover, StoryPageLayout.cover),
      for (final (index, (heading, text)) in prose.indexed)
        _scene(heading, text, _sceneArt[index]),
    ],
  );
}

StoryPage _scene(String title, String text, int? artwork) => artwork == null
    ? _storyPage(title, text, '', StoryPageLayout.textOnly)
    : _storyPage(
        title,
        text,
        _image('story', artwork),
        StoryPageLayout.illustrated,
      );

StoryPage _storyPage(
  String title,
  String text,
  String image,
  StoryPageLayout layout,
) => StoryPage(
  imagePath: image,
  title: title,
  text: text,
  sceneDescription: title,
  layoutType: layout,
  imageAspectRatio: storyArtworkAspectRatio(image),
);

List<ComicPage> danthikumaraComicPages() {
  final language = Get.locale?.languageCode ?? 'en';
  final lettering = _lettering[language] ?? _lettering['en']!;
  ComicPanel panel(int slot, int height) {
    if (slot == 3) {
      return ComicPanel(
        heightWeight: height,
        speechBubbles: [
          SpeechBubble(
            character: switch (language) {
              'kn' => 'ದಾರುಣವಿಲ',
              'hi' => 'दारुणविल',
              _ => 'Darunavila',
            },
            line: lettering[slot],
            position: PanelAnchor.topRight,
            tail: BubbleTail.bottomLeft,
            tailTipFraction: .18,
            safeZone: _pockets[slot],
          ),
        ],
      );
    }
    return ComicPanel(
      heightWeight: height,
      captions: [lettering[slot]],
      captionSafeZone: _pockets[slot],
      captionWidthFactor: _pockets[slot].width,
    );
  }

  return [
    ComicPage.titleCard(
      imagePath: _cover,
      chapter: 1,
      aspectRatio: storyArtworkAspectRatio(_cover)!,
    ),
    for (final (index, divider) in _dividers.indexed)
      ComicPage.twoPanels(
        imagePath: _image('comic', index + 1),
        chapter: 1,
        aspectRatio: storyArtworkAspectRatio(_image('comic', index + 1))!,
        integratedLettering: true,
        top: panel(index * 2, divider),
        bottom: panel(index * 2 + 1, 1000 - divider),
      ),
    ComicPage.singlePanel(
      imagePath: _conclusion,
      chapter: 1,
      aspectRatio: storyArtworkAspectRatio(_conclusion)!,
      top: ComicPanel(
        captions: [lettering.last],
        captionWidthFactor: .886,
        captionSafeZone: const ComicOverlayZone(.057, .662, .886, .240),
      ),
    ),
  ];
}

const _pockets = [
  ComicOverlayZone(.50, .029, .47, .31), // Canopy, above the animals.
  ComicOverlayZone(.46, .022, .51, .28), // Canopy, before the flames.
  ComicOverlayZone(.023, .028, .52, .27), // Upper-left branches and cloud.
  ComicOverlayZone(.49, .13, .475, .43), // Smoke to the right of Darunavila.
  ComicOverlayZone(
    .198,
    .015,
    .405,
    .278,
  ), // Canopy above the two reincarnation figures.
  ComicOverlayZone(
    .438,
    .020,
    .365,
    .300,
  ), // Sky above the approach to the temple.
  ComicOverlayZone(
    .43,
    .39,
    .54,
    .23,
  ), // Canopy between the memory and elephant.
  ComicOverlayZone(.19, .018, .49, .19), // Canopy above both figures.
  ComicOverlayZone(
    .575,
    .52,
    .39,
    .42,
  ), // Forest between the inset and lower edge.
  ComicOverlayZone(
    .023,
    .014,
    .575,
    .175,
  ), // Upper background left of the deity.
];

const _lettering = {
  'en': [
    'Muni Sudharma meditated in Daruna Forest.',
    'Darunavila lit a fire, unaware the muni was there.',
    'Sudharma died in the fire and was reborn in Achyuta heaven.',
    'I’ve burned a holy muni!',
    'Darunavila was reborn as an elephant.',
    'Sudharma flew to Nandishvara.',
    'Seeing the elephant, he remembered his life as a muni.',
    'He came down to meditate again.',
    'The elephant remembered the fire and felt remorse.',
    'Taught by the deity, the elephant took vows.',
    'The elephant died peacefully and worshipped the Jinas in Sahasrara heaven. Next he was born as King Shrenika’s son Danthikumara. True remorse for harm we cause by mistake can lead to good.',
  ],
  'kn': [
    'ದಾರುಣ ವನದಲ್ಲಿ ಸುಧರ್ಮ ಮುನಿಗಳು ಧ್ಯಾನ ಮಾಡಿದರು.',
    'ಮುನಿಗಳಿರುವುದನ್ನು ಅರಿಯದೆ ದಾರುಣವಿಲ ಬೆಂಕಿ ಹಚ್ಚಿದ.',
    'ಮುನಿಗಳು ಅಗ್ನಿಯಲ್ಲಿ ಮೃತರಾಗಿ ಅಚ್ಯುತ ಸ್ವರ್ಗದಲ್ಲಿ ಹುಟ್ಟಿದರು.',
    'ಪವಿತ್ರ ಮುನಿಗಳನ್ನು ಸುಟ್ಟುಬಿಟ್ಟೆ!',
    'ದಾರುಣವಿಲ ಆನೆಯಾಗಿ ಹುಟ್ಟಿದ.',
    'ಸುಧರ್ಮರ ನಂದೀಶ್ವರ ಯಾತ್ರೆ.',
    'ಆನೆ ಕಂಡಾಗ ಹಿಂದಿನ ಮುನಿಜನ್ಮ ನೆನಪಾಯಿತು.',
    'ಇಳಿದು ಮತ್ತೆ ಧ್ಯಾನಕ್ಕೆ ಕುಳಿತರು.',
    'ಬೆಂಕಿ ನೆನಪಾಗಿ ಆನೆ ಪಶ್ಚಾತ್ತಾಪಪಟ್ಟಿತು.',
    'ಆನೆ ದೇವನಿಂದ ವ್ರತ ಪಡೆಯಿತು.',
    'ಆನೆ ಸಮಾಧಿಮರಣ ಹೊಂದಿ ಸಹಸ್ರಾರ ಸ್ವರ್ಗದಲ್ಲಿ ಜಿನಪೂಜೆ ಮಾಡಿತು. ಮುಂದೆ ಶ್ರೇಣಿಕನ ಮಗ ದಂತಿಕುಮಾರನಾಗಿ ಹುಟ್ಟಿತು. ತಿಳಿಯದೆ ಮಾಡಿದ ಕೆಡುಕಿಗೆ ನಿಜವಾದ ಪಶ್ಚಾತ್ತಾಪ ಒಳಿತಿಗೆ ದಾರಿ.',
  ],
  'hi': [
    'मुनि सुधर्म दारुण वन में ध्यान करते थे।',
    'दारुणविल ने आग लगाई। उसे मुनि का पता नहीं था।',
    'मुनि आग में चल बसे और अच्युत स्वर्ग में जन्मे।',
    'मैंने एक पवित्र मुनि को जला दिया!',
    'दारुणविल उसी वन में हाथी बनकर जन्मा।',
    'सुधर्म का जीव नंदीश्वर की ओर चला।',
    'हाथी को देखकर उन्हें अपना मुनि जीवन याद आया।',
    'वे उतरे और फिर ध्यान में बैठ गए।',
    'हाथी ने आग को याद किया और पछताया।',
    'देव की शिक्षा सुनकर हाथी ने व्रत लिए।',
    'हाथी ने समाधिमरण किया। सहस्रार स्वर्ग में उसने जिनपूजा की। फिर वह राजा श्रेणिक का पुत्र दंतिकुमार बना। अनजाने में हुई हानि पर सच्चा पश्चात्ताप भलाई की ओर ले जाता है।',
  ],
};
