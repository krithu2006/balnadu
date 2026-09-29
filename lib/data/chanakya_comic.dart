import 'package:get/get.dart';
import '../models/comic_page.dart';
import 'chanakya_translations.dart';

const chanakyaComicArtFolder = 'assets/images/comics/chanakya_muni';

List<ComicPage> chanakyaComicPages() {
  final strings = chanakyaTextFor(Get.locale?.languageCode ?? 'en');
  // Measured against the CURRENT artwork. Coordinates are local to the actual
  // painted panel (some dividers are not at half-page height). Every caption
  // floats over the artwork, including on panels with longer translations.
  const captions = <String, ComicOverlayZone>{
    '1_t': ComicOverlayZone(.52, .035, .45, .46),
    '1_b': ComicOverlayZone(.33, .79, .64, .19),
    '2_t': ComicOverlayZone(.52, .68, .45, .30),
    '2_b': ComicOverlayZone(.05, .68, .62, .29),
    '3_t': ComicOverlayZone(.60, .025, .37, .46),
    '3_b': ComicOverlayZone(.57, .025, .40, .41),
    '4_t': ComicOverlayZone(.02, .68, .52, .29),
    '4_b': ComicOverlayZone(.30, .72, .66, .25),
    '5_t': ComicOverlayZone(.57, .67, .40, .30),
    '5_b': ComicOverlayZone(.35, .70, .61, .27),
    '6_t': ComicOverlayZone(.02, .66, .57, .31),
    '6_b': ComicOverlayZone(.56, .035, .41, .43),
    '7_t': ComicOverlayZone(.59, .035, .38, .40),
    '7_b': ComicOverlayZone(.57, .025, .40, .34),
    '8_t': ComicOverlayZone(.42, .025, .55, .22),
    '8_b': ComicOverlayZone(.56, .035, .41, .36),
    '9_t': ComicOverlayZone(.60, .04, .37, .39),
    '9_b': ComicOverlayZone(.59, .04, .38, .42),
    '10_t': ComicOverlayZone(.46, .71, .51, .26),
    '10_b': ComicOverlayZone(.50, .04, .47, .48),
    '11_t': ComicOverlayZone(.02, .70, .63, .27),
    '11_b': ComicOverlayZone(.50, .58, .47, .39),
  };
  const bubblesByPanel = <String, List<(ComicOverlayZone, BubbleTail)>>{
    '2_t': [(ComicOverlayZone(.54, .035, .43, .41), BubbleTail.leftUp)],
    '5_t': [(ComicOverlayZone(.025, .58, .54, .40), BubbleTail.topRight)],
    '6_t': [(ComicOverlayZone(.59, .025, .38, .51), BubbleTail.leftDown)],
    '10_t': [
      (ComicOverlayZone(.49, .025, .48, .32), BubbleTail.leftDown),
      (ComicOverlayZone(.52, .38, .45, .31), BubbleTail.leftUp),
    ],
  };
  // y-coordinate of the original painted divider in each 1536px source.
  const dividerY = [690, 768, 736, 768, 736, 716, 768, 768, 768, 768, 768];
  ComicPanel panel(int page, String position) {
    final key = 'chanakya_c${page}_$position';
    final pocket = '${page}_$position';
    final bubbles = <SpeechBubble>[];
    final bubbleLayouts = bubblesByPanel[pocket] ?? const [];
    for (var i = 1; i <= 2; i++) {
      final line = strings['${key}_d$i'];
      if (line != null) {
        bubbles.add(
          SpeechBubble(
            character: strings['${key}_d${i}_speaker']!,
            line: line,
            position: PanelAnchor.topRight,
            tail: bubbleLayouts[i - 1].$2,
            safeZone: bubbleLayouts[i - 1].$1,
            tailTipFraction: page == 5 ? .78 : null,
            kind: page == 6 || page == 10
                ? BubbleKind.thought
                : BubbleKind.speech,
            maxWidthFactor: page == 10 ? .46 : .60,
            textScale: 1,
          ),
        );
      }
    }
    return ComicPanel(
      captions: [strings[key]!],
      captionSafeZone: captions[pocket]!,
      heightWeight: position == 't'
          ? dividerY[page - 1]
          : 1536 - dividerY[page - 1],
      speechBubbles: bubbles,
    );
  }

  return List.generate(11, (index) {
    final page = index + 1;
    final top = panel(page, 't');
    final bottom = panel(page, 'b');
    return ComicPage.twoPanels(
      imagePath:
          '$chanakyaComicArtFolder/page_${page.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      top: top,
      bottom: bottom,
    );
  });
}
