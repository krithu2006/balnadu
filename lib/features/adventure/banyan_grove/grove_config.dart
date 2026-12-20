import 'package:flutter/widgets.dart';

import 'grove_content.dart';
import 'grove_expansion.dart';

/// Data-driven habitat & Lanchhana category model designed so future regions
/// (records 5–24, including **non-animal** Lanchhanas such as plants, objects,
/// or celestial emblems) plug into the exact same adventure engine without
/// rewriting screen or butterfly code.
enum LanchhanaCategory { animal, plant, object, celestial, traditional }

/// Optional species/emblem-specific idle motion. Only subtle, respectful
/// micro-motion is permitted for ordinary educational animal illustrations.
enum EmblemIdleMotion { none, gentleBreathing }

/// Normalized placement and visual styling for one interactive ordinary flower
/// or foliage cluster inside a forest scene (zero plucking, Ahimsa-safe).
class GroveFloraSpec {
  const GroveFloraSpec({
    required this.id,
    required this.anchor,
    required this.kind,
    this.scale = 1.0,
    this.foreground = false,
    this.occludesButterfly = false,
    this.isPerch = false,
    this.clueText,
  });

  final String id;
  final Offset anchor;
  final GroveFloraKind kind;
  final double scale;
  final bool foreground;
  final bool occludesButterfly;
  final bool isPerch;
  final GroveCopy? clueText;
}

enum GroveFloraKind {
  pinkHibiscus,
  yellowMarigold,
  whiteJasmine,
  purpleWildflower,
  waterLotus,
  leafySpray,
}

/// Data-driven configuration describing one Tirthankara–Lanchhana station's
/// habitat, butterfly route, ground contact, flora, and interactive challenge.
class GroveStationConfig {
  const GroveStationConfig({
    required this.recordId,
    required this.category,
    required this.backgroundAsset,
    required this.pathWaypoints,
    required this.perchAnchor,
    required this.revealPerchAnchor,
    required this.groundShadowY,
    this.shadowOpacity = 0.42,
    required this.animalBottomPadding,
    required this.idleMotion,
    required this.flora,
    required this.hasWaterShimmer,
    this.waterFlora = const [],
    required this.guidePrompt,
    required this.discoveredPrompt,
    required this.nextStepPrompt,
  });

  final String recordId;
  final LanchhanaCategory category;
  final String backgroundAsset;
  final List<Offset> pathWaypoints;
  final Offset perchAnchor;
  final Offset revealPerchAnchor;
  final double groundShadowY;
  final double shadowOpacity;
  final double animalBottomPadding;
  final EmblemIdleMotion idleMotion;
  final List<GroveFloraSpec> flora;
  final bool hasWaterShimmer;
  final List<GroveFloraSpec> waterFlora;
  final GroveCopy guidePrompt;
  final GroveCopy discoveredPrompt;
  final GroveCopy nextStepPrompt;
}

const String _kAssets = 'assets/adventure/banyan_grove/';

/// Configuration table for the **first four candidate records ONLY**.
///
/// Future expansion (records 5–24, after qualified religious review and owner
/// sign-off) adds entries to [banyanStationConfigs] and [banyanGroveCandidateRecords]
/// without duplicating station, butterfly, or journey widget logic.
const List<GroveStationConfig> banyanStationConfigs = <GroveStationConfig>[
  GroveStationConfig(
    recordId: 'adinatha',
    category: LanchhanaCategory.animal,
    backgroundAsset: '${_kAssets}bg_banyan_arch.webp',
    pathWaypoints: <Offset>[
      Offset(0.18, 0.78),
      Offset(0.32, 0.56),
      Offset(0.78, 0.34),
    ],
    perchAnchor: Offset(0.79, 0.34),
    revealPerchAnchor: Offset(0.76, 0.24),
    groundShadowY: 0.80,
    animalBottomPadding: 6,
    idleMotion: EmblemIdleMotion.none,
    hasWaterShimmer: false,
    flora: <GroveFloraSpec>[
      GroveFloraSpec(
        id: 'bull_left_jasmine',
        anchor: Offset(0.07, 0.88),
        kind: GroveFloraKind.whiteJasmine,
        scale: 0.78,
        foreground: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'bull_right_hibiscus',
        anchor: Offset(0.93, 0.91),
        kind: GroveFloraKind.pinkHibiscus,
        scale: 0.76,
        foreground: true,
        occludesButterfly: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'bull_spray_left',
        anchor: Offset(0.05, 0.56),
        kind: GroveFloraKind.leafySpray,
        scale: 0.88,
        foreground: true,
        occludesButterfly: true,
      ),
    ],
    guidePrompt: (
      'Tap the latch or swipe to open the leaf shutters.',
      'ಕೀಲನ್ನು ಮುಟ್ಟಿ ಅಥವಾ ಕವಾಟವನ್ನು ಎಳೆದು ತೆರೆಯಿರಿ.',
      'कुंडी छुएँ या पत्ते के पट खिसकाकर खोलें।',
    ),
    discoveredPrompt: (
      'First Tirthankara — Rishabhanatha, whose Lanchhana is the bull.',
      'ಮೊದಲ ತೀರ್ಥಂಕರರು — ಋಷಭನಾಥರು, ಅವರ ಲಾಂಛನ ಎತ್ತು.',
      'पहले तीर्थंकर — ऋषभनाथ, जिनका लांछन बैल है।',
    ),
    nextStepPrompt: (
      'Follow me to the riverbank for the second discovery!',
      'ಎರಡನೇ ತಾಣಕ್ಕಾಗಿ ನನ್ನೊಂದಿಗೆ ಹೊಳೆಯ ತೀರಕ್ಕೆ ಬನ್ನಿ!',
      'दूसरे पड़ाव के लिए मेरे साथ नदी किनारे चलें!',
    ),
  ),
  GroveStationConfig(
    recordId: 'ajitanatha',
    category: LanchhanaCategory.animal,
    backgroundAsset: '${_kAssets}bg_riverside_bank.webp',
    pathWaypoints: <Offset>[
      Offset(0.16, 0.72),
      Offset(0.34, 0.50),
      Offset(0.20, 0.32),
    ],
    perchAnchor: Offset(0.20, 0.32),
    revealPerchAnchor: Offset(0.24, 0.25),
    groundShadowY: 0.76,
    animalBottomPadding: 14,
    idleMotion: EmblemIdleMotion.none,
    hasWaterShimmer: true,
    waterFlora: <GroveFloraSpec>[
      GroveFloraSpec(
        id: 'river_lotus_left',
        anchor: Offset(0.14, 0.90),
        kind: GroveFloraKind.waterLotus,
        scale: 0.92,
        foreground: true,
      ),
      GroveFloraSpec(
        id: 'river_lotus_right',
        anchor: Offset(0.86, 0.92),
        kind: GroveFloraKind.waterLotus,
        scale: 0.84,
        foreground: true,
      ),
    ],
    flora: <GroveFloraSpec>[
      GroveFloraSpec(
        id: 'ele_purple_bank',
        anchor: Offset(0.92, 0.78),
        kind: GroveFloraKind.purpleWildflower,
        scale: 0.82,
        foreground: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'ele_spray_right',
        anchor: Offset(0.95, 0.42),
        kind: GroveFloraKind.leafySpray,
        scale: 0.85,
        foreground: true,
        occludesButterfly: true,
      ),
    ],
    guidePrompt: (
      'Slide the carved knob across the riverbank rail.',
      'ಮರದ ಹಿಡಿಕೆಯನ್ನು ಪಟ್ಟಿಯ ಮೇಲೆ ಜಾರಿಸಿ.',
      'लकड़ी की घुंडी को पट्टी पर दाईं ओर खिसकाएँ।',
    ),
    discoveredPrompt: (
      'Second Tirthankara — Ajitanatha, whose Lanchhana is the elephant.',
      'ಎರಡನೇ ತೀರ್ಥಂಕರರು — ಅಜಿತನಾಥರು, ಅವರ ಲಾಂಛನ ಆನೆ.',
      'दूसरे तीर्थंकर — अजितनाथ, जिनका लांछन हाथी है।',
    ),
    nextStepPrompt: (
      'Let us fly to the sunlit meadow arch next!',
      'ಈಗ ಬಿಸಿಲಿನ ಹುಲ್ಲುಗಾವಲಿನ ಕಮಾನಿನತ್ತ ಹಾರೋಣ!',
      'अब धूप भरे घास के मैदान वाले मेहराब चलें!',
    ),
  ),
  GroveStationConfig(
    recordId: 'sambhavanatha',
    category: LanchhanaCategory.animal,
    backgroundAsset: '${_kAssets}bg_meadow_arch.webp',
    pathWaypoints: <Offset>[
      Offset(0.20, 0.74),
      Offset(0.48, 0.52),
      Offset(0.80, 0.34),
    ],
    perchAnchor: Offset(0.80, 0.34),
    revealPerchAnchor: Offset(0.84, 0.26),
    groundShadowY: 0.86,
    animalBottomPadding: 2,
    idleMotion: EmblemIdleMotion.none,
    hasWaterShimmer: false,
    flora: <GroveFloraSpec>[
      GroveFloraSpec(
        id: 'horse_marigold_left',
        anchor: Offset(0.08, 0.88),
        kind: GroveFloraKind.yellowMarigold,
        scale: 0.80,
        foreground: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'horse_purple_right',
        anchor: Offset(0.92, 0.88),
        kind: GroveFloraKind.purpleWildflower,
        scale: 0.82,
        foreground: true,
        isPerch: true,
      ),
    ],
    guidePrompt: (
      'Swing the copper leaf screen gently aside.',
      'ತಾಮ್ರದ ಎಲೆಯ ಪರದೆಯನ್ನು ನಿಧಾನವಾಗಿ ಸರಿಸಿ.',
      'ताँबे के पत्तीदार परदे को धीरे से खोलें।',
    ),
    discoveredPrompt: (
      'Third Tirthankara — Sambhavanatha, whose Lanchhana is the horse.',
      'ಮೂರನೇ ತೀರ್ಥಂಕರರು — ಸಂಭವನಾಥರು, ಅವರ ಲಾಂಛನ ಕುದುರೆ.',
      'तीसरे तीर्थंकर — संभवनाथ, जिनका लांछन घोड़ा है।',
    ),
    nextStepPrompt: (
      'Up into the sunny banyan canopy for the fourth!',
      'ನಾಲ್ಕನೇ ತಾಣಕ್ಕಾಗಿ ಮೇಲಿನ ಆಲದ ಮರದ ನೆರಳಿಗೆ ಹೋಗೋಣ!',
      'चौथे पड़ाव के लिए ऊपर धूप भरी डालियों में चलें!',
    ),
  ),
  GroveStationConfig(
    recordId: 'abhinandana',
    category: LanchhanaCategory.animal,
    backgroundAsset: '${_kAssets}bg_woodland_canopy.webp',
    pathWaypoints: <Offset>[
      Offset(0.16, 0.68),
      Offset(0.50, 0.42),
      Offset(0.80, 0.34),
    ],
    perchAnchor: Offset(0.80, 0.34),
    revealPerchAnchor: Offset(0.80, 0.24),
    groundShadowY: 0.66,
    shadowOpacity: 0.20,
    animalBottomPadding: 14,
    idleMotion: EmblemIdleMotion.none,
    hasWaterShimmer: false,
    flora: <GroveFloraSpec>[
      GroveFloraSpec(
        id: 'monkey_hibiscus_left',
        anchor: Offset(0.08, 0.74),
        kind: GroveFloraKind.pinkHibiscus,
        scale: 0.80,
        foreground: true,
        occludesButterfly: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'monkey_jasmine_right',
        anchor: Offset(0.92, 0.70),
        kind: GroveFloraKind.whiteJasmine,
        scale: 0.82,
        foreground: true,
        isPerch: true,
      ),
      GroveFloraSpec(
        id: 'monkey_spray_top',
        anchor: Offset(0.06, 0.30),
        kind: GroveFloraKind.leafySpray,
        scale: 0.82,
        foreground: true,
        occludesButterfly: true,
      ),
    ],
    guidePrompt: (
      'Gently part the hanging banyan leaves.',
      'ನೇತಾಡುವ ಆಲದ ಎಲೆಗಳನ್ನು ನಿಧಾನವಾಗಿ ಸರಿಸಿ.',
      'लटकती बरगद की पत्तियों को धीरे से हटाएँ।',
    ),
    discoveredPrompt: (
      'Fourth Tirthankara — Abhinandananatha, whose Lanchhana is the monkey.',
      'ನಾಲ್ಕನೇ ತೀರ್ಥಂಕರರು — ಅಭಿನಂದನನಾಥರು, ಅವರ ಲಾಂಛನ ಕೋತಿ.',
      'चौथे तीर्थंकर — अभिनंदननाथ, जिनका लांछन बंदर है।',
    ),
    nextStepPrompt: (
      'Ready to weave and recall?',
      'ಈಗ ಜೋಡಿಸಿ ನೆನಪಿಸಿಕೊಳ್ಳೋಣವೇ?',
      'अब मिलान और याद जाँच करें?',
    ),
  ),
];

GroveStationConfig groveStationConfigFor(BanyanGroveRecord record) =>
    expansionStationConfigs[record.id] ??
    banyanStationConfigs.firstWhere((c) => c.recordId == record.id);
