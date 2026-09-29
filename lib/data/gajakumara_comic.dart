import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'gajakumara_translations.dart';

const gajakumaraComicArtFolder = 'assets/images/comics/gajakumara_muni';

List<ComicPage> gajakumaraComicPages() {
  final strings = gajakumaraTextFor(Get.locale?.languageCode ?? 'en');
  // These pockets match the final art contract: one full-size 2:3 image,
  // two stacked panels, with all lettering rendered over each panel.
  const captions = <String, ComicOverlayZone>{
    '1_t': ComicOverlayZone(.55, .04, .42, .36),
    '1_b': ComicOverlayZone(.03, .04, .51, .40),
    '2_t': ComicOverlayZone(.55, .04, .42, .40),
    '2_b': ComicOverlayZone(.03, .04, .51, .40),
    '3_t': ComicOverlayZone(.55, .04, .42, .34),
    '3_b': ComicOverlayZone(.03, .04, .52, .40),
    '4_t': ComicOverlayZone(.55, .04, .42, .42),
    '4_b': ComicOverlayZone(.03, .04, .52, .42),
    '5_t': ComicOverlayZone(.03, .04, .53, .42),
    '5_b': ComicOverlayZone(.55, .04, .42, .44),
    '6_t': ComicOverlayZone(.03, .04, .52, .44),
    '6_b': ComicOverlayZone(.55, .53, .42, .42),
    '7_t': ComicOverlayZone(.55, .04, .42, .38),
    '7_b': ComicOverlayZone(.03, .04, .44, .35),
    '8_t': ComicOverlayZone(.55, .04, .42, .42),
    '8_b': ComicOverlayZone(.03, .04, .54, .42),
  };
  const thoughts = <String, (ComicOverlayZone, BubbleTail)>{
    '3_t': (ComicOverlayZone(.51, .52, .46, .43), BubbleTail.leftUp),
    '7_t': (ComicOverlayZone(.03, .57, .50, .38), BubbleTail.topRight),
    '7_b': (ComicOverlayZone(.55, .46, .42, .49), BubbleTail.leftUp),
  };
  ComicPanel panel(int page, String side) {
    final pocket = '${page}_$side';
    final key = 'gaja_c$pocket';
    final thought = thoughts[pocket];
    return ComicPanel(
      captions: [strings[key]!],
      captionSafeZone: captions[pocket]!,
      speechBubbles: thought == null
          ? const []
          : [
              SpeechBubble(
                character: strings['${key}_d1_speaker']!,
                line: strings['${key}_d1']!,
                position: PanelAnchor.topRight,
                tail: thought.$2,
                kind: BubbleKind.thought,
                safeZone: thought.$1,
                maxWidthFactor: thought.$1.width,
              ),
            ],
    );
  }

  return List.generate(8, (index) {
    final number = index + 1;
    return ComicPage.twoPanels(
      imagePath:
          '$gajakumaraComicArtFolder/page_${number.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      top: panel(number, 't'),
      bottom: panel(number, 'b'),
    );
  });
}
