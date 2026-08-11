/// Default aspect ratio (width / height) of a generated comic page.
///
/// Most artwork is 1024x1536. Individual pages can override this when their
/// source image has a different shape, so the reader never crops the art.
const double comicPageAspectRatio = 2 / 3;

/// The artwork layout carried by a comic page.
enum ComicPageLayout { threePanels, titleCard }

/// Where an overlay is pinned inside one visible panel zone.
enum PanelAnchor {
  topLeft,
  topCenter,

  /// An upper pocket just right of centre, useful beside a halo or face.
  topCenterRight,
  topRight,
  bottomLeft,
  bottomCenter,

  /// A lower-edge pocket between the central subject and right-side crowd.
  bottomCenterRight,
  bottomRight,
}

/// Which corner of a speech bubble points toward its speaker.
enum BubbleTail { topLeft, topRight, bottomLeft, bottomRight }

/// A single line of dialogue, pinned near the speaking character.
class SpeechBubble {
  final String character;
  final String line;
  final PanelAnchor position;

  /// The tail is independent from [position], because the clearest empty
  /// corner can be above, below, or across the panel from the speaker.
  final BubbleTail tail;

  /// Maximum bubble width as a fraction of its panel zone.
  final double maxWidthFactor;

  /// Per-bubble lettering adjustment for especially crowded panels.
  final double textScale;

  /// Keeps the speaker name and dialogue on the same lines when a clean art
  /// pocket is shallow but wide.
  final bool inlineCharacterLabel;

  const SpeechBubble({
    required this.character,
    required this.line,
    required this.position,
    required this.tail,
    this.maxWidthFactor = 0.5,
    this.textScale = 1,
    this.inlineCharacterLabel = false,
  }) : assert(maxWidthFactor > 0 && maxWidthFactor <= 1),
       assert(textScale > 0);
}

/// The text overlaid on one of a page's visible art panels.
///
/// The artwork for all three panels lives in the parent [ComicPage.imagePath].
/// This object only describes text and placement inside its own panel zone.
class ComicPanel {
  /// Short third-person narration boxes, one sentence each.
  final List<String> captions;

  final PanelAnchor captionAnchor;

  /// Maximum caption width as a fraction of its panel zone.
  final double captionWidthFactor;

  /// Per-panel caption adjustment for crowded artwork.
  final double captionTextScale;

  final List<SpeechBubble> speechBubbles;

  const ComicPanel({
    this.captions = const [],
    this.captionAnchor = PanelAnchor.topLeft,
    this.captionWidthFactor = 0.66,
    this.captionTextScale = 1,
    this.speechBubbles = const [],
  }) : assert(captionWidthFactor > 0 && captionWidthFactor <= 1),
       assert(captionTextScale > 0);

  static const ComicPanel silent = ComicPanel();
}

/// One reader page: either three stacked art panels with overlays, or a clean
/// full-page title card.
class ComicPage {
  final String imagePath;

  /// 1-based chapter this page belongs to, matching StoryChapter.number.
  final int chapter;

  final ComicPageLayout layout;

  /// Per-page ratio prevents differently shaped sources from being cropped.
  final double aspectRatio;

  final ComicPanel? top;
  final ComicPanel? middle;
  final ComicPanel? bottom;

  /// Relative heights of the three visible art panels. Most are equal thirds;
  /// page 13 has visibly uneven gutters and supplies custom values.
  final int topFlex;
  final int middleFlex;
  final int bottomFlex;

  const ComicPage.threePanels({
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.middle,
    required this.bottom,
    this.aspectRatio = comicPageAspectRatio,
    this.topFlex = 1,
    this.middleFlex = 1,
    this.bottomFlex = 1,
  }) : layout = ComicPageLayout.threePanels,
       assert(aspectRatio > 0),
       assert(topFlex > 0 && middleFlex > 0 && bottomFlex > 0);

  const ComicPage.titleCard({
    required this.imagePath,
    required this.chapter,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.titleCard,
       top = null,
       middle = null,
       bottom = null,
       topFlex = 0,
       middleFlex = 0,
       bottomFlex = 0,
       assert(aspectRatio > 0);

  /// The three panels and their matching art-zone heights in reading order.
  List<(ComicPanel, int)> get panelZones => switch (layout) {
    ComicPageLayout.threePanels => [
      (top!, topFlex),
      (middle!, middleFlex),
      (bottom!, bottomFlex),
    ],
    ComicPageLayout.titleCard => const [],
  };
}
