import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'chilataputra_translations.dart';

const chilataputraComicArtFolder = 'assets/images/comics/chilataputra';

List<ComicPage> chilataputraComicPages() {
  final strings = chilataputraTextFor(Get.locale?.languageCode ?? 'en');
  return List.generate(9, (index) {
    final number = index + 1;
    ComicPanel panel(String side) => ComicPanel(
      captions: [strings['chila_c${number}_$side']!],
      captionAnchor: PanelAnchor.topCenter,
      captionWidthFactor: .84,
      // Art is pending; exact safe pockets can be measured when it arrives.
      speechBubbles: const [],
    );
    return ComicPage.twoPanels(
      imagePath:
          '$chilataputraComicArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      top: panel('t'),
      bottom: panel('b'),
    );
  });
}
