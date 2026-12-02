import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'padmavathi_hombucha_lettering.dart';
import 'padmavathi_hombucha_translations.dart';

const padmavathiHombuchaId = 'padmavathi_hombucha';
const _art = 'assets/stories/$padmavathiHombuchaId';
const _cover = '$_art/cover.png';

// Scene numbers exclude the cover and correspond to the comic filenames.
const _illustrations = <int, (String, double)>{
  1: ('story/prayer.png', 3 / 2),
  2: ('story/crane_dream.png', 1672 / 941),
  3: ('story/jinadattas_birth.png', 3 / 2),
  7: ('story/royal_council.jpg', 4 / 3),
  8: ('story/lemon_basket.png', 3 / 2),
  10: ('story/leaving_mathura.png', 4 / 3),
  11: ('story/lakki_tree.jpg', 4 / 3),
  12: ('story/iron_to_gold.png', 1445 / 1088),
  13: ('story/pearls.jpg', 4 / 3),
  14: ('story/asking_forgiveness.jpg', 4 / 3),
  15: ('story/new_idol.jpg', 1199 / 656),
  16: ('muttina_kere.jpg', 1199 / 656),
};

Story padmavathiHombuchaStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final copy = padmavathiTextFor(language);
  return Story(
    id: padmavathiHombuchaId,
    title: copy.title,
    subtitle: copy.subtitle,
    description: copy.subtitle,
    cardDescription: copy.cardCaption,
    coverImagePath: _cover,
    heroImagePath: '$_art/story/leaving_mathura.png',
    cardBannerPath: '$_art/hombuja.jpg',
    comicPageCount: copy.scenes.length + 1,
    readingTimeMinutes: 9,
    language: language,
    characters: const [
      'Padmavati',
      'Jinadatta Raya',
      'Shriyaladevi',
      'Siddhantakirti Muni',
      'Sakararaya',
      'Maridatta',
    ],
    virtues: const ['Ahimsa', 'Humility', 'SelfRestraint'],
    location: 'Mathura and Hombuja (Hombucha, Humcha), Karnataka',
    pages: [
      StoryPage(
        imagePath: _cover,
        title: copy.title,
        text: copy.subtitle,
        sceneDescription: copy.title,
        layoutType: StoryPageLayout.cover,
        imageAspectRatio: 3 / 4,
      ),
      for (final (index, (title, prose, _, _)) in copy.scenes.indexed)
        _storyScene(index + 1, title, prose),
    ],
  );
}

StoryPage _storyScene(int number, String title, String prose) {
  final illustration = _illustrations[number];
  return StoryPage(
    imagePath: illustration == null ? '' : '$_art/${illustration.$1}',
    title: title,
    text: prose,
    sceneDescription: title,
    layoutType: illustration == null
        ? StoryPageLayout.textOnly
        : StoryPageLayout.illustrated,
    imageAspectRatio: illustration?.$2,
    mood: switch (number) {
      >= 5 && <= 10 => SceneMood.tense,
      12 || 14 => SceneMood.epiphany,
      _ => SceneMood.stillness,
    },
  );
}

List<ComicPage> padmavathiHombuchaComicPages() {
  final copy = padmavathiTextFor(Get.locale?.languageCode ?? 'en');
  return [
    ComicPage.titleCard(
      title: copy.title,
      subtitle: copy.subtitle,
      imagePath: '$_art/comic/cover.jpg',
      chapter: 1,
    ),
    for (final (index, (title, _, top, bottom)) in copy.scenes.indexed)
      ComicPage.twoPanels(
        title: title,
        imagePath:
            '$_art/comic/page_${(index + 1).toString().padLeft(2, '0')}.jpg',
        chapter: 1,
        integratedLettering: true,
        top: padmavathiComicPanel(index * 2, top),
        bottom: padmavathiComicPanel(index * 2 + 1, bottom),
      ),
  ];
}
