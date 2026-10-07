import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'parshvanath_translations.dart';

const String _parshvanathComicArt = 'assets/stories/parshvanath/comic';

/// The comic is intentionally driven by the delivered ten-page story.
List<ComicPage> parshvanathComicPages() {
  final strings = parshvanathTextFor(Get.locale?.languageCode ?? 'en');
  String t(String key) => strings[key]!;

  ComicPanel panel(
    String caption,
    PanelAnchor anchor, {
    double width = .42,
    double scale = .82,
    List<SpeechBubble> bubbles = const [],
  }) => ComicPanel(
    captions: [t(caption)],
    captionAnchor: anchor,
    captionWidthFactor: width,
    captionTextScale: scale,
    speechBubbles: bubbles,
  );

  ComicPage page(
    int number,
    int chapter,
    ComicPanel top,
    ComicPanel bottom, {
    double? aspectRatio,
  }) => ComicPage.twoPanels(
    imagePath:
        '$_parshvanathComicArt/page_${number.toString().padLeft(2, '0')}.jpeg',
    chapter: chapter,
    top: top,
    bottom: bottom,
    aspectRatio:
        aspectRatio ?? (number == 4 ? 1023 / 1537 : comicPageAspectRatio),
  );

  return [
    page(
      1,
      1,
      panel('parsh_c1_t', PanelAnchor.topRight, width: .40),
      panel('parsh_c1_b', PanelAnchor.midRight, width: .40),
    ),
    page(
      2,
      2,
      panel('parsh_c2_t', PanelAnchor.topCenter, width: .44),
      panel(
        'parsh_c2_b',
        // Place this narration low in the central fire/log area, below the
        // faces and clear of Parshva, Kamath, and the workers.
        PanelAnchor.bottomCenter,
        width: .26,
        scale: .72,
        bubbles: [
          SpeechBubble(
            character: t('parsh_c2_name'),
            line: t('parsh_c2_line'),
            position: PanelAnchor.bottomLeft,
            tail: BubbleTail.topLeft,
            maxWidthFactor: .32,
            textScale: .80,
          ),
        ],
      ),
    ),
    page(
      3,
      2,
      panel('parsh_c3_t', PanelAnchor.topCenter, width: .42),
      panel('parsh_c3_b', PanelAnchor.bottomRight, width: .42),
    ),
    page(
      4,
      3,
      panel('parsh_c4_t', PanelAnchor.topCenter, width: .42),
      // The lower-left stone/ground area is clear of Parshvanath's walking
      // figure and keeps the narration away from the family's faces.
      panel('parsh_c4_b', PanelAnchor.bottomLeft, width: .28, scale: .72),
    ),
    page(
      5,
      4,
      panel('parsh_c5_t', PanelAnchor.bottomRight, width: .40),
      // Keep the second-panel narration on the left, in the dark cloud
      // pocket, rather than across Parshvanath in the centre.
      panel('parsh_c5_b', PanelAnchor.topLeft, width: .34),
    ),
    page(
      6,
      4,
      panel('parsh_c6_t', PanelAnchor.topLeft, width: .42),
      panel('parsh_c6_b', PanelAnchor.midLeft, width: .42),
    ),
    page(
      7,
      5,
      panel('parsh_c7_t', PanelAnchor.topLeft, width: .42),
      panel('parsh_c7_b', PanelAnchor.topRight, width: .44),
    ),
    page(
      8,
      5,
      // Dark storm sky at upper left is clear of Padmavati, Dharanendra,
      // Parshvanath, and Meghamali.
      panel('parsh_c8_t', PanelAnchor.topLeft, width: .31, scale: .72),
      // Open water at lower right keeps the equanimity caption off all faces.
      panel('parsh_c8_b', PanelAnchor.bottomRight, width: .34, scale: .74),
    ),
    page(
      9,
      6,
      // The river/rock pocket at lower right is the only quiet area around
      // the large central figure and serpent hood.
      panel('parsh_c9_t', PanelAnchor.bottomRight, width: .34, scale: .74),
      // Upper-right foliage and sky sit above the listeners' faces.
      panel('parsh_c9_b', PanelAnchor.topRight, width: .34, scale: .72),
      aspectRatio: 1086 / 1448,
    ),
    page(
      10,
      7,
      // Mountain sky above the kneeling family is clear of every face.
      panel('parsh_c10_t', PanelAnchor.topCenterLeft, width: .34, scale: .72),
      // Sunset sky between the halo and temple is the cleanest narration
      // pocket in the Nirvana panel.
      panel('parsh_c10_b', PanelAnchor.topCenter, width: .34, scale: .72),
      aspectRatio: 1085 / 1450,
    ),
  ];
}
