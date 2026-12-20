import 'package:flutter/widgets.dart';

import '../lanchhana/catalog.dart';
import 'grove_config.dart';
import 'grove_content.dart';
import 'grove_regions.dart';

typedef _Candidate = (
  int,
  String,
  GroveCopy,
  GroveCopy,
  String,
  LanchhanaCategory,
  StationMechanic,
);

// Candidate expansion catalog (#5..#24). Every entry uses a verified,
// transparent illustration asset; production religious approval stays off
// until qualified Digambara Jain review and owner sign-off complete.
const List<_Candidate> _catalog = [
  (
    5,
    "sumatinatha",
    ("Sumatinatha", "ಸುಮತಿನಾಥರು", "सुमतिनाथ"),
    ("Chakva bird", "ಚಕ್ರವಾಕ ಪಕ್ಷಿ", "चकवा पक्षी"),
    "bird",
    LanchhanaCategory.animal,
    StationMechanic.floweringBush,
  ),
  (
    6,
    "padmaprabha",
    ("Padmaprabha", "ಪದ್ಮಪ್ರಭರು", "पद्मप्रभ"),
    ("Red lotus", "ಕೆಂಪು ಕಮಲ", "लाल कमल"),
    "redlotus",
    LanchhanaCategory.plant,
    StationMechanic.lotusWater,
  ),
  (
    7,
    "suparshvanatha",
    ("Suparshvanatha", "ಸುಪಾರ್ಶ್ವನಾಥರು", "सुपार्श्वनाथ"),
    ("Jain Swastika", "ಜೈನ ಸ್ವಸ್ತಿಕ", "जैन स्वस्तिक"),
    "legacy",
    LanchhanaCategory.traditional,
    StationMechanic.floweringArch,
  ),
  (
    8,
    "chandraprabha",
    ("Chandraprabha", "ಚಂದ್ರಪ್ರಭರು", "चंद्रप्रभ"),
    ("Crescent moon", "ಚಂದ್ರಕಲೆ", "अर्धचंद्र"),
    "crescent",
    LanchhanaCategory.celestial,
    StationMechanic.skyWindow,
  ),
  (
    9,
    "pushpadanta",
    (
      "Pushpadanta (Suvidhinatha)",
      "ಪುಷ್ಪದಂತರು (ಸುವಿಧಿನಾಥರು)",
      "पुष्पदंत (सुविधिनाथ)",
    ),
    ("Crocodile", "ಮೊಸಳೆ", "मगरमच्छ"),
    "crocodile",
    LanchhanaCategory.animal,
    StationMechanic.lotusWater,
  ),
  (
    10,
    "shitalanatha",
    ("Shitalanatha", "ಶೀತಲನಾಥರು", "शीतलनाथ"),
    ("Kalpavriksha tree", "ಕಲ್ಪವೃಕ್ಷ", "कल्पवृक्ष"),
    "kalpavriksha",
    LanchhanaCategory.plant,
    StationMechanic.floweringArch,
  ),
  (
    11,
    "shreyansanatha",
    ("Shreyansanatha", "ಶ್ರೇಯಾಂಸನಾಥರು", "श्रेयांसनाथ"),
    ("Rhinoceros", "ಘೇಂಡಾಮೃಗ", "गैंडा"),
    "rhinoceros",
    LanchhanaCategory.animal,
    StationMechanic.wildflowerVerge,
  ),
  (
    12,
    "vasupujya",
    ("Vasupujya", "ವಾಸುಪೂಜ್ಯರು", "वासुपूज्य"),
    ("Water buffalo", "ಎಮ್ಮೆ", "भैंसा"),
    "buffalo",
    LanchhanaCategory.animal,
    StationMechanic.woodenSlider,
  ),
  (
    13,
    "vimalanatha",
    ("Vimalanatha", "ವಿಮಲನಾಥರು", "विमलनाथ"),
    ("Wild boar", "ಕಾಡು ಹಂದಿ", "जंगली सूअर"),
    "legacy",
    LanchhanaCategory.animal,
    StationMechanic.floweringBranches,
  ),
  (
    14,
    "anantanatha",
    ("Anantanatha", "ಅನಂತನಾಥರು", "अनंतनाथ"),
    ("Porcupine", "ಮುಳ್ಳುಹಂದಿ", "साही"),
    "legacy",
    LanchhanaCategory.animal,
    StationMechanic.foliageCanopy,
  ),
  (
    15,
    "dharmanatha",
    ("Dharmanatha", "ಧರ್ಮನಾಥರು", "धर्मनाथ"),
    ("Vajra-Danda", "ವಜ್ರದಂಡ", "वज्रदंड"),
    "vajra",
    LanchhanaCategory.object,
    StationMechanic.floweringArch,
  ),
  (
    16,
    "shantinatha",
    ("Shantinatha", "ಶಾಂತಿನಾಥರು", "शांतिनाथ"),
    ("Deer", "ಜಿಂಕೆ", "हिरण"),
    "deer",
    LanchhanaCategory.animal,
    StationMechanic.floweringBranches,
  ),
  (
    17,
    "kunthunatha",
    ("Kunthunatha", "ಕುಂಥುನಾಥರು", "कुंथुनाथ"),
    ("Goat", "ಮೇಕೆ", "बकरा"),
    "goat",
    LanchhanaCategory.animal,
    StationMechanic.floweringBush,
  ),
  (
    18,
    "aranatha",
    ("Aranatha", "ಅರನಾಥರು", "अरनाथ"),
    ("Fish", "ಮೀನು", "मछली"),
    "fish",
    LanchhanaCategory.animal,
    StationMechanic.lotusWater,
  ),
  (
    19,
    "mallinatha",
    ("Mallinatha", "ಮಲ್ಲಿನಾಥರು", "मल्लिनाथ"),
    ("Kalasha", "ಕಲಶ", "कलश"),
    "kalasha",
    LanchhanaCategory.object,
    StationMechanic.floweringArch,
  ),
  (
    20,
    "munisuvrata",
    ("Munisuvrata", "ಮುನಿಸುವ್ರತರು", "मुनिसुव्रत"),
    ("Tortoise", "ಆಮೆ", "कछुआ"),
    "tortoise",
    LanchhanaCategory.animal,
    StationMechanic.lotusWater,
  ),
  (
    21,
    "naminatha",
    ("Naminatha", "ನಮಿನಾಥರು", "नमिनाथ"),
    ("Blue lotus", "ನೀಲಿ ಕಮಲ", "नीला कमल"),
    "bluelotus",
    LanchhanaCategory.plant,
    StationMechanic.floweringArch,
  ),
  (
    22,
    "neminatha",
    ("Neminatha", "ನೇಮಿನಾಥರು", "नेमिनाथ"),
    ("Conch shell", "ಶಂಖ", "शंख"),
    "conch",
    LanchhanaCategory.object,
    StationMechanic.copperShutters,
  ),
  (
    23,
    "parshvanatha",
    ("Parshvanatha", "ಪಾರ್ಶ್ವನಾಥರು", "पार्श्वनाथ"),
    ("Serpent", "ಹಾವು", "सर्प"),
    "snake",
    LanchhanaCategory.animal,
    StationMechanic.foliageCanopy,
  ),
  (
    24,
    "mahavira",
    ("Mahavira (Vardhamana)", "ಮಹಾವೀರರು (ವರ್ಧಮಾನರು)", "महावीर (वर्धमान)"),
    ("Lion", "ಸಿಂಹ", "सिंह"),
    "lion",
    LanchhanaCategory.animal,
    StationMechanic.wildflowerVerge,
  ),
];

const _enOrdinalWords = [
  'first',
  'second',
  'third',
  'fourth',
  'fifth',
  'sixth',
  'seventh',
  'eighth',
  'ninth',
  'tenth',
  'eleventh',
  'twelfth',
  'thirteenth',
  'fourteenth',
  'fifteenth',
  'sixteenth',
  'seventeenth',
  'eighteenth',
  'nineteenth',
  'twentieth',
  'twenty-first',
  'twenty-second',
  'twenty-third',
  'twenty-fourth',
];

const _enEmblemPhrases = <int, String>{
  5: 'the chakva bird',
  6: 'the red lotus',
  7: 'the sacred Jain Swastika',
  8: 'the crescent moon',
  9: 'the crocodile',
  10: 'the Kalpavriksha tree',
  11: 'the rhinoceros',
  12: 'the water buffalo',
  13: 'the wild boar',
  14: 'the porcupine',
  15: 'the vajra-danda (thunderbolt staff)',
  16: 'the deer',
  17: 'the goat',
  18: 'the fish',
  19: 'the kalasha (sacred water pot)',
  20: 'the tortoise',
  21: 'the blue lotus',
  22: 'the conch shell',
  23: 'the serpent',
  24: 'the lion',
};

const _knEmblemPhrases = <int, String>{
  5: 'ಚಕ್ರವಾಕ ಪಕ್ಷಿ',
  6: 'ಕೆಂಪು ಕಮಲ',
  7: 'ಪವಿತ್ರ ಜೈನ ಸ್ವಸ್ತಿಕ',
  8: 'ಚಂದ್ರಕಲೆ',
  9: 'ಮೊಸಳೆ',
  10: 'ಕಲ್ಪವೃಕ್ಷ',
  11: 'ಘೇಂಡಾಮೃಗ',
  12: 'ಎಮ್ಮೆ',
  13: 'ಕಾಡು ಹಂದಿ',
  14: 'ಮುಳ್ಳುಹಂದಿ',
  15: 'ವಜ್ರದಂಡ',
  16: 'ಜಿಂಕೆ',
  17: 'ಮೇಕೆ',
  18: 'ಮೀನು',
  19: 'ಕಲಶ',
  20: 'ಆಮೆ',
  21: 'ನೀಲಿ ಕಮಲ',
  22: 'ಶಂಖ',
  23: 'ಹಾವು',
  24: 'ಸಿಂಹ',
};

const _hiEmblemPhrases = <int, String>{
  5: 'चकवा पक्षी',
  6: 'लाल कमल',
  7: 'पवित्र जैन स्वस्तिक',
  8: 'अर्धचंद्र',
  9: 'मगरमच्छ',
  10: 'कल्पवृक्ष',
  11: 'गैंडा',
  12: 'भैंसा',
  13: 'जंगली सूअर',
  14: 'साही',
  15: 'वज्रदंड',
  16: 'हिरण',
  17: 'बकरा',
  18: 'मछली',
  19: 'कलश',
  20: 'कछुआ',
  21: 'नीला कमल',
  22: 'शंख',
  23: 'सर्प',
  24: 'सिंह',
};

const _knOrdinalWords = [
  'ಮೊದಲ',
  'ಎರಡನೇ',
  'ಮೂರನೇ',
  'ನಾಲ್ಕನೇ',
  'ಐದನೇ',
  'ಆರನೇ',
  'ಏಳನೇ',
  'ಎಂಟನೇ',
  'ಒಂಬತ್ತನೇ',
  'ಹತ್ತನೇ',
  'ಹನ್ನೊಂದನೇ',
  'ಹನ್ನೆರಡನೇ',
  'ಹದಿಮೂರನೇ',
  'ಹದಿನಾಲ್ಕನೇ',
  'ಹದಿನೈದನೇ',
  'ಹದಿನಾರನೇ',
  'ಹದಿನೇಳನೇ',
  'ಹದಿನೆಂಟನೇ',
  'ಹತ್ತೊಂಬತ್ತನೇ',
  'ಇಪ್ಪತ್ತನೇ',
  'ಇಪ್ಪತ್ತೊಂದನೇ',
  'ಇಪ್ಪತ್ತೆರಡನೇ',
  'ಇಪ್ಪತ್ತಮೂರನೇ',
  'ಇಪ್ಪತ್ತನಾಲ್ಕನೇ',
];

const _assets = 'assets/adventure/banyan_grove/';
const _portraitAnchors = [
  Offset(0.23, 0.73),
  Offset(0.73, 0.59),
  Offset(0.29, 0.39),
  Offset(0.72, 0.22),
];
const _sideways = (
  'Gently move the cover aside, or tap to look.',
  'ಹೊದಿಕೆಯನ್ನು ನಿಧಾನವಾಗಿ ಸರಿಸಿ ಅಥವಾ ನೋಡಲು ತಟ್ಟಿ.',
  'आवरण को धीरे से हटाएँ, या देखने के लिए टैप करें।',
);
const _lift = (
  'Gently slide up or down, or tap to look.',
  'ನಿಧಾನವಾಗಿ ಮೇಲೆ ಅಥವಾ ಕೆಳಗೆ ಸರಿಸಿ, ಅಥವಾ ನೋಡಲು ತಟ್ಟಿ.',
  'धीरे से ऊपर या नीचे सरकाएँ, या देखने के लिए टैप करें।',
);

final List<BanyanGroveRecord> banyanExpansionRecords = List.unmodifiable([
  for (final row in _catalog)
    if (row.$5.isNotEmpty) _record(row),
]);

BanyanGroveRecord _record(_Candidate row) {
  final (sequence, id, name, emblem, art, _, mechanic) = row;
  final anchor = _portraitAnchors[(sequence - 1) % 4];
  return BanyanGroveRecord(
    id: id,
    regionId: groveRegionIds[(sequence - 1) ~/ 4],
    sequence: sequence,
    name: name,
    shortName: name,
    lanchhana: emblem,
    sentence: (
      '${name.$1} is the ${_enOrdinalWords[sequence - 1]} Tirthankara. His Lanchhana is ${_enEmblemPhrases[sequence] ?? emblem.$1.toLowerCase()}.',
      '${name.$2} ${_knOrdinalWords[sequence - 1]} ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ${_knEmblemPhrases[sequence] ?? emblem.$2}.',
      '${name.$3} ${banyanHindiOrdinalOblique(sequence)} तीर्थंकर हैं। उनका लांछन ${_hiEmblemPhrases[sequence] ?? emblem.$3} है।',
    ),
    featureHint: forestCatalog[sequence - 1].observation,
    featureLabel: emblem,
    assetPath: art == 'legacy'
        ? forestCatalog[sequence - 1].illustration
        : '${_assets}emblem_$art.webp',
    mechanic: mechanic,
    mechanicPrompt: mechanic.verticalDrag ? _lift : _sideways,
    mechanicHint: mechanic.verticalDrag ? _lift : _sideways,
    spotlight: const Offset(0.52, 0.48),
    stationAnchor: anchor,
    trailAnchor: anchor,
    aspectRatio: 1.4,
  );
}

final Map<String, GroveStationConfig> expansionStationConfigs =
    Map.unmodifiable({
      for (final row in _catalog)
        if (row.$5.isNotEmpty) row.$2: _station(row),
    });

GroveStationConfig _station(_Candidate row) {
  final record = _record(row);
  final water = row.$7 == StationMechanic.lotusWater;
  return GroveStationConfig(
    recordId: record.id,
    category: row.$6,
    backgroundAsset: '$_assets${groveRegionBackdrop(record.regionId)}',
    pathWaypoints: const [Offset(0.20, 0.81), Offset(0.46, 0.86)],
    perchAnchor: switch (row.$7) {
      StationMechanic.lotusWater => const Offset(0.29, 0.76),
      StationMechanic.floweringArch ||
      StationMechanic.floweringBranches ||
      StationMechanic.skyWindow => const Offset(0.25, 0.41),
      _ => const Offset(0.30, 0.66),
    },
    revealPerchAnchor: const Offset(0.88, 0.84),
    groundShadowY: 0.82,
    shadowOpacity: row.$6 == LanchhanaCategory.animal ? 0.26 : 0,
    animalBottomPadding: 20,
    idleMotion: EmblemIdleMotion.none,
    flora: const [
      GroveFloraSpec(
        id: 'edge-bloom',
        anchor: Offset(0.88, 0.84),
        kind: GroveFloraKind.pinkHibiscus,
        scale: 0.86,
        foreground: true,
        isPerch: true,
        occludesButterfly: true,
      ),
    ],
    hasWaterShimmer: water,
    guidePrompt: record.mechanicPrompt,
    discoveredPrompt: record.sentence,
    nextStepPrompt: (
      'Follow the butterfly to the next observation.',
      'ಮುಂದಿನ ವೀಕ್ಷಣೆಗೆ ಚಿಟ್ಟೆಯನ್ನು ಅನುಸರಿಸಿ.',
      'अगले अवलोकन के लिए तितली के साथ चलें।',
    ),
  );
}

/// Authoritative entry for the complete 24-Tirthankara Discovery Album.
/// Uses the single shared catalog (never a duplicate hardcoded list).
class ForestAlbumEntry {
  const ForestAlbumEntry({
    required this.sequence,
    required this.id,
    required this.regionId,
    required this.name,
    required this.lanchhana,
    required this.sentence,
    this.record,
    this.artworkPending = false,
  });

  final int sequence;
  final String id;
  final String regionId;
  final GroveCopy name;
  final GroveCopy lanchhana;
  final GroveCopy sentence;
  final BanyanGroveRecord? record;
  final bool artworkPending;

  bool get playable => record != null && !artworkPending;
}

/// Returns all 24 Tirthankaras in canonical traditional sequence (1..24) from
/// the single authoritative catalog (`banyanGroveCandidateRecords` + `_catalog`).
/// Position #15 (Dharmanatha) uses the Vajra-Danda draft in private review.
/// Religious and artwork approval are still required before public release.
List<ForestAlbumEntry> get allTwentyFourAlbumEntries {
  final firstFour = <ForestAlbumEntry>[
    for (final rec in banyanGroveCandidateRecords)
      ForestAlbumEntry(
        sequence: rec.sequence,
        id: rec.id,
        regionId: rec.regionId,
        name: rec.name,
        lanchhana: rec.lanchhana,
        sentence: rec.sentence,
        record: rec,
      ),
  ];
  final byId = <String, BanyanGroveRecord>{
    for (final rec in banyanExpansionRecords) rec.id: rec,
  };
  final rest = <ForestAlbumEntry>[
    for (final row in _catalog)
      if (byId.containsKey(row.$2))
        ForestAlbumEntry(
          sequence: row.$1,
          id: row.$2,
          regionId: byId[row.$2]!.regionId,
          name: row.$3,
          lanchhana: row.$4,
          sentence: byId[row.$2]!.sentence,
          record: byId[row.$2],
        )
      else
        ForestAlbumEntry(
          sequence: row.$1,
          id: row.$2,
          regionId: groveRegionIds[(row.$1 - 1) ~/ 4],
          name: row.$3,
          lanchhana: row.$4,
          sentence: (
            '${row.$3.$1} is the ${_enOrdinalWords[row.$1 - 1]} Tirthankara. His Lanchhana is ${_enEmblemPhrases[row.$1] ?? row.$4.$1.toLowerCase()}. Illustration review is pending.',
            '${row.$3.$2} ${_knOrdinalWords[row.$1 - 1]} ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ${_knEmblemPhrases[row.$1] ?? row.$4.$2}. ಚಿತ್ರ ಪರಿಶೀಲನೆ ಬಾಕಿಯಿದೆ.',
            '${row.$3.$3} ${banyanHindiOrdinalOblique(row.$1)} तीर्थंकर हैं। उनका लांछन ${_hiEmblemPhrases[row.$1] ?? row.$4.$3} है। चित्र समीक्षा प्रतीक्षित है।',
          ),
          artworkPending: true,
        ),
  ];
  return List.unmodifiable(
    [...firstFour, ...rest]..sort((a, b) => a.sequence.compareTo(b.sequence)),
  );
}
