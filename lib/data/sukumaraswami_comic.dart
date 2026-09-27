import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'sukumaraswami_translations.dart';

const sukumaraswamiComicArtFolder = 'assets/images/comics/sukumaraswami';

List<ComicPage> sukumaraswamiComicPages() {
  final strings = sukumaraswamiTextFor(Get.locale?.languageCode ?? 'en');
  // Caption pockets follow the delivered artwork, keeping faces unobscured.
  (PanelAnchor, double) placement(int number, String position) =>
      switch ((number, position)) {
        (1, 't') => (PanelAnchor.topRight, .55),
        (1, 'b') => (PanelAnchor.bottomCenter, .86),
        (2, 't') => (PanelAnchor.topRight, .45),
        (2, 'b') => (PanelAnchor.bottomLeft, .50),
        (3, _) => (PanelAnchor.topCenter, .35),
        (4, _) => (PanelAnchor.bottomCenter, .86),
        (5, 't') => (PanelAnchor.topLeft, .45),
        (5, 'b') => (PanelAnchor.bottomRight, .50),
        (6, 't') => (PanelAnchor.topLeft, .45),
        (10, 't') => (PanelAnchor.bottomLeft, .45),
        _ => (PanelAnchor.topRight, .48),
      };
  ComicPanel panel(int number, String position) => ComicPanel(
    captions: [strings['suku_c${number}_$position']!],
    captionAnchor: placement(number, position).$1,
    captionWidthFactor: placement(number, position).$2,
    captionTextScale: .82,
    speechBubbles: number == 3 && position == 'b'
        ? [
            SpeechBubble(
              character: strings['suku_naimittika']!,
              line: strings['suku_prediction']!,
              position: PanelAnchor.bottomCenter,
              tail: BubbleTail.topRight,
              maxWidthFactor: .85,
              textScale: .80,
            ),
          ]
        : const [],
  );
  return List.generate(10, (index) {
    final number = index + 1;
    return ComicPage.twoPanels(
      imagePath:
          '$sukumaraswamiComicArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
      chapter: 1, // Required model value; no invented chapter metadata.
      top: panel(number, 't'),
      bottom: panel(number, 'b'),
    );
  });
}
