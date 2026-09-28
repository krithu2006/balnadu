import 'package:get/get.dart';
import '../models/comic_page.dart';
import 'chanakya_translations.dart';

const chanakyaComicArtFolder = 'assets/images/comics/chanakya_muni';

List<ComicPage> chanakyaComicPages() {
  final strings = chanakyaTextFor(Get.locale?.languageCode ?? 'en');
  // These pockets were chosen against the final two-panel artwork. The
  // default upper-right sky works for most panels; court scenes need the
  // caption/bubble moved away from the king's and minister's faces.
  const captionPockets = <String, PanelAnchor>{
    '1_b': PanelAnchor.topCenter,
    '5_b': PanelAnchor.topCenter,
    '11_t': PanelAnchor.topCenter,
  };
  const bubblePockets = <String, PanelAnchor>{'5_t': PanelAnchor.topCenter};
  ComicPanel panel(int page, String position) {
    final key = 'chanakya_c${page}_$position';
    final pocket = '${page}_$position';
    final bubbles = <SpeechBubble>[];
    for (var i = 1; i <= 2; i++) {
      final line = strings['${key}_d$i'];
      if (line != null) {
        bubbles.add(
          SpeechBubble(
            character: strings['${key}_d${i}_speaker']!,
            line: line,
            position: page == 10
                ? (i == 1 ? PanelAnchor.topLeft : PanelAnchor.topRight)
                : bubblePockets[pocket] ?? PanelAnchor.topRight,
            tail: BubbleTail.bottomLeft,
            maxWidthFactor: page == 10 ? .46 : .60,
            textScale: .78,
          ),
        );
      }
    }
    return ComicPanel(
      captions: [strings[key]!],
      captionAnchor:
          captionPockets[pocket] ??
          (bubbles.isEmpty ? PanelAnchor.topRight : PanelAnchor.bottomRight),
      captionWidthFactor: pocket == '11_t'
          ? .42
          : (bubbles.isEmpty ? .52 : .54),
      captionTextScale: .78,
      speechBubbles: bubbles,
    );
  }

  return List.generate(11, (index) {
    final page = index + 1;
    return ComicPage.twoPanels(
      imagePath:
          '$chanakyaComicArtFolder/page_${page.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      top: panel(page, 't'),
      bottom: panel(page, 'b'),
    );
  });
}
