import 'package:get/get.dart';

import 'bahubali_comic_text.dart';
import '../models/comic_page.dart';

const String _comicArtDir = 'assets/stories/bahubali/comic';

/// The supplied comic files are nearly, but not all exactly, 2:3. Preserve
/// the true source ratio so the reader frame follows each asset precisely.
double _comicAssetAspectRatio(int number) => switch (number) {
  4 || 20 || 22 || 23 => 1023 / 1537,
  11 || 16 || 17 || 18 || 19 || 21 => 1024 / 1535,
  _ => comicPageAspectRatio,
};

/// One image is one reader page. The supplied artwork contains 24 pages.
const int bahubaliComicPageCount = 24;

/// Builds the comic using the numbered JPEGs in the Bahubali asset folder.
/// The 15th reader page (asset file page_15.jpeg — see
/// below) is a title card and deliberately has no overlay text.
List<ComicPage> bahubaliComicPages() {
  final localizedText = bahubaliComicTextFor(Get.locale?.languageCode ?? 'en');
  String text(String key) => localizedText[key]!;

  SpeechBubble bubble(
    String key,
    PanelAnchor position,
    BubbleTail tail, {
    double width = .34,
    double scale = .82,
  }) => SpeechBubble(
    character: text('${key}_name'),
    line: text('${key}_line'),
    position: position,
    tail: tail,
    maxWidthFactor: width,
    textScale: scale,
  );

  ComicPanel panel(
    String key, {
    PanelAnchor caption = PanelAnchor.topLeft,
    double captionWidth = .43,
    double captionScale = .84,
    ComicOverlayZone? captionSafeZone,
    List<SpeechBubble> bubbles = const [],
  }) => ComicPanel(
    captions: [text('${key}_c1')],
    captionAnchor: caption,
    captionWidthFactor: captionWidth,
    captionTextScale: captionScale,
    captionSafeZone: captionSafeZone,
    speechBubbles: bubbles,
  );

  ComicPage page(
    int number,
    int chapter,
    ComicPanel top,
    ComicPanel middle,
    ComicPanel bottom, {
    double? aspectRatio,
  }) => ComicPage.threePanels(
    imagePath:
        '$_comicArtDir/page_${(number + 1).toString().padLeft(2, '0')}.jpeg',
    chapter: chapter,
    aspectRatio: aspectRatio ?? _comicAssetAspectRatio(number),
    top: top,
    middle: middle,
    bottom: bottom,
  );

  final pages = <ComicPage>[
    // 0. Prologue — introducing Rishabhadeva. Kept inside Chapter 1
    // (rather than a new Chapter 0) so the chapter count, chapter-quiz
    // keys and the Comic Reader's chapter-progress indicator — all of
    // which read from the prose Story's chapter list — stay untouched.
    // The reader-facing page number this page and every page after it
    // occupies is purely positional (its index in this list + 1); the
    // asset filenames below intentionally do NOT shift to match.
    page(
      0,
      1,
      panel(
        'comic_p0_t',
        caption: PanelAnchor.topRight,
        captionWidth: .32,
        captionScale: .80,
      ),
      panel(
        'comic_p0_m',
        // Full top-right corner, snug against the thatched-hut roofline —
        // topCenterRight's custom alignment let the box drift past the
        // panel edge and clip on narrower renders.
        caption: PanelAnchor.topRight,
        captionWidth: .32,
        captionScale: .78,
      ),
      panel(
        'comic_p0_b',
        // Bottom-center, in the open ground/robe space below the group
        // rather than the sky above their heads.
        caption: PanelAnchor.bottomCenter,
        captionWidth: .32,
        captionScale: .76,
      ),
    ),
    // 1. Neelanjana and Rishabhadeva
    page(
      1,
      1,
      panel(
        'comic_p1_t',
        caption: PanelAnchor.bottomRight,
        captionWidth: .35,
        bubbles: [
          bubble('comic_p1_t_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel('comic_p1_m', caption: PanelAnchor.bottomRight, captionWidth: .36),
      panel(
        'comic_p1_b',
        caption: PanelAnchor.bottomRight,
        captionWidth: .38,
        bubbles: [
          bubble('comic_p1_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),
    page(
      2,
      1,
      panel('comic_p2_t', caption: PanelAnchor.bottomRight, captionWidth: .36),
      panel(
        'comic_p2_m',
        caption: PanelAnchor.bottomRight,
        captionWidth: .36,
        bubbles: [
          bubble('comic_p2_m_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p2_b',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p2_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: .28,
            scale: .72,
          ),
        ],
      ),
    ),
    page(
      3,
      1,
      panel('comic_p3_t', caption: PanelAnchor.topRight, captionWidth: .35),
      panel('comic_p3_m', caption: PanelAnchor.bottomRight, captionWidth: .34),
      panel(
        'comic_p3_b',
        caption: PanelAnchor.topLeft,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p3_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),

    // 2. Bharata's conquest and the brothers' choice
    page(
      4,
      2,
      panel(
        'comic_p4_t',
        caption: PanelAnchor.bottomRight,
        captionWidth: .34,
        bubbles: [
          bubble(
            'comic_p4_t_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topLeft,
            width: .24,
            scale: .68,
          ),
        ],
      ),
      panel(
        'comic_p4_m',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p4_m_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
      panel(
        'comic_p4_b',
        caption: PanelAnchor.topRight,
        captionWidth: .36,
        bubbles: [
          bubble('comic_p4_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),
    page(
      5,
      2,
      panel(
        'comic_p5_t',
        caption: PanelAnchor.bottomRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p5_t_b1', PanelAnchor.topRight, BubbleTail.bottomLeft),
        ],
      ),
      panel(
        'comic_p5_m',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble(
            'comic_p5_m_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomRight,
            width: .27,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p5_b',
        caption: PanelAnchor.bottomRight,
        captionWidth: .35,
        bubbles: [
          bubble('comic_p5_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),
    page(
      6,
      2,
      panel('comic_p6_t', caption: PanelAnchor.topLeft, captionWidth: .34),
      panel(
        'comic_p6_m',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p6_m_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
      panel(
        'comic_p6_b',
        caption: PanelAnchor.topCenter,
        captionWidth: .38,
        bubbles: [
          bubble(
            'comic_p6_b_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topRight,
          ),
        ],
      ),
    ),

    // 3. The three peaceful contests
    page(
      7,
      3,
      panel(
        'comic_p7_t',
        caption: PanelAnchor.bottomCenter,
        captionWidth: .28,
        captionScale: .72,
      ),
      panel(
        'comic_p7_m',
        caption: PanelAnchor.topCenter,
        captionWidth: .17,
        captionScale: .60,
      ),
      panel(
        'comic_p7_b',
        caption: PanelAnchor.bottomCenter,
        captionWidth: .28,
        captionScale: .72,
      ),
    ),
    page(
      8,
      3,
      panel('comic_p8_t', caption: PanelAnchor.topLeft, captionWidth: .34),
      panel(
        'comic_p8_m',
        caption: PanelAnchor.topLeft,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p8_m_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p8_b',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .28,
        captionScale: .72,
      ),
    ),
    page(
      9,
      3,
      // Keep captions in the open ground/crowd areas so the wrestlers remain
      // unobstructed in the first two panels.
      panel('comic_p9_t', caption: PanelAnchor.bottomLeft, captionWidth: .30),
      panel('comic_p9_m', caption: PanelAnchor.bottomRight, captionWidth: .30),
      panel(
        'comic_p9_b',
        caption: PanelAnchor.bottomRight,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble('comic_p9_b_b1', PanelAnchor.topLeft, BubbleTail.bottomRight),
        ],
      ),
    ),

    // 4. The change of heart
    page(
      10,
      4,
      panel(
        'comic_p10_t',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .26,
        captionScale: .70,
        bubbles: [
          bubble(
            'comic_p10_t_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: .24,
            scale: .68,
          ),
        ],
      ),
      panel(
        'comic_p10_m',
        caption: PanelAnchor.topRight,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p10_m_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomRight,
            width: .31,
          ),
        ],
      ),
      panel(
        'comic_p10_b',
        // Wider than the other captions on this page: at the old, narrower
        // width the text wrapped to 3 lines and the box's bottom edge
        // reached down into the Chakra's glow. Widening it lets the same
        // text sit on 1–2 lines, staying clear above the Chakra.
        caption: PanelAnchor.topCenter,
        captionWidth: .42,
        captionScale: .68,
        bubbles: [
          bubble(
            'comic_p10_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: .25,
            scale: .68,
          ),
        ],
      ),
    ),
    page(
      11,
      4,
      panel('comic_p11_t', caption: PanelAnchor.topLeft, captionWidth: .34),
      panel(
        'comic_p11_m',
        caption: PanelAnchor.topLeft,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p11_m_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p11_b',
        caption: PanelAnchor.topLeft,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p11_b_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
    ),

    // 5. Bahubali's meditation and Bharata's insight
    page(
      12,
      5,
      panel('comic_p12_t', caption: PanelAnchor.bottomLeft, captionWidth: .38),
      panel('comic_p12_m', caption: PanelAnchor.bottomLeft, captionWidth: .36),
      // The monk occupies the upper-left of this panel; place the caption low
      // and centered so it never covers his head or meditation pose.
      panel(
        'comic_p12_b',
        caption: PanelAnchor.bottomCenter,
        captionWidth: .34,
      ),
    ),
    page(
      13,
      5,
      panel(
        'comic_p13_t',
        caption: PanelAnchor.topRight,
        captionWidth: .35,
        bubbles: [
          bubble('comic_p13_t_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p13_m',
        // Sat at hip height, flanking him — top was too close to his face,
        // bottom placement lands inside the golden radiance ("the
        // elephant") spreading across the ground below him.
        caption: PanelAnchor.midRight,
        captionWidth: .36,
        bubbles: [
          bubble('comic_p13_m_b1', PanelAnchor.midLeft, BubbleTail.bottomRight),
        ],
      ),
      panel(
        'comic_p13_b',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p13_b_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
    ),

    // 6. Shravanabelagola
    const ComicPage.titleCard(
      imagePath: '$_comicArtDir/page_15.jpeg',
      chapter: 6,
      aspectRatio: 3 / 4,
    ),
    page(
      15,
      6,
      panel(
        'comic_p15_m',
        // The latest art puts Bahubali's forest meditation first. Keep the
        // narration in the upper-left foliage, clear of Bahubali, the deer,
        // rabbits and birds.
        caption: PanelAnchor.topLeft,
        captionWidth: .30,
        captionScale: .72,
      ),
      panel(
        'comic_p15_b',
        // Open sky to the right of the statue keeps this caption away from
        // the halo, statue and worshippers.
        caption: PanelAnchor.topRight,
        captionWidth: .26,
        captionScale: .72,
        bubbles: [
          // Chavundaraya stands at the left. The upper-left architecture/sky
          // is the nearest clear pocket; the lower-right tail points back to
          // him without covering his crown, folded hands or the statue.
          bubble(
            'comic_p15_b_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomRight,
            width: .30,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p15_t',
        // Temple stonework above Kalaladevi is clear of both faces, the
        // monk's raised hand and the central Jain image.
        caption: PanelAnchor.topLeft,
        captionWidth: .30,
        captionScale: .72,
        bubbles: [
          // The bottom-centre floor/platform is the only nearby pocket that
          // avoids the monk's face, hand, torso, pinchi and kamandalu. A
          // top-right tail keeps the bubble visually connected to him.
          bubble(
            'comic_p15_t_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topRight,
            width: .34,
            scale: .72,
          ),
        ],
      ),
    ),
    page(
      16,
      6,
      panel(
        'comic_p16_t',
        // topCenter landed on the mountain peak behind the group;
        // nudged left, off the peak and into the sky beside the tree.
        caption: PanelAnchor.topCenterLeft,
        captionWidth: .38,
        bubbles: [
          // Moved from the far bottomRight corner in toward the lake she's
          // gesturing at, rather than sitting off to the side of it.
          bubble(
            'comic_p16_t_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topLeft,
          ),
        ],
      ),
      panel(
        'comic_p16_m',
        // Moved from topRight into the open sky above the monks' heads.
        caption: PanelAnchor.topCenter,
        captionWidth: .40,
        // The painting's first divider is lower than the equal-third model.
        // Place narration below it without moving dialogue or reader panels.
        captionSafeZone: const ComicOverlayZone(.30, .19, .40, .25),
      ),
      panel(
        'comic_p16_b',
        // Moved from topRight into the open sky above the tent.
        caption: PanelAnchor.topCenter,
        captionWidth: .40,
        captionSafeZone: const ComicOverlayZone(.30, .10, .40, .25),
        bubbles: [
          // Tail was topRight, pointing at Kalaladevi (seated right of
          // Chavundaraya) even though he's the one speaking. topLeft
          // points the tail at him instead.
          bubble('comic_p16_b_b1', PanelAnchor.bottomLeft, BubbleTail.topLeft),
        ],
      ),
    ),
    page(
      17,
      6,
      panel(
        'comic_p17_t',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p17_t_b1', PanelAnchor.topRight, BubbleTail.bottomLeft),
        ],
      ),
      panel(
        'comic_p17_m',
        caption: PanelAnchor.topRight,
        captionWidth: .30,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p17_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: .28,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p17_b',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .30,
        captionScale: .72,
        bubbles: [
          bubble('comic_p17_b_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
    ),
    page(
      18,
      6,
      panel(
        'comic_p18_t',
        caption: PanelAnchor.bottomRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p18_t_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel('comic_p18_m', caption: PanelAnchor.topLeft, captionWidth: .34),
      panel(
        'comic_p18_b',
        caption: PanelAnchor.topLeft,
        captionWidth: .30,
        captionScale: .72,
        bubbles: [
          bubble('comic_p18_b_b1', PanelAnchor.topRight, BubbleTail.bottomLeft),
        ],
      ),
    ),
    page(
      19,
      6,
      panel(
        'comic_p19_t',
        caption: PanelAnchor.bottomRight,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p19_t_b1',
            PanelAnchor.topCenter,
            BubbleTail.bottomLeft,
            width: .27,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p19_m',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p19_m_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomRight,
            width: .26,
            scale: .70,
          ),
        ],
      ),
      panel(
        'comic_p19_b',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p19_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),
    page(
      20,
      6,
      panel(
        'comic_p20_t',
        caption: PanelAnchor.topRight,
        captionWidth: .27,
        captionScale: .68,
        bubbles: [
          bubble(
            'comic_p20_t_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomRight,
            width: .30,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p20_m',
        caption: PanelAnchor.topLeft,
        captionWidth: .34,
        bubbles: [
          bubble(
            'comic_p20_m_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomLeft,
            width: .27,
            scale: .68,
          ),
        ],
      ),
      panel('comic_p20_b', caption: PanelAnchor.bottomRight, captionWidth: .36),
    ),
    page(
      21,
      6,
      panel('comic_p21_t', caption: PanelAnchor.topRight, captionWidth: .34),
      panel(
        'comic_p21_m',
        caption: PanelAnchor.topRight,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble('comic_p21_m_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p21_b',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble('comic_p21_b_b1', PanelAnchor.bottomRight, BubbleTail.topLeft),
        ],
      ),
    ),
    page(
      22,
      6,
      panel(
        'comic_p22_t',
        caption: PanelAnchor.topRight,
        captionWidth: .28,
        captionScale: .72,
        bubbles: [
          bubble('comic_p22_t_b1', PanelAnchor.topLeft, BubbleTail.bottomRight),
        ],
      ),
      panel(
        'comic_p22_m',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p22_m_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
      panel(
        'comic_p22_b',
        caption: PanelAnchor.topRight,
        captionWidth: .34,
        bubbles: [
          bubble('comic_p22_b_b1', PanelAnchor.bottomLeft, BubbleTail.topRight),
        ],
      ),
    ),
    page(
      23,
      6,
      panel(
        'comic_p23_t',
        // Moved from topRight into the open sky above the temple towers.
        caption: PanelAnchor.topLeft,
        captionWidth: .30,
        captionScale: .72,
        bubbles: [
          bubble(
            'comic_p23_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: .27,
            scale: .72,
          ),
        ],
      ),
      panel(
        'comic_p23_m',
        caption: PanelAnchor.bottomLeft,
        captionWidth: .30,
        captionScale: .72,
      ),
      panel('comic_p23_b', caption: PanelAnchor.topLeft, captionWidth: .38),
    ),
  ];

  assert(pages.length == bahubaliComicPageCount);
  return pages;
}

/// Comic pages belonging to the first story (pages 1–13).
List<ComicPage> bahubaliStoryComicPages() =>
    bahubaliComicPages().take(14).toList(growable: false);

ComicPage _withComicChapter(ComicPage page, int chapter) {
  if (page.layout == ComicPageLayout.titleCard) {
    return ComicPage.titleCard(
      imagePath: page.imagePath,
      chapter: chapter,
      aspectRatio: page.aspectRatio,
    );
  }
  return ComicPage.threePanels(
    imagePath: page.imagePath,
    chapter: chapter,
    aspectRatio: page.aspectRatio,
    top: page.top!,
    middle: page.middle!,
    bottom: page.bottom!,
  );
}

/// Comic pages belonging to the second story (title card page 14 through
/// the closing ceremony page 23). Its two chapters follow the prose arc:
/// finding and carving the statue, then the milk miracle.
List<ComicPage> shravanabelagolaComicPages() {
  final pages = bahubaliComicPages().skip(14).toList(growable: false);
  return [
    for (var i = 0; i < pages.length; i++)
      _withComicChapter(pages[i], i < 6 ? 1 : 2),
  ];
}
