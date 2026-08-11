import 'package:get/get.dart';

import '../models/comic_page.dart';

const String _comicArtDir = 'assets/images/comics/bahubali';

/// Kept as a constant so progress UI can read the count without resolving all
/// localized lettering. The assertion below keeps it in sync with the data.
const int bahubaliComicPageCount = 23;

/// Builds the 23-page comic from the matching numbered JPEG assets.
///
/// Chapter breaks follow natural story beats and always land between pages:
/// 1-3, 4-6, 7-9, 10-11, 12-13, and 14-23. Page 14 is the clean title-card
/// transition into the Shravanabelagola chapter.
List<ComicPage> bahubaliComicPages() {
  ComicPage page(
    int number, {
    required int chapter,
    required ComicPanel top,
    required ComicPanel middle,
    required ComicPanel bottom,
    double aspectRatio = comicPageAspectRatio,
    int topFlex = 1,
    int middleFlex = 1,
    int bottomFlex = 1,
  }) => ComicPage.threePanels(
    imagePath: '$_comicArtDir/comic_page_$number.jpeg',
    chapter: chapter,
    top: top,
    middle: middle,
    bottom: bottom,
    aspectRatio: aspectRatio,
    topFlex: topFlex,
    middleFlex: middleFlex,
    bottomFlex: bottomFlex,
  );

  ComicPage titlePage(
    int number, {
    required int chapter,
    required double aspectRatio,
  }) => ComicPage.titleCard(
    imagePath: '$_comicArtDir/comic_page_$number.jpeg',
    chapter: chapter,
    aspectRatio: aspectRatio,
  );

  ComicPanel panel({
    List<String> captionKeys = const [],
    PanelAnchor captionAnchor = PanelAnchor.topLeft,
    double captionWidth = 0.66,
    double captionScale = 1,
    List<SpeechBubble> bubbles = const [],
  }) => ComicPanel(
    captions: captionKeys.map((key) => key.tr).toList(growable: false),
    captionAnchor: captionAnchor,
    captionWidthFactor: captionWidth,
    captionTextScale: captionScale,
    speechBubbles: bubbles,
  );

  SpeechBubble bubble(
    String key,
    PanelAnchor position,
    BubbleTail tail, {
    double width = 0.5,
    double scale = 1,
    bool inlineLabel = false,
  }) => SpeechBubble(
    character: '${key}_name'.tr,
    line: '${key}_line'.tr,
    position: position,
    tail: tail,
    maxWidthFactor: width,
    textScale: scale,
    inlineCharacterLabel: inlineLabel,
  );

  final pages = <ComicPage>[
    // Chapter 1: The Kingdom Divided (pages 1-3).
    page(
      1,
      chapter: 1,
      top: panel(
        captionKeys: ['comic_p1_t_c1'],
        // The court and sky at the lower edges are quieter than the seated
        // king, dancer, and crowd of faces across the upper half.
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.50,
        captionScale: 0.78,
        bubbles: [
          bubble(
            'comic_p1_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: 0.32,
            scale: 0.72,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p1_m_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.50,
      ),
      bottom: panel(
        captionKeys: ['comic_p1_b_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.44,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p1_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.36,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      2,
      chapter: 1,
      top: panel(
        captionKeys: ['comic_p2_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.58,
      ),
      middle: panel(
        captionKeys: ['comic_p2_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.52,
        bubbles: [
          bubble(
            'comic_p2_m_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.46,
            scale: 0.86,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p2_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        captionWidth: 0.46,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p2_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.46,
            scale: 0.78,
          ),
        ],
      ),
    ),
    page(
      3,
      chapter: 1,
      top: panel(
        captionKeys: ['comic_p3_t_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.58,
      ),
      middle: panel(
        captionKeys: ['comic_p3_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.58,
      ),
      bottom: panel(
        captionKeys: ['comic_p3_b_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.48,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p3_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.4,
            scale: 0.84,
          ),
        ],
      ),
    ),

    // Chapter 2: Two Brothers, One Choice (pages 4-6).
    page(
      4,
      chapter: 2,
      top: panel(
        captionKeys: ['comic_p4_t_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p4_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.44,
            scale: 0.86,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p4_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p4_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.84,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p4_b_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.46,
        bubbles: [
          bubble(
            'comic_p4_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.88,
          ),
        ],
      ),
    ),
    page(
      5,
      chapter: 2,
      top: panel(
        captionKeys: ['comic_p5_t_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.44,
        captionScale: 0.82,
        bubbles: [
          bubble(
            'comic_p5_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: 0.46,
            scale: 0.76,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p5_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.45,
        bubbles: [
          bubble(
            'comic_p5_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: 0.44,
            scale: 0.82,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p5_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        captionWidth: 0.48,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p5_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.43,
            scale: 0.86,
          ),
        ],
      ),
    ),
    page(
      6,
      chapter: 2,
      top: panel(
        captionKeys: ['comic_p6_t_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.58,
      ),
      middle: panel(
        captionKeys: ['comic_p6_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.52,
        bubbles: [
          bubble(
            'comic_p6_m_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.47,
            scale: 0.78,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p6_b_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.52,
        bubbles: [
          bubble(
            'comic_p6_b_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.86,
          ),
        ],
      ),
    ),

    // Chapter 3: The Three Peaceful Contests (pages 7-9).
    page(
      7,
      chapter: 3,
      top: panel(
        captionKeys: ['comic_p7_t_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.58,
      ),
      middle: panel(
        captionKeys: ['comic_p7_m_c1'],
        captionAnchor: PanelAnchor.bottomCenter,
        captionWidth: 0.56,
      ),
      bottom: panel(
        captionKeys: ['comic_p7_b_c1'],
        captionAnchor: PanelAnchor.bottomCenter,
        captionWidth: 0.52,
      ),
    ),
    page(
      8,
      chapter: 3,
      top: panel(
        captionKeys: ['comic_p8_t_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.54,
      ),
      middle: panel(
        captionKeys: ['comic_p8_m_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.5,
        bubbles: [
          bubble(
            'comic_p8_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.4,
            scale: 0.82,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p8_b_c1'],
        captionAnchor: PanelAnchor.bottomCenter,
        captionWidth: 0.55,
      ),
    ),
    page(
      9,
      chapter: 3,
      top: panel(
        captionKeys: ['comic_p9_t_c1'],
        captionAnchor: PanelAnchor.bottomCenter,
        captionWidth: 0.55,
      ),
      middle: panel(
        captionKeys: ['comic_p9_m_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.55,
      ),
      bottom: panel(
        captionKeys: ['comic_p9_b_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p9_b_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomRight,
            width: 0.4,
            scale: 0.88,
          ),
        ],
      ),
    ),

    // Chapter 4: The Change of Heart (pages 10-11).
    page(
      10,
      chapter: 4,
      top: panel(
        captionKeys: ['comic_p10_t_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.34,
        captionScale: 0.72,
        bubbles: [
          bubble(
            'comic_p10_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: 0.30,
            scale: 0.72,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p10_m_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.42,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p10_m_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomLeft,
            width: 0.34,
            scale: 0.78,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p10_b_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.42,
        captionScale: 0.84,
        bubbles: [
          bubble(
            'comic_p10_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.36,
            scale: 0.84,
          ),
        ],
      ),
    ),
    page(
      11,
      chapter: 4,
      top: panel(
        captionKeys: ['comic_p11_t_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.5,
      ),
      middle: panel(
        captionKeys: ['comic_p11_m_c1'],
        // The upper-left sunset is clear; the original upper-right position
        // sat directly over Bahubali's hair and shoulder.
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.42,
        bubbles: [
          bubble(
            'comic_p11_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.4,
            scale: 0.84,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p11_b_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.5,
        bubbles: [
          bubble(
            'comic_p11_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.43,
            scale: 0.82,
          ),
        ],
      ),
    ),

    // Chapter 5: The Path to Peace (pages 12-13).
    page(
      12,
      chapter: 5,
      top: panel(
        captionKeys: ['comic_p12_t_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        captionWidth: 0.55,
      ),
      middle: panel(
        captionKeys: ['comic_p12_m_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.55,
      ),
      bottom: panel(
        captionKeys: ['comic_p12_b_c1'],
        captionAnchor: PanelAnchor.bottomCenter,
        captionWidth: 0.56,
      ),
    ),
    page(
      13,
      chapter: 5,
      aspectRatio: 3 / 4,
      topFlex: 40,
      middleFlex: 32,
      bottomFlex: 28,
      top: panel(
        captionKeys: ['comic_p13_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.5,
        bubbles: [
          bubble(
            'comic_p13_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.43,
            scale: 0.78,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p13_m_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.46,
        captionScale: 0.86,
        bubbles: [
          bubble(
            'comic_p13_m_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomLeft,
            width: 0.38,
            scale: 0.78,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p13_b_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.48,
        captionScale: 0.82,
        bubbles: [
          bubble(
            'comic_p13_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.78,
          ),
        ],
      ),
    ),

    // Chapter 6: The Giant of Shravanabelagola (pages 14-23).
    titlePage(14, chapter: 6, aspectRatio: 3 / 4),
    page(
      15,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p15_t_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p15_t_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.43,
            scale: 0.82,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p15_m_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        captionWidth: 0.55,
      ),
      bottom: panel(
        captionKeys: ['comic_p15_b_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.47,
        bubbles: [
          bubble(
            'comic_p15_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.43,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      16,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p16_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.46,
        captionScale: 0.84,
        bubbles: [
          bubble(
            'comic_p16_t_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topLeft,
            width: 0.38,
            scale: 0.84,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p16_m_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.55,
      ),
      bottom: panel(
        captionKeys: ['comic_p16_b_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p16_b_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      17,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p17_t_c1'],
        // Share the open cloud bank along the top without touching the divine
        // figure or either devotee.
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.34,
        bubbles: [
          bubble(
            'comic_p17_t_b1',
            PanelAnchor.topCenterRight,
            BubbleTail.bottomLeft,
            width: 0.26,
            scale: 0.72,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p17_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.34,
        captionScale: 0.84,
        bubbles: [
          bubble(
            'comic_p17_m_b1',
            PanelAnchor.topCenter,
            BubbleTail.bottomLeft,
            width: 0.46,
            scale: 0.68,
            inlineLabel: true,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p17_b_c1'],
        // The narrow treetop gap separates the standing devotee from the
        // teacher and keeps the caption off both figures.
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.30,
        bubbles: [
          bubble(
            'comic_p17_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.36,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      18,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p18_t_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p18_t_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomLeft,
            width: 0.42,
            scale: 0.82,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p18_m_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.5,
      ),
      bottom: panel(
        captionKeys: ['comic_p18_b_c1'],
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p18_b_b1',
            PanelAnchor.topLeft,
            BubbleTail.bottomRight,
            width: 0.42,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      19,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p19_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.44,
        bubbles: [
          bubble(
            'comic_p19_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.4,
            scale: 0.84,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p19_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.44,
        captionScale: 0.8,
        bubbles: [
          bubble(
            'comic_p19_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.4,
            scale: 0.82,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p19_b_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.45,
        bubbles: [
          bubble(
            'comic_p19_b_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomRight,
            width: 0.38,
            scale: 0.84,
          ),
        ],
      ),
    ),
    page(
      20,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p20_t_c1'],
        // Two compact boxes share the open sky above Chavundaraya's head and
        // raised hand, leaving the statue completely unobstructed.
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.35,
        bubbles: [
          bubble(
            'comic_p20_t_b1',
            PanelAnchor.topCenter,
            BubbleTail.bottomLeft,
            width: 0.30,
            scale: 0.82,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p20_m_c1'],
        // The slim upper-left sky pocket ends before the first priest; the
        // lower centre is occupied by the idol and must stay clear.
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.31,
        bubbles: [
          bubble(
            'comic_p20_m_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.36,
            scale: 0.82,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p20_b_c1'],
        // Shift into the vessel pocket between the foreground groups instead
        // of covering the right-side crowd.
        captionAnchor: PanelAnchor.bottomCenterRight,
        captionWidth: 0.28,
      ),
    ),
    page(
      21,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p21_t_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.52,
      ),
      middle: panel(
        captionKeys: ['comic_p21_m_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.46,
        bubbles: [
          bubble(
            'comic_p21_m_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topLeft,
            width: 0.4,
            scale: 0.84,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p21_b_c1'],
        captionAnchor: PanelAnchor.bottomLeft,
        captionWidth: 0.46,
        captionScale: 0.84,
        bubbles: [
          bubble(
            'comic_p21_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.42,
            scale: 0.82,
          ),
        ],
      ),
    ),
    page(
      22,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p22_t_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.44,
        bubbles: [
          bubble(
            'comic_p22_t_b1',
            PanelAnchor.bottomCenter,
            BubbleTail.topLeft,
            width: 0.42,
            scale: 0.82,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p22_m_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.44,
        bubbles: [
          bubble(
            'comic_p22_m_b1',
            PanelAnchor.topRight,
            BubbleTail.bottomRight,
            width: 0.38,
            scale: 0.82,
          ),
        ],
      ),
      bottom: panel(
        captionKeys: ['comic_p22_b_c1'],
        captionAnchor: PanelAnchor.topCenter,
        captionWidth: 0.48,
        bubbles: [
          bubble(
            'comic_p22_b_b1',
            PanelAnchor.bottomRight,
            BubbleTail.topRight,
            width: 0.4,
            scale: 0.78,
          ),
        ],
      ),
    ),
    page(
      23,
      chapter: 6,
      top: panel(
        captionKeys: ['comic_p23_t_c1'],
        // Keep both overlays along the rocky lower edge and leave the line of
        // faces across the top half unobstructed.
        captionAnchor: PanelAnchor.bottomRight,
        captionWidth: 0.44,
        captionScale: 0.82,
        bubbles: [
          bubble(
            'comic_p23_t_b1',
            PanelAnchor.bottomLeft,
            BubbleTail.topRight,
            width: 0.36,
            scale: 0.76,
          ),
        ],
      ),
      middle: panel(
        captionKeys: ['comic_p23_m_c1'],
        captionAnchor: PanelAnchor.topRight,
        captionWidth: 0.46,
      ),
      bottom: panel(
        captionKeys: ['comic_p23_b_c1'],
        captionAnchor: PanelAnchor.topLeft,
        captionWidth: 0.48,
      ),
    ),
  ];

  assert(
    pages.length == bahubaliComicPageCount,
    'bahubaliComicPageCount ($bahubaliComicPageCount) is out of step with '
    '${pages.length} page definitions.',
  );
  return pages;
}
