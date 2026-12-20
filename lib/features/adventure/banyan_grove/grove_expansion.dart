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

// Rows with no inspected illustration stay out of both regional play and recall.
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
    ("Traditional Jain swastika", "ಜೈನ ಸ್ವಸ್ತಿಕ", "जैन स्वस्तिक"),
    "legacy",
    LanchhanaCategory.traditional,
    StationMechanic.floweringArch,
  ),
  (
    8,
    "chandraprabha",
    ("Chandraprabha", "ಚಂದ್ರಪ್ರಭರು", "चन्द्रप्रभ"),
    ("Crescent moon", "ಚಂದ್ರಕಲೆ", "अर्धचन्द्र"),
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
      "पुष्पदन्त (सुविधिनाथ)",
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
    ("Kalpavriksha", "ಕಲ್ಪವೃಕ್ಷ", "कल्पवृक्ष"),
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
    ("Buffalo", "ಎಮ್ಮೆ", "भैंसा"),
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
    ("Anantanatha", "ಅನಂತನಾಥರು", "अनन्तनाथ"),
    ("Porcupine", "ಮುಳ್ಳುಹಂದಿ", "साही"),
    "legacy",
    LanchhanaCategory.animal,
    StationMechanic.foliageCanopy,
  ),
  (
    15,
    "dharmanatha",
    ("Dharmanatha", "ಧರ್ಮನಾಥರು", "धर्मनाथ"),
    ("Vajra", "ವಜ್ರ", "वज्र"),
    "",
    LanchhanaCategory.object,
    StationMechanic.floweringArch,
  ),
  (
    16,
    "shantinatha",
    ("Shantinatha", "ಶಾಂತಿನಾಥರು", "शान्तिनाथ"),
    ("Deer", "ಜಿಂಕೆ", "हिरण"),
    "deer",
    LanchhanaCategory.animal,
    StationMechanic.floweringBranches,
  ),
  (
    17,
    "kunthunatha",
    ("Kunthunatha", "ಕುಂಥುನಾಥರು", "कुन्थुनाथ"),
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
    ("Conch", "ಶಂಖ", "शंख"),
    "conch",
    LanchhanaCategory.object,
    StationMechanic.copperShutters,
  ),
  (
    23,
    "parshvanatha",
    ("Parshvanatha", "ಪಾರ್ಶ್ವನಾಥರು", "पार्श्वनाथ"),
    ("Snake", "ಹಾವು", "सर्प"),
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
      '${name.$1} is Tirthankara $sequence. The Lanchhana is ${emblem.$1}.',
      '${name.$2} $sequenceನೇ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ${emblem.$2}.',
      '${name.$3} ${banyanOrdinal(sequence).$3} तीर्थंकर हैं। उनका लांछन ${emblem.$3} है।',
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
/// Position #15 (Dharmanatha) stays explicitly marked `artworkPending: true`
/// without exposing any unreviewed asset.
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
            '${row.$3.$1} is Tirthankara ${row.$1}. His Lanchhana is the ${row.$4.$1.toLowerCase()}. Illustration is awaiting religious review.',
            '${row.$3.$2} ${row.$1}ನೇ ತೀರ್ಥಂಕರರು. ಅವರ ಲಾಂಛನ ${row.$4.$2}. ಚಿತ್ರ ಧಾರ್ಮಿಕ ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ.',
            '${row.$3.$3} ${banyanOrdinal(row.$1).$3} तीर्थंकर हैं। उनका लांछन ${row.$4.$3} है। चित्र धार्मिक समीक्षा में है।',
          ),
          artworkPending: true,
        ),
  ];
  return List.unmodifiable(
    [...firstFour, ...rest]..sort((a, b) => a.sequence.compareTo(b.sequence)),
  );
}
