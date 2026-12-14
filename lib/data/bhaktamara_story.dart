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
  ComicPanel panel(int height, int slot) {
    final captions = _lettering[slot];
    final dialogue = _dialogue[slot];
    return ComicPanel(
      heightWeight: height,
      captionTextScale: .90,
      captions: [for (final caption in captions) _local(caption.$2, language)],
      captionZones: [for (final caption in captions) caption.$1],
      speechBubbles: [
        if (dialogue != null)
          SpeechBubble(
            character: _local(dialogue.speaker, language),
            line: _local(dialogue.line, language),
            position: PanelAnchor.topLeft,
            tail: dialogue.tail,
            tailTipFraction: dialogue.tip,
            textScale: .88,
            safeZone: dialogue.zone,
          ),
      ],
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

typedef _ComicCopy = (String kn, String en, String hi);
typedef _Caption = (ComicOverlayZone, _ComicCopy);

String _local(_ComicCopy line, String language) => switch (language) {
  'kn' => line.$1,
  'hi' => line.$3,
  _ => line.$2,
};

// Artwork-relative pockets are ordered by the story. The shared renderer
// keeps each box inside its own panel and exposes the same text to the lens.
const _lettering = <List<_Caption>>[
  // Page 1 upper.
  [
    (
      ComicOverlayZone(0.555, 0.008, 0.432, 0.21),
      (
        "ಭೋಜ ಉಜ್ಜಯಿನಿಯ ರಾಜ. ವಿದ್ಯೆ, ಸಾಹಿತ್ಯ ಅವನಿಗೆ ಪ್ರಿಯ.",
        "Bhoja ruled Ujjayini and loved learning and literature.",
        "भोज उज्जयिनी के राजा थे। उन्हें विद्या और साहित्य प्रिय थे।",
      ),
    ),
    (
      ComicOverlayZone(0.259, 0.718, 0.521, 0.205),
      (
        "ಕಾಳಿದಾಸ ಅವನ ಸಭೆಯ ಅಚ್ಚುಮೆಚ್ಚಿನ ಕವಿ. ಪಾಂಡಿತ್ಯಕ್ಕೆ ಹೆಸರುವಾಸಿ.",
        "Kalidasa, renowned for his learning, was his favourite court poet.",
        "कालिदास उनके प्रिय दरबारी कवि थे और अपनी विद्वता के लिए प्रसिद्ध थे।",
      ),
    ),
  ],
  // Page 1 lower.
  [
    (
      ComicOverlayZone(0.008, 0.01, 0.273, 0.249),
      (
        "ವ್ಯಾಪಾರಿ ಸುದತ್ತ ಮಗ ಮನೋಹರನೊಂದಿಗೆ ಬಂದನು.",
        "Merchant Sudatta came with his son Manohara.",
        "व्यापारी सुदत्त अपने बेटे मनोहर के साथ आए।",
      ),
    ),
    (
      ComicOverlayZone(0.35, 0.758, 0.559, 0.237),
      (
        "ಮನೋಹರನಿಗೆ ನಾಮಮಾಲೆಯ ಪದ್ಯಗಳು ಕಂಠಪಾಠ. ಅದರ ಕರ್ತೃ ಜೈನ ವಿದ್ವಾಂಸ ಧನಂಜಯನೆಂದು ತಿಳಿದು ಭೋಜ ಕರೆಸಿದ.",
        "Manohara knew Namamala verses by heart. Bhoja learned that Jain scholar Dhananjaya wrote it and sent for him.",
        "मनोहर को नाममाला के पद याद थे। लेखक जैन विद्वान धनंजय थे। भोज ने उन्हें बुलाया।",
      ),
    ),
  ],
  // Page 2 upper.
  [
    (
      ComicOverlayZone(0.293, 0.009, 0.695, 0.244),
      (
        "ನಾಮಮಾಲೆ ತನ್ನ ಕೃತಿ, ಅದರ ಹೆಸರು ನಾಮಮಂಜರಿ ಎಂದು ಕಾಳಿದಾಸ ವಾದಿಸಿದ. ಮಕ್ಕಳಿಗೆ ಕಲಿಸಲು ನಾನೇ ಬರೆದೆ ಎಂದು ಧನಂಜಯ ಸಮರ್ಥಿಸಿದ.",
        "Kalidasa claimed the book as his Namamanjari. Dhananjaya defended it: he wrote Namamala to teach children.",
        "कालिदास ने दावा किया कि पुस्तक उनकी नाममंजरी है। धनंजय ने कहा कि बच्चों को सिखाने के लिए उन्होंने नाममाला लिखी थी।",
      ),
    ),
  ],
  // Page 2 lower.
  [
    (
      ComicOverlayZone(0.492, 0.008, 0.49, 0.24),
      (
        "ವಾದದಲ್ಲಿ ಸೋಲುತ್ತಿದ್ದ ಕಾಳಿದಾಸ, ಧನಂಜಯನ ಗುರು ಮಾನತುಂಗರನ್ನು ಕರೆಸಲು ಕೇಳಿದ.",
        "Outargued, Kalidasa asked Bhoja to summon Dhananjaya’s teacher, Manatunga.",
        "कालिदास जवाब न दे सके। उन्होंने भोज से धनंजय के गुरु मानतुंग को बुलाने को कहा।",
      ),
    ),
    (
      ComicOverlayZone(0.328, 0.851, 0.658, 0.143),
      (
        "ಬರಲು ಒಪ್ಪಲಿಲ್ಲ. ಐದನೇ ಬಾರಿ ಭೋಜ ಬಲವಂತವಾಗಿ ತರಲು ಹೇಳಿದ.",
        "He declined. On the fifth summons, Bhoja ordered force.",
        "आचार्य नहीं आए। पाँचवीं बार भोज ने बलपूर्वक लाने को कहा।",
      ),
    ),
  ],
  // Page 3 upper.
  [
    (
      ComicOverlayZone(0.441, 0.007, 0.546, 0.226),
      (
        "ಗೇಲಿ ಮಾಡಿದರೂ ಮಾನತುಂಗರು ಮೌನವಾಗಿ ಪಂಚಪರಮೇಷ್ಠಿಗಳನ್ನು ಧ್ಯಾನಿಸಿದರು.",
        "Mocked at court, Manatunga stayed silent and meditated on the Panchaparameshthis.",
        "उपहास के बीच मानतुंग मौन रहे और पंचपरमेष्ठियों का ध्यान किया।",
      ),
    ),
    (
      ComicOverlayZone(0.342, 0.863, 0.633, 0.134),
      (
        "ಮೌನಕ್ಕೆ ಸಿಟ್ಟಾಗಿ ಭೋಜ ಬಂಧಿಸಿದ.",
        "Angered by his silence, Bhoja ordered his arrest.",
        "मौन से क्रोधित भोज ने उन्हें बंदी बनाने को कहा।",
      ),
    ),
  ],
  // Page 3 lower.
  [
    (
      ComicOverlayZone(0.139, 0.01, 0.753, 0.258),
      (
        "ನಲವತ್ತೆಂಟು ಬೀಗದ ಆವರಣಗಳಲ್ಲಿ ಆಚಾರ್ಯರಿಗೆ ಕಬ್ಬಿಣದ ಬೇಡಿ ಹಾಕಿದರು. ಮೂರು ದಿನ ಅವರು ಸಮಭಾವದಿಂದ ಇದ್ದರು.",
        "Chained behind forty-eight locked enclosures, Manatunga stayed calm and even-minded for three days.",
        "अड़तालीस बंद घेरों के भीतर मानतुंग को बेड़ियाँ पहनाई गईं। तीन दिन वे शांत और समभाव में रहे।",
      ),
    ),
  ],
  // Page 4 upper.
  [
    (
      ComicOverlayZone(0.011, 0.006, 0.562, 0.207),
      (
        "ನಾಲ್ಕನೇ ದಿನ ಮೊದಲ ತೀರ್ಥಂಕರ ಆದಿನಾಥರ ಅನಂತ ಗುಣಗಳ ಸ್ತುತಿ ರಚಿಸಿ ಪಠಿಸಿದರು.",
        "On day four he wrote and recited a hymn to the infinite virtues of Adinatha, the first Tirthankara.",
        "चौथे दिन उन्होंने प्रथम तीर्थंकर आदिनाथ के अनंत गुणों का स्तोत्र रचा और पढ़ा।",
      ),
    ),
    (
      ComicOverlayZone(0.011, 0.267, 0.31, 0.356),
      (
        "ದಿಗಂಬರ ಜೈನ ಪರಂಪರೆಯಲ್ಲಿ ಭಕ್ತಾಮರ ಸ್ತೋತ್ರಕ್ಕೆ ೪೮ ಪದ್ಯಗಳಿವೆ.",
        "Bhaktamara has 48 verses in Digambara Jain tradition.",
        "दिगंबर जैन परंपरा में भक्तामर स्तोत्र के ४८ पद हैं।",
      ),
    ),
  ],
  // Page 4 lower.
  [
    (
      ComicOverlayZone(0.199, 0.012, 0.721, 0.147),
      (
        "ಜೈನ ಪರಂಪರೆಯ ಕಥೆಯಂತೆ, ಪಠಣದಿಂದ ಬೇಡಿ, ಬೀಗ ಒಡೆದು ದ್ವಾರಗಳು ತೆರೆದವು.",
        "In Jain tradition, his recitation broke chains and locks and opened the gates.",
        "जैन परंपरा की कथा में उनके पाठ से बेड़ियाँ और ताले टूटे और द्वार खुल गए।",
      ),
    ),
    (
      ComicOverlayZone(0.566, 0.224, 0.334, 0.363),
      (
        "ಕಾವಲುಗಾರರು ಮತ್ತೆ ಬಂಧಿಸಿದರು. ಭೋಜ ಮೂರನೇ ಬಾರಿ ಬಂಧಿಸಿದ. ಪ್ರತಿ ಸಲವೂ ಬಿಡುಗಡೆ.",
        "Guards jailed him again. Bhoja ordered a third confinement. Each time he went free.",
        "पहरेदारों ने फिर बंद किया। भोज ने तीसरी बार बंदी बनाने को कहा। आचार्य हर बार मुक्त हुए।",
      ),
    ),
  ],
  // Page 5 upper.
  [
    (
      ComicOverlayZone(0.282, 0.008, 0.488, 0.22),
      (
        "ಮೂರನೇ ಸಲ ಮುಕ್ತರಾಗಿ ಸಭೆಗೆ ಬಂದರು. ಅವರ ತಪಕ್ಕೆ ಭೋಜನ ಆಸನ ಕಂಪಿಸಿತು.",
        "Freed a third time, he returned to court. His penance shook Bhoja’s throne.",
        "तीसरी बार छूटकर वे दरबार लौटे। उनके तप से भोज का सिंहासन काँपा।",
      ),
    ),
  ],
  // Page 5 lower.
  [
    (
      ComicOverlayZone(0.157, 0.007, 0.319, 0.237),
      (
        "ಭೋಜನಿಗೆ ಧೈರ್ಯ ಹೇಳಿ ಕಾಳಿದಾಸ ದೇವಿಯನ್ನು ಧ್ಯಾನಿಸಿದ.",
        "Kalidasa calmed Bhoja and invoked his goddess in meditation.",
        "कालिदास ने भोज को ढाढ़स दिया और ध्यान में अपनी देवी का स्मरण किया।",
      ),
    ),
    (
      ComicOverlayZone(0.406, 0.807, 0.316, 0.18),
      (
        "ಕಥೆಯಲ್ಲಿ ಕಾಳಿಕಾ (ಮಹಾಕಾಳಿ) ಪ್ರತ್ಯಕ್ಷಳಾದಳು.",
        "The tale says Kalika (Mahakali) appeared.",
        "कथा में कालिका (महाकाली) प्रकट हुईं।",
      ),
    ),
  ],
  // Page 6 upper.
  [
    (
      ComicOverlayZone(0.598, 0.007, 0.394, 0.148),
      (
        "ಆಚಾರ್ಯರ ತಪಸ್ಸಿಗೆ ಚಕ್ರೇಶ್ವರಿ ಬಂದಳು.",
        "His penance brought Chakreshwari.",
        "उनके तप से चक्रेश्वरी प्रकट हुईं।",
      ),
    ),
    (
      ComicOverlayZone(0.657, 0.626, 0.189, 0.239),
      (
        "ಅವಳು ಆದಿನಾಥರ ಶಾಸನ ದೇವತೆ.",
        "She guards Adinatha.",
        "वे आदिनाथ की शासनदेवी हैं।",
      ),
    ),
  ],
  // Page 6 lower.
  [
    (
      ComicOverlayZone(0.591, 0.007, 0.399, 0.203),
      (
        "ಆಚಾರ್ಯರ ರಕ್ಷಣೆಗೆ ಮಾತೆ ಹಾನಿ ತಡೆದಳು, ಅಹಿಂಸೆ ಕಲಿಸಿದಳು.",
        "Mathe protected him and taught ahimsa.",
        "आचार्य की रक्षा के लिए माता ने हानि से रोका और अहिंसा सिखाई।",
      ),
    ),
    (
      ComicOverlayZone(0.696, 0.62, 0.165, 0.25),
      ("ಕಾಳಿಕಾ ವ್ರತ ತೊಟ್ಟಳು.", "Kalika took the vow.", "कालिका ने व्रत लिया।"),
    ),
  ],
  // Page 7 upper.
  [
    (
      ComicOverlayZone(0.177, 0.008, 0.553, 0.272),
      (
        "ಮಾತೆಯ ಪ್ರಭಾವ ಕಂಡ ಕಾಳಿಕಾ ಕ್ಷಮೆ ಕೇಳಿ ಹೊರಟಳು. ತಪ್ಪರಿತ ಭೋಜ, ಕಾಳಿದಾಸ, ಸಭಿಕರೂ ಆಚಾರ್ಯರಲ್ಲಿ ಕ್ಷಮೆ ಕೇಳಿದರು.",
        "Awed by Mathe, Kalika sought forgiveness and left. Bhoja, Kalidasa and the court then saw their mistake and asked the Acharya to forgive them.",
        "माता का प्रभाव देखकर कालिका क्षमा माँगकर चली गईं। अपनी भूल समझकर भोज, कालिदास और सभासदों ने भी आचार्य से क्षमा माँगी।",
      ),
    ),
    (
      ComicOverlayZone(0.258, 0.847, 0.555, 0.147),
      (
        "ಸಂಯಮದ ಮಹತ್ವ ಅರಿತ ಭೋಜ ಜೈನ ಶ್ರಾವಕ ವ್ರತ ಪಡೆದನು.",
        "Bhoja valued restraint and accepted Jain lay vows.",
        "भोज ने संयम का महत्व समझा और जैन श्रावक के व्रत लिए।",
      ),
    ),
  ],
  // Page 7 lower.
  [
    (
      ComicOverlayZone(0.012, 0.011, 0.35, 0.234),
      (
        "ಇಂದಿಗೂ ಭಕ್ತರು ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸಿ ಭಕ್ತಾಮರ ಪಠಿಸುತ್ತಾರೆ.",
        "Devotees still recite Bhaktamara in praise of Adinatha.",
        "आज भी भक्त आदिनाथ की स्तुति में भक्तामर पढ़ते हैं।",
      ),
    ),
    (
      ComicOverlayZone(0.64, 0.008, 0.347, 0.292),
      (
        "ಕಷ್ಟದಲ್ಲಿ ಸಮತೆ ಇರಲಿ. ಅಹಿಂಸೆ, ಕ್ಷಮೆ, ವಿನಯ ಇರಲಿ. ಎಲ್ಲ ಜೀವಿಗಳಿಗೂ ದಯೆ ತೋರೋಣ.",
        "Stay calm in hardship. Practise nonviolence, forgiveness and humility. Care for all living beings.",
        "कठिनाई में शांत रहो। अहिंसा, क्षमा और विनम्रता अपनाओ। सभी जीवों पर दया करो।",
      ),
    ),
  ],
];

const _dialogue = {
  3: (
    zone: ComicOverlayZone(.015, .057, .446, .187),
    speaker: ('ಆಚಾರ್ಯ ಮಾನತುಂಗರು', 'Acharya Manatunga', 'आचार्य मानतुंग'),
    line: (
      'ನಾವು ಯಾರಿಂದಲೂ ಏನನ್ನೂ ಬೇಡುವುದಿಲ್ಲ.',
      'I ask nothing of anyone.',
      'मैं किसी से कुछ नहीं माँगता।',
    ),
    tail: BubbleTail.bottomLeft,
    tip: .53,
  ),
  8: (
    zone: ComicOverlayZone(.214, .793, .510, .205),
    speaker: ('ಭೋಜರಾಜ', 'Raja Bhoja', 'राजा भोज'),
    line: (
      'ಕಾಳಿದಾಸ, ಆಸನ ಕಂಪಿಸಿದೆ. ಪರಿಹಾರ ಹುಡುಕು!',
      'My throne is shaking, Kalidasa. Help!',
      'कालिदास, मेरा सिंहासन काँप रहा है। उपाय करो!',
    ),
    tail: BubbleTail.topLeft,
    tip: .10,
  ),
};
