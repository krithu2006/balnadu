import '../models/story_page.dart';
import 'package:get/get.dart';

import 'parshvanath_translations.dart';

const String parshvanathProseArtFolder = 'assets/images/stories/parshvanath';

String _localized(String key) {
  final strings = parshvanathTextFor(Get.locale?.languageCode ?? 'en');
  return strings[key] ?? parshvanathEnglish[key] ?? key;
}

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
