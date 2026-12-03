import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import 'namokara_mantra_mahime_lettering.dart';
import 'namokara_mantra_mahime_translations.dart';

const namokaraMantraMahimeId = 'namokara_mantra_mahime';
const _art = 'assets/stories/$namokaraMantraMahimeId';
const _storyCover = '$_art/story_cover.jpg';
const _banner = '$_art/banner.jpg';
const _storyArt = <String>[
  '$_art/story/garden.jpg',
  '$_art/story/bulls.jpg',
  '$_art/story/birth.jpg',
  '$_art/story/elephant.jpg',
  '$_art/story/temple.jpg',
  '$_art/story/recognition.jpg',
  '$_art/story/honour.jpg',
  '',
];
const _comicArt = <String>[
  'page_01.png',
  'page_02.jpg',
  'page_03.jpg',
  'page_04.jpg',
  'page_05.png',
  'page_06.jpg',
  'page_07.jpg',
];

Story namokaraMantraMahimeStory() {
  final language = Get.locale?.languageCode ?? 'en';
  final copy = namokaraTextFor(language);
  return Story(
    id: namokaraMantraMahimeId,
    title: copy.title,
    shortTitle: copy.shortTitle,
    subtitle: copy.subtitle,
    description: copy.subtitle,
    cardDescription: copy.cardCaption,
    coverImagePath: _storyCover,
    heroImagePath: _banner,
    cardBannerPath: _banner,
    comicPageCount: _comicArt.length + 1,
    readingTimeMinutes: 5,
    language: language,
    characters: const [
      'Ramachandra',
      'Lakshmana',
      'Vibhishana',
      'Sakalabhushana Kevali',
      'Bhatrubhaya',
      'Shridatta',
      'Padmaruchi',
      'Vrishabhadhwaja',
      'Sugriva',
    ],
    virtues: const ['Compassion', 'SpiritualTransformation'],
    location: 'Shreshthapura',
    pages: [
      StoryPage(
        imagePath: _storyCover,
        title: copy.title,
        text: copy.subtitle,
        sceneDescription: copy.title,
        layoutType: StoryPageLayout.cover,
        imageAspectRatio: 3 / 4,
      ),
      for (final (index, (title, prose)) in copy.story.indexed)
        StoryPage(
          imagePath: _storyArt[index],
          title: title,
          text: prose,
          sceneDescription: title,
          layoutType: _storyArt[index].isEmpty
              ? StoryPageLayout.textOnly
              : StoryPageLayout.illustrated,
          imageAspectRatio: _storyArt[index].isEmpty ? null : 3 / 2,
          mood: index == 3 ? SceneMood.epiphany : SceneMood.stillness,
        ),
    ],
  );
}

List<ComicPage> namokaraMantraMahimeComicPages() {
  final copy = namokaraTextFor(Get.locale?.languageCode ?? 'en');
  return [
    ComicPage.titleCard(
      title: copy.title,
      subtitle: copy.subtitle,
      imagePath: '$_art/comic_cover.jpg',
      chapter: 1,
    ),
    for (final (index, (title, top, bottom)) in copy.comic.indexed)
      ComicPage.twoPanels(
        title: title,
        imagePath: '$_art/comic/${_comicArt[index]}',
        chapter: 1,
        integratedLettering: true,
        top: namokaraComicPanel(index * 2, top),
        bottom: namokaraComicPanel(index * 2 + 1, bottom),
      ),
  ];
}
