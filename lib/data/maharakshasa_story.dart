import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'maharakshasa_prose.dart';
import 'story_artwork_dimensions.dart';

const maharakshasaId = 'maharakshasa_vidyadhara';
const _art = 'assets/stories/$maharakshasaId';
const _cover = '$_art/cover.jpg';
const _conclusion = '$_art/conclusion.jpg';

// Storybook source art follows the first seven narrative scenes.
const _sceneArt = [1, 2, 3, 4, 5, 6, 7, null, null, null];
const _dividers = [499, 501, 459, 486, 449];

String _image(String folder, int number) => '$_art/$folder/0$number.jpg';

const _titles = {
  'kn': ('ಮಹಾರಾಕ್ಷಸ ವಿದ್ಯಾಧರ', 'ಮಹಾರಾಕ್ಷಸ', 'ಪೂಜೆಯ ಕೆಲಸಕ್ಕೆ ಅನುಮೋದನವು'),
  'en': (
    'Maharakshasa Vidyadhara',
    'Maharakshasa',
    'Rejoicing in others’ worship',
  ),
  'hi': ('महाराक्षस विद्याधर', 'महाराक्षस', 'दूसरों की पूजा की अनुमोदना'),
};

Story maharakshasaStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final (title, shortTitle, summary) = _titles[language] ?? _titles['en']!;
  final prose = maharakshasaProse[language] ?? maharakshasaProse['en']!;

  return Story(
    id: maharakshasaId,
    title: title,
    shortTitle: shortTitle,
    subtitle: summary,
    description: summary,
    coverImagePath: _cover,
    heroImagePath: _image('story', 1),
    cardBannerPath: _image('story', 1),
    comicPageCount: _dividers.length + 2,
    readingTimeMinutes: 5,
    language: language,
    characters: const ['Maharakshasa', 'Mudita', 'Sanatkumara'],
    virtues: const ['Anumodana', 'Vairagya', 'SpiritualTransformation'],
    location: 'Lanka and Paudanapura',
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

List<ComicPage> maharakshasaComicPages() {
  final language = Get.locale?.languageCode ?? 'en';
  final lettering = _lettering[language] ?? _lettering['en']!;
  ComicPanel panel(int slot, int height) {
    final pocket = switch ((language, slot)) {
      ('hi', 0) => const ComicOverlayZone(.493, .104, .455, .246),
      ('hi', 6) => const ComicOverlayZone(.490, .104, .495, .250),
      _ => _pockets[slot],
    };
    if (slot == 3) {
      return ComicPanel(
        heightWeight: height,
        speechBubbles: [
          SpeechBubble(
            character: switch (language) {
              'kn' => 'ಮಹಾರಾಕ್ಷಸ',
              'hi' => 'महाराक्षस',
              _ => 'Maharakshasa',
            },
            line: lettering[slot],
            position: PanelAnchor.bottomLeft,
            tail: BubbleTail.leftUp,
            safeZone: pocket,
          ),
        ],
      );
    }
    return ComicPanel(
      heightWeight: height,
      captions: [lettering[slot]],
      captionSafeZone: pocket,
      captionWidthFactor: pocket.width,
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
        captionWidthFactor: .85,
        captionSafeZone: const ComicOverlayZone(.075, .556, .850, .262),
      ),
    ),
  ];
}

const _pockets = [
  ComicOverlayZone(.493, .019, .455, .246), // Sky above Lanka.
  ComicOverlayZone(.553, .074, .415, .252), // Background above the lotus.
  ComicOverlayZone(.454, .710, .520, .220), // Edge of the pond.
  ComicOverlayZone(.493, .800, .458, .188), // Paving right of the king.
  ComicOverlayZone(.400, .028, .505, .238), // Paudanapura skyline.
  ComicOverlayZone(.012, .021, .330, .263), // Left pillar above the worshipper.
  ComicOverlayZone(.490, .015, .495, .250), // Smoke above the protective arc.
  ComicOverlayZone(.665, .856, .320, .136), // Cloud below the celestial inset.
  ComicOverlayZone(.118, .015, .555, .225), // Foliage above the listeners.
  ComicOverlayZone(.350, .864, .607, .128), // Low rock beneath the seated muni.
];

const _lettering = {
  'en': [
    'Maharakshasa was king of Lanka.',
    'A dead bee in a lotus stirred detachment in him.',
    'A muni came to the garden.',
    'What merit brought me this kingdom?',
    'The muni recalled his past life in Paudanapura.',
    'He rejoiced in a king’s Jina worship.',
    'As a yaksha, he saved munis from fire.',
    'Born as Mudita',
    'Mudita became Sanatkumara, then the king.',
    'He gave his sons the throne.',
    'He took muni initiation and attained liberation. His sincere joy in another’s Jina worship bore fruit across many lives. The story affirms worshipping the Jinas with the eight ritual offerings.',
  ],
  'kn': [
    'ಮಹಾರಾಕ್ಷಸನು ಲಂಕೆಯ ಅರಸ.',
    'ಕಮಲದೊಳಗಿನ ಸತ್ತ ದುಂಬಿ ಕಂಡು ವೈರಾಗ್ಯ ಮೂಡಿತು.',
    'ಉದ್ಯಾನಕ್ಕೆ ಮುನಿಗಳು ಬಂದರು.',
    'ಯಾವ ಪುಣ್ಯದಿಂದ ರಾಜ್ಯ ಸಿಕ್ಕಿತು?',
    'ಮುನಿಗಳು ಪೌದನಪುರದ ಪೂರ್ವಜನ್ಮವನ್ನು ನೆನಪಿಸಿದರು.',
    'ಜಿನಪೂಜೆಗೆ ಅನುಮೋದನೆ.',
    'ಯಕ್ಷನಾಗಿ ಮುನಿಗಳನ್ನು ಬೆಂಕಿಯಿಂದ ಕಾಪಾಡಿದಿರಿ.',
    'ಮುದಿತ ಜನ್ಮ',
    'ಮುದಿತರು ಸನತ್ಕುಮಾರರಾಗಿ, ಬಳಿಕ ಅರಸರಾದರು.',
    'ಮಕ್ಕಳಿಗೆ ರಾಜ್ಯ ಒಪ್ಪಿಸಿದನು.',
    'ಮುನಿದೀಕ್ಷೆ ಪಡೆದು ಮಹಾರಾಕ್ಷಸನು ಮೋಕ್ಷ ಹೊಂದಿದನು. ಪರರ ಜಿನಪೂಜೆಗೆ ಮನದ ಅನುಮೋದನೆ ಹಲವು ಜನ್ಮಗಳ ಬಳಿಕ ಫಲ ನೀಡಿತು. ಜಿನೇಶ್ವರರನ್ನು ಅಷ್ಟದ್ರವ್ಯಗಳಿಂದ ಪೂಜಿಸುವ ಮಹತ್ವವನ್ನು ಕಥೆ ತಿಳಿಸುತ್ತದೆ.',
  ],
  'hi': [
    'महाराक्षस लंका के राजा थे।',
    'कमल में मरा भँवरा देखकर उनमें वैराग्य जागा।',
    'उद्यान में मुनि आए।',
    'किस पुण्य से मुझे यह राज्य मिला?',
    'मुनि ने पौदनपुर में उनके पूर्वजन्म की कथा कही।',
    'उन्होंने जिनपूजा की अनुमोदना की।',
    'यक्ष बनकर उन्होंने मुनियों को आग से बचाया।',
    'मुदित का जन्म',
    'मुदित सनत्कुमार बने, फिर राजा महाराक्षस।',
    'उन्होंने पुत्रों को राज्य सौंपा।',
    'महाराक्षस ने मुनिदीक्षा ली और मोक्ष पाया। दूसरे की जिनपूजा की सच्ची अनुमोदना कई जन्मों के बाद फल लाई। कथा आठ द्रव्यों से जिनेश्वर की पूजा का महत्त्व बताती है।',
  ],
};
