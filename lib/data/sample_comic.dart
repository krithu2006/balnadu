import 'package:get/get.dart';

import '../models/comic_page.dart';

/// Folder holding the generated comic pages. Each file is one full page with
/// three panels already stacked into it — see the README in that folder.
const String _comicArtDir = 'assets/images/comics/bahubali';

/// How many pages the comic runs to.
///
/// A plain constant so callers that only need the count — the Home card's
/// progress bar, which sits inside an `Obx` and rebuilds whenever progress or
/// locale changes — don't rebuild all 14 pages and re-resolve ~90 translation
/// keys just to read `.length`. [bahubaliComicPages] asserts the two stay in
/// step.
const int bahubaliComicPageCount = 14;

/// The Comic Reader's version of Bahubali: the same story and the same six
/// chapters as [bahubaliStory], re-cut as 14 printed-style pages of three
/// panels each (42 panels in all) instead of 17 prose scenes.
///
/// Chapters deliberately break on page boundaries — pages 1-3 are chapter 1,
/// 4-5 chapter 2, and so on — because the reader's chapter gate fires between
/// pages, and a chapter that ended mid-page could never be gated.
///
/// Caption/dialogue strings resolve via `.tr` from keys that currently only
/// exist in the English map (see language_service.dart). GetX falls back to
/// the fallback locale for a missing key, so a Hindi or Kannada reader sees
/// the English comic text until those keys are filled in — no code change
/// needed then, just new translations under the same keys.
List<ComicPage> bahubaliComicPages() {
  ComicPage page(
    int number, {
    required int chapter,
    required ComicPanel top,
    required ComicPanel middle,
    required ComicPanel bottom,
  }) => ComicPage(
    imagePath: '$_comicArtDir/comic_page_$number.png',
    chapter: chapter,
    top: top,
    middle: middle,
    bottom: bottom,
  );

  ComicPanel panel({
    List<String> captionKeys = const [],
    PanelAnchor captionAnchor = PanelAnchor.topLeft,
    List<SpeechBubble> bubbles = const [],
  }) => ComicPanel(
    captions: captionKeys.map((k) => k.tr).toList(growable: false),
    captionAnchor: captionAnchor,
    speechBubbles: bubbles,
  );

  SpeechBubble bubble(String key, PanelAnchor pos) => SpeechBubble(
    character: '${key}_name'.tr,
    line: '${key}_line'.tr,
    position: pos,
  );

  final pages = <ComicPage>[
    // ---- Chapter 1: The Kingdom Divided -------------------------------
    // Page 1's anchors are tuned to the real artwork: the king sits on the
    // left of both the top and bottom panels, so his bubbles hug that side,
    // and the captions take the opposite corner where the art is only
    // architecture or floor. Do the same for each page as its art lands.
    page(
      1,
      chapter: 1,
      top: panel(
        captionKeys: ['comic_p1_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        bubbles: [bubble('comic_p1_t_b1', PanelAnchor.bottomLeft)],
      ),
      middle: panel(
        captionKeys: ['comic_p1_m_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
      ),
      bottom: panel(
        captionKeys: ['comic_p1_b_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        bubbles: [bubble('comic_p1_b_b1', PanelAnchor.topLeft)],
      ),
    ),
    page(
      2,
      chapter: 1,
      top: panel(
        captionKeys: ['comic_p2_t_c1'],
        bubbles: [bubble('comic_p2_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p2_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p2_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p2_b_b1', PanelAnchor.topRight)],
      ),
    ),
    page(
      3,
      chapter: 1,
      top: panel(captionKeys: ['comic_p3_t_c1']),
      middle: panel(captionKeys: ['comic_p3_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p3_b_c1'],
        bubbles: [bubble('comic_p3_b_b1', PanelAnchor.bottomRight)],
      ),
    ),

    // ---- Chapter 2: Two Brothers, One Choice --------------------------
    page(
      4,
      chapter: 2,
      top: panel(
        captionKeys: ['comic_p4_t_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p4_t_b1', PanelAnchor.topRight)],
      ),
      middle: panel(
        captionKeys: ['comic_p4_m_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p4_m_b1', PanelAnchor.topRight)],
      ),
      bottom: panel(captionKeys: ['comic_p4_b_c1']),
    ),
    page(
      5,
      chapter: 2,
      top: panel(captionKeys: ['comic_p5_t_c1']),
      middle: panel(
        captionKeys: ['comic_p5_m_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p5_m_b1', PanelAnchor.topRight)],
      ),
      bottom: panel(captionKeys: ['comic_p5_b_c1']),
    ),

    // ---- Chapter 3: The Three Peaceful Contests -----------------------
    page(
      6,
      chapter: 3,
      top: panel(
        captionKeys: ['comic_p6_t_c1'],
        bubbles: [bubble('comic_p6_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p6_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p6_b_c1'],
        bubbles: [bubble('comic_p6_b_b1', PanelAnchor.bottomRight)],
      ),
    ),
    page(
      7,
      chapter: 3,
      top: panel(captionKeys: ['comic_p7_t_c1']),
      middle: panel(
        captionKeys: ['comic_p7_m_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p7_m_b1', PanelAnchor.topRight)],
      ),
      bottom: panel(
        captionKeys: ['comic_p7_b_c1'],
        bubbles: [bubble('comic_p7_b_b1', PanelAnchor.bottomRight)],
      ),
    ),

    // ---- Chapter 4: The Change of Heart -------------------------------
    page(
      8,
      chapter: 4,
      top: panel(
        captionKeys: ['comic_p8_t_c1'],
        bubbles: [bubble('comic_p8_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p8_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p8_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p8_b_b1', PanelAnchor.topRight)],
      ),
    ),
    page(
      9,
      chapter: 4,
      top: panel(captionKeys: ['comic_p9_t_c1']),
      middle: panel(captionKeys: ['comic_p9_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p9_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p9_b_b1', PanelAnchor.topRight)],
      ),
    ),

    // ---- Chapter 5: The Path to Peace ---------------------------------
    page(
      10,
      chapter: 5,
      top: panel(captionKeys: ['comic_p10_t_c1']),
      middle: panel(captionKeys: ['comic_p10_m_c1']),
      bottom: panel(captionKeys: ['comic_p10_b_c1']),
    ),
    page(
      11,
      chapter: 5,
      top: panel(
        captionKeys: ['comic_p11_t_c1'],
        bubbles: [bubble('comic_p11_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p11_m_c1']),
      bottom: panel(
        captionKeys: ['comic_p11_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p11_b_b1', PanelAnchor.topRight)],
      ),
    ),

    // ---- Chapter 6: The Giant of Shravanabelagola ---------------------
    page(
      12,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p12_t_c1'],
        bubbles: [bubble('comic_p12_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p12_m_c1']),
      bottom: panel(captionKeys: ['comic_p12_b_c1']),
    ),
    page(
      13,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p13_t_c1'],
        bubbles: [bubble('comic_p13_t_b1', PanelAnchor.bottomRight)],
      ),
      middle: panel(captionKeys: ['comic_p13_m_c1']),
      bottom: panel(captionKeys: ['comic_p13_b_c1']),
    ),
    page(
      14,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p14_t_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p14_t_b1', PanelAnchor.topRight)],
      ),
      // Two stacked caption boxes: the ceremony beat and the grandmother's
      // arrival both have to land before the crowd's jeer makes sense.
      middle: panel(
        captionKeys: ['comic_p14_m_c1', 'comic_p14_m_c2'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p14_m_b1', PanelAnchor.topRight)],
      ),
      bottom: panel(
        captionKeys: ['comic_p14_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        bubbles: [bubble('comic_p14_b_b1', PanelAnchor.topRight)],
      ),
    ),
  ];

  assert(
    pages.length == bahubaliComicPageCount,
    'bahubaliComicPageCount ($bahubaliComicPageCount) is out of step with the '
    '${pages.length} pages defined here.',
  );
  return pages;
}
