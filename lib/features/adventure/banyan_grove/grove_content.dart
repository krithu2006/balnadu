import 'package:flutter/widgets.dart';

import 'access.dart';
import 'grove_expansion.dart';

const banyanFirstRegionId = 'banyan-grove';

/// `(English, Kannada, Hindi)` triple for live localized Flutter text.
typedef GroveCopy = (String, String, String);

String groveText(GroveCopy copy, String languageCode) => switch (languageCode) {
  'kn' => copy.$2,
  'hi' => copy.$3,
  _ => copy.$1,
};

/// Physical interaction style used at each of the four forest stations.
enum StationMechanic {
  /// Copper latch releases dual hinged wooden leaf shutters.
  copperShutters,

  /// Carved wooden knob slides horizontally along a timber rail.
  woodenSlider,

  /// Hinged copper lattice screen swings open around its left pivot.
  copperScreen,

  /// Curved leafy canopy curtains part left and right.
  foliageCanopy,
  floweringBush,
  floweringBranches,
  wildflowerVerge,
  lotusWater,
  floweringArch,
  skyWindow;

  bool get usesFlowerCover => switch (this) {
    floweringBush ||
    floweringBranches ||
    wildflowerVerge ||
    lotusWater ||
    floweringArch ||
    skyWindow => true,
    _ => false,
  };

  bool get verticalDrag => this == lotusWater || this == skyWindow;
}

/// One candidate Banyan Grove educational record (records 1–4 only).
class BanyanGroveRecord {
  const BanyanGroveRecord({
    required this.id,
    this.regionId = banyanFirstRegionId,
    required this.sequence,
    required this.name,
    required this.shortName,
    required this.lanchhana,
    required this.sentence,
    required this.featureHint,
    required this.featureLabel,
    required this.assetPath,
    required this.mechanic,
    required this.mechanicPrompt,
    required this.mechanicHint,
    required this.spotlight,
    required this.stationAnchor,
    required this.trailAnchor,
    required this.aspectRatio,
  });

  final String id;
  final String regionId;
  final int sequence;
  final GroveCopy name;
  final GroveCopy shortName;
  final GroveCopy lanchhana;
  final GroveCopy sentence;
  final GroveCopy featureHint;
  final GroveCopy featureLabel;
  final String assetPath;
  final StationMechanic mechanic;
  final GroveCopy mechanicPrompt;
  final GroveCopy mechanicHint;

  /// Normalized (0..1) focus ring location on the trimmed animal illustration.
  final Offset spotlight;

  /// Normalized (0..1) placement inside the forest clearing map plate.
  final Offset stationAnchor;

  /// Normalized (0..1) placement along the curved sequence trail plate.
  final Offset trailAnchor;

  /// Natural width / height hint for reserved geometry before decode.
  final double aspectRatio;
}

/// Exact four candidate records approved for PRIVATE REVIEW ONLY.
/// Production builds keep [banyanReligiousContentApproved] = false and
/// [banyanActiveReviewRecordIds] = empty, so these are never exposed in
/// normal builds.
const List<BanyanGroveRecord> banyanGroveCandidateRecords = <BanyanGroveRecord>[
  BanyanGroveRecord(
    id: 'adinatha',
    sequence: 1,
    name: (
      'Rishabhanatha (Adinatha)',
      'ಋಷಭನಾಥರು (ಆದಿನಾಥರು)',
      'ऋषभनाथ (आदिनाथ)',
    ),
    shortName: ('Rishabhanatha', 'ಋಷಭನಾಥರು', 'ऋषभनाथ'),
    lanchhana: ('Bull', 'ಎತ್ತು', 'बैल'),
    sentence: (
      'Rishabhanatha (Adinatha) is the first Tirthankara. His Lanchhana is the bull. Look for the bull’s hump and horns.',
      'ಋಷಭನಾಥರು (ಆದಿನಾಥರು) ಮೊದಲ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ಎತ್ತು. ಎತ್ತಿನ ಗೂನು ಮತ್ತು ಕೊಂಬುಗಳನ್ನು ಗಮನಿಸಿ.',
      'ऋषभनाथ (आदिनाथ) पहले तीर्थंकर हैं। उनका लांछन बैल है। बैल का कूबड़ और सींग देखिए।',
    ),
    featureHint: (
      'Look for the hump and upward horns.',
      'ಗೂನು ಮತ್ತು ಮೇಲ್ಮುಖ ಕೊಂಬುಗಳನ್ನು ಗಮನಿಸಿ.',
      'कूबड़ और ऊपर मुड़े सींग देखिए।',
    ),
    featureLabel: ('Hump & horns', 'ಗೂನು ಮತ್ತು ಕೊಂಬುಗಳು', 'कूबड़ और सींग'),
    assetPath: 'assets/adventure/banyan_grove/adinatha_bull.webp',
    mechanic: StationMechanic.copperShutters,
    mechanicPrompt: (
      'Open the leaf shutters',
      'ಎಲೆಯ ಕವಾಟ ತೆರೆಯಿರಿ',
      'पत्ती के पट खोलें',
    ),
    mechanicHint: (
      'Tap the copper latch between the shutters.',
      'ಕವಾಟಗಳ ನಡುವಿನ ತಾಮ್ರದ ಕೀಲನ್ನು ಮುಟ್ಟಿ.',
      'पटों के बीच की ताँबे की कुंडी छुएँ।',
    ),
    spotlight: Offset(0.41, 0.23),
    stationAnchor: Offset(0.24, 0.56),
    trailAnchor: Offset(0.22, 0.68),
    aspectRatio: 1.32,
  ),
  BanyanGroveRecord(
    id: 'ajitanatha',
    sequence: 2,
    name: ('Ajitanatha', 'ಅಜಿತನಾಥರು', 'अजितनाथ'),
    shortName: ('Ajitanatha', 'ಅಜಿತನಾಥರು', 'अजितनाथ'),
    lanchhana: ('Elephant', 'ಆನೆ', 'हाथी'),
    sentence: (
      'Ajitanatha is the second Tirthankara. His Lanchhana is the elephant. Look for the elephant’s long trunk.',
      'ಅಜಿತನಾಥರು ಎರಡನೇ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ಆನೆ. ಆನೆಯ ಉದ್ದನೆಯ ಸೊಂಡಿಲನ್ನು ಗಮನಿಸಿ.',
      'अजितनाथ दूसरे तीर्थंकर हैं। उनका लांछन हाथी है। हाथी की लंबी सूँड़ देखिए।',
    ),
    featureHint: (
      'Look for the long curled trunk.',
      'ಉದ್ದನೆಯ ಬಾಗಿದ ಸೊಂಡಿಲನ್ನು ಗಮನಿಸಿ.',
      'लंबी मुड़ी हुई सूँड़ देखिए।',
    ),
    featureLabel: ('Long trunk', 'ಉದ್ದನೆಯ ಸೊಂಡಿಲು', 'लंबी सूँड़'),
    assetPath: 'assets/adventure/banyan_grove/ajitanatha_elephant.webp',
    mechanic: StationMechanic.woodenSlider,
    mechanicPrompt: (
      'Slide the wooden knob',
      'ಮರದ ಹಿಡಿಕೆ ಜಾರಿಸಿ',
      'लकड़ी की घुंडी खिसकाएँ',
    ),
    mechanicHint: (
      'Drag or tap the carved knob across the rail.',
      'ಮರದ ಹಿಡಿಕೆಯನ್ನು ಜಾರಿಸಿ ಅಥವಾ ಮುಟ್ಟಿ.',
      'लकड़ी की घुंडी को पट्टी पर खिसकाएँ या छुएँ।',
    ),
    spotlight: Offset(0.67, 0.62),
    stationAnchor: Offset(0.71, 0.49),
    trailAnchor: Offset(0.73, 0.54),
    aspectRatio: 1.52,
  ),
  BanyanGroveRecord(
    id: 'sambhavanatha',
    sequence: 3,
    name: ('Sambhavanatha', 'ಸಂಭವನಾಥರು', 'संभवनाथ'),
    shortName: ('Sambhavanatha', 'ಸಂಭವನಾಥರು', 'संभवनाथ'),
    lanchhana: ('Horse', 'ಕುದುರೆ', 'घोड़ा'),
    sentence: (
      'Sambhavanatha is the third Tirthankara. His Lanchhana is the horse. Notice the horse’s mane and hooves.',
      'ಸಂಭವನಾಥರು ಮೂರನೇ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ಕುದುರೆ. ಕುದುರೆಯ ಕೇಸರ ಮತ್ತು ಗೊರಸುಗಳನ್ನು ಗಮನಿಸಿ.',
      'संभवनाथ तीसरे तीर्थंकर हैं। उनका लांछन घोड़ा है। घोड़े की अयाल और खुर देखिए।',
    ),
    featureHint: (
      'Notice the flowing mane and hooves.',
      'ಕೇಸರ ಮತ್ತು ಗೊರಸುಗಳನ್ನು ಗಮನಿಸಿ.',
      'अयाल और खुर देखिए।',
    ),
    featureLabel: ('Mane & hooves', 'ಕೇಸರ ಮತ್ತು ಗೊರಸುಗಳು', 'अयाल और खुर'),
    assetPath: 'assets/adventure/banyan_grove/sambhavanatha_horse.webp',
    mechanic: StationMechanic.copperScreen,
    mechanicPrompt: (
      'Open the copper screen',
      'ತಾಮ್ರದ ಪರದೆ ತೆರೆಯಿರಿ',
      'ताँबे का परदा खोलें',
    ),
    mechanicHint: (
      'Tap the handle on the copper lattice screen.',
      'ತಾಮ್ರದ ಪರದೆಯ ಹಿಡಿಕೆಯನ್ನು ಮುಟ್ಟಿ.',
      'ताँबे के जालीदार परदे का कुंडा छुएँ।',
    ),
    spotlight: Offset(0.33, 0.23),
    stationAnchor: Offset(0.31, 0.35),
    trailAnchor: Offset(0.28, 0.39),
    aspectRatio: 1.50,
  ),
  BanyanGroveRecord(
    id: 'abhinandana',
    sequence: 4,
    name: ('Abhinandananatha', 'ಅಭಿನಂದನನಾಥರು', 'अभिनंदननाथ'),
    shortName: ('Abhinandananatha', 'ಅಭಿನಂದನನಾಥರು', 'अभिनंदननाथ'),
    lanchhana: ('Monkey', 'ಕೋತಿ', 'बंदर'),
    sentence: (
      'Abhinandananatha is the fourth Tirthankara. His Lanchhana is the monkey. Notice the monkey’s hands and tail.',
      'ಅಭಿನಂದನನಾಥರು ನಾಲ್ಕನೇ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ಕೋತಿ. ಕೋತಿಯ ಕೈಗಳು ಮತ್ತು ಬಾಲವನ್ನು ಗಮನಿಸಿ.',
      'अभिनंदननाथ चौथे तीर्थंकर हैं। उनका लांछन बंदर है। बंदर के हाथ और पूँछ देखिए।',
    ),
    featureHint: (
      'Notice the grasping hands and curved tail.',
      'ಹಿಡಿಯುವ ಕೈಗಳು ಮತ್ತು ಬಾಗಿದ ಬಾಲವನ್ನು ಗಮನಿಸಿ.',
      'पकड़ने वाले हाथ और मुड़ी पूँछ देखिए।',
    ),
    featureLabel: ('Hands & tail', 'ಕೈಗಳು ಮತ್ತು ಬಾಲ', 'हाथ और पूँछ'),
    assetPath: 'assets/adventure/banyan_grove/abhinandana_monkey.webp',
    mechanic: StationMechanic.foliageCanopy,
    mechanicPrompt: (
      'Part the leafy canopy',
      'ಎಲೆಗಳ ಪರದೆಯನ್ನು ಸರಿಸಿ',
      'पत्तों का पर्दा हटाएँ',
    ),
    mechanicHint: (
      'Tap between the leaves to look inside.',
      'ಒಳಗೆ ನೋಡಲು ಎಲೆಗಳ ನಡುವೆ ಮುಟ್ಟಿ.',
      'भीतर देखने के लिए पत्तों के बीच छुएँ।',
    ),
    spotlight: Offset(0.73, 0.80),
    stationAnchor: Offset(0.67, 0.25),
    trailAnchor: Offset(0.68, 0.25),
    aspectRatio: 1.33,
  ),
];

/// Returns only records permitted in the current build configuration.
/// Empty in default production builds and Adventure-only builds.
List<BanyanGroveRecord> get activeBanyanGroveRecords => [
  ...banyanGroveCandidateRecords.where(
    (record) => banyanActiveReviewRecordIds.contains(record.id),
  ),
  if (banyanExpansionReview) ...banyanExpansionRecords,
];

/// Shared respectful educational framing (never equates animal with Tirthankara).
const GroveCopy banyanLanchhanaIntro = (
  'A Lanchhana is an identifying emblem associated with a Tirthankara. Looking carefully at its illustration helps us recognize it with respect.',
  'ಲಾಂಛನವು ತೀರ್ಥಂಕರರಿಗೆ ಸಂಬಂಧಿಸಿದ ಗುರುತಿನ ಚಿಹ್ನೆ. ಅದರ ಚಿತ್ರವನ್ನು ಗೌರವದಿಂದ ಗಮನಿಸಿದಾಗ ಸುಲಭವಾಗಿ ಗುರುತಿಸಬಹುದು.',
  'लांछन किसी तीर्थंकर से जुड़ा पहचान-चिह्न है। उसके चित्र को आदरपूर्वक देखने से हम उसे आसानी से पहचान सकते हैं।',
);

const GroveCopy banyanAidDisclaimer = (
  'This illustration is an educational aid for recognizing the emblem.',
  'ಈ ಚಿತ್ರವು ಲಾಂಛನವನ್ನು ಗುರುತಿಸಲು ನೆರವಾಗುವ ಕಲಿಕಾ ಸಾಧನವಾಗಿದೆ.',
  'यह चित्र लांछन को पहचानने में सहायक एक शैक्षिक माध्यम है।',
);

const GroveCopy banyanReviewBanner = (
  'Private review build · Pending Digambara approval',
  'ಖಾಸಗಿ ಪರಿಶೀಲನೆ · ದಿಗಂಬರ ಅನುಮೋದನೆ ಬಾಕಿ',
  'निजी समीक्षा संस्करण · दिगंबर स्वीकृति शेष',
);

const _hindiOrdinals = [
  'पहला',
  'दूसरा',
  'तीसरा',
  'चौथा',
  'पाँचवाँ',
  'छठा',
  'सातवाँ',
  'आठवाँ',
  'नौवाँ',
  'दसवाँ',
  'ग्यारहवाँ',
  'बारहवाँ',
  'तेरहवाँ',
  'चौदहवाँ',
  'पंद्रहवाँ',
  'सोलहवाँ',
  'सत्रहवाँ',
  'अठारहवाँ',
  'उन्नीसवाँ',
  'बीसवाँ',
  'इक्कीसवाँ',
  'बाईसवाँ',
  'तेईसवाँ',
  'चौबीसवाँ',
];

GroveCopy banyanOrdinal(int sequence) {
  final suffix = switch ((sequence % 100, sequence % 10)) {
    (>= 11 && <= 13, _) => 'th',
    (_, 1) => 'st',
    (_, 2) => 'nd',
    (_, 3) => 'rd',
    _ => 'th',
  };
  final hindi = sequence >= 1 && sequence <= _hindiOrdinals.length
      ? _hindiOrdinals[sequence - 1]
      : '$sequence';
  return ('$sequence$suffix', '$sequenceನೇ', hindi);
}

String banyanHindiOrdinalOblique(int sequence) {
  final ordinal = banyanOrdinal(sequence).$3;
  if (ordinal.endsWith('वाँ')) {
    return '${ordinal.substring(0, ordinal.length - 2)}ें';
  }
  if (ordinal.endsWith('ा')) {
    return '${ordinal.substring(0, ordinal.length - 1)}े';
  }
  return ordinal;
}

const GroveCopy banyanTitle = ('Banyan Grove', 'ಆಲದ ತೋಪು', 'बरगद उपवन');
const GroveCopy banyanSubtitle = ('Lanchhana Forest', 'ಲಾಂಛನಗಳ ವನ', 'लांछन वन');
const GroveCopy banyanAlbumTitle = (
  'Discovery Album',
  'ಅನ್ವೇಷಣೆಯ ಪುಸ್ತಕ',
  'खोज की किताब',
);
const GroveCopy banyanPracticeLabel = ('Practice', 'ಅಭ್ಯಾಸ', 'अभ्यास');
const GroveCopy banyanMatchLabel = ('Match', 'ಜೋಡಿಸಿ', 'मिलान');
const GroveCopy banyanTrailLabel = ('Trail', 'ಹಾದಿ', 'राह');
const GroveCopy banyanAssessLabel = (
  'Recall Check',
  'ನೆನಪು ಪರೀಕ್ಷೆ',
  'याद जाँच',
);
const GroveCopy banyanHintLabel = ('Hint', 'ಸುಳಿವು', 'संकेत');
const GroveCopy banyanBackLabel = ('Back', 'ಹಿಂದಕ್ಕೆ', 'वापस');
const GroveCopy banyanContinueLabel = ('Continue', 'ಮುಂದುವರಿಸಿ', 'आगे बढ़ें');
const GroveCopy banyanCloseLabel = ('Close', 'ಮುಚ್ಚಿ', 'बंद करें');
const GroveCopy banyanUndoLabel = ('Undo', 'ಹಿಂದಿರುಗಿಸಿ', 'पूर्ववत');
