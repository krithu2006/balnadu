import '../models/story_page.dart';
import 'package:get/get.dart';

import 'parshvanath_translations.dart';

const String parshvanathProseArtFolder = 'assets/images/stories/parshvanath';

String _localized(String key) {
  final strings = parshvanathTextFor(Get.locale?.languageCode ?? 'en');
  return strings[key] ?? parshvanathEnglish[key] ?? key;
}

/// Emotional shape of each scene, read off the prose. The forest opens
/// playful, Kamatha's anger and the storm are tense, the Naga canopy is
/// majestic, and the meditation scenes are still.
const Map<int, SceneMood> _parshvanathMoods = {
  1: SceneMood.playful, // two brothers walking through the forest
  2: SceneMood.tense, // "Please do not cut that log" — Kamatha strikes anyway
  3: SceneMood.tense, // the injured snakes revealed inside the wood
  4: SceneMood.stillness, // the Namokar Mantra recited over them
  5: SceneMood.tense, // anger hardens into hatred that outlives him
  6: SceneMood.stillness, // Parshvanath renounces and enters deep meditation
  7: SceneMood.tense, // thunder, lightning and the storm Kamatha sends
  8: SceneMood.tense, // the tremor in the Naga realm; Padmavati remembers
  9: SceneMood.majestic, // Dharanendra spreads his hoods as a canopy
  10: SceneMood.majestic, // Padmavati raises the silver umbrella
  11: SceneMood.epiphany, // hatred is powerless; Kamatha asks forgiveness
  12: SceneMood.epiphany, // Kevala Jnana and the Samavasarana
  13: SceneMood.majestic, // Dharanendra and Padmavati as Yaksha and Yakshi
  14: SceneMood.stillness, // Padmavati remembered as a compassionate guardian
  15: SceneMood.joyful, // the victory of ahimsa closes the story
};

StoryPage _page({
  required int number,
  required String title,
  required String text,
  required StoryPageLayout layoutType,
}) {
  final filename = 'page_${number.toString().padLeft(2, '0')}.jpg';
  return StoryPage(
    imagePath: layoutType == StoryPageLayout.illustrated
        ? '$parshvanathProseArtFolder/$filename'
        : '',
    title: title,
    text: text,
    sceneDescription: title,
    mood: _parshvanathMoods[number] ?? SceneMood.majestic,
    layoutType: layoutType,
  );
}

/// The complete Parshvanath prose story. This source intentionally does not
/// reuse comic captions or any part of the retired 16-scene prose dataset.
List<StoryPage> parshvanathProsePages() => [
  _page(
    number: 1,
    title: _localized('parsh_p1_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p1_text'),
  ),
  _page(
    number: 2,
    title: _localized('parsh_p2_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p2_text'),
  ),
  _page(
    number: 3,
    title: _localized('parsh_p3_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p3_text'),
  ),
  _page(
    number: 4,
    title: _localized('parsh_p4_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p4_text'),
  ),
  _page(
    number: 5,
    title: _localized('parsh_p5_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p5_text'),
  ),
  _page(
    number: 6,
    title: _localized('parsh_p6_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p6_text'),
  ),
  _page(
    number: 7,
    title: _localized('parsh_p7_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p7_text'),
  ),
  _page(
    number: 8,
    title: _localized('parsh_p8_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p8_text'),
  ),
  _page(
    number: 9,
    title: _localized('parsh_p9_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p9_text'),
  ),
  _page(
    number: 10,
    title: _localized('parsh_p10_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p10_text'),
  ),
  _page(
    number: 11,
    title: _localized('parsh_p11_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p11_text'),
  ),
  _page(
    number: 12,
    title: _localized('parsh_p12_title'),
    layoutType: StoryPageLayout.illustrated,
    text: _localized('parsh_p12_text'),
  ),
  _page(
    number: 13,
    title: _localized('parsh_p13_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p13_text'),
  ),
  _page(
    number: 14,
    title: _localized('parsh_p14_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p14_text'),
  ),
  _page(
    number: 15,
    title: _localized('parsh_p15_title'),
    layoutType: StoryPageLayout.textOnly,
    text: _localized('parsh_p15_text'),
  ),
];
