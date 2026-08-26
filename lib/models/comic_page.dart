/// Default width / height ratio of the portrait comic pages.
const double comicPageAspectRatio = 2 / 3;

/// The art layout used by a reader page.
enum ComicPageLayout { twoPanels, threePanels, titleCard }

/// A placement pocket within an individual panel, never within the whole page.
enum PanelAnchor {
  topLeft,
  topCenter,
  topCenterLeft,
  topCenterRight,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomCenterRight,
  bottomRight,

  /// Hugs the left/right edge at roughly a third of the way down the
  /// panel — for artwork where both the top (a face) and the bottom (e.g.
  /// ground-level effects) need to stay clear, and a true top/bottom
  /// corner would land on one of them.
  midLeft,
  midRight,
}

/// Which side of a speech bubble points back toward its speaker.
enum BubbleTail { topLeft, topRight, bottomLeft, bottomRight }

class SpeechBubble {
  final String character;
  final String line;
  final PanelAnchor position;
  final BubbleTail tail;
  final double maxWidthFactor;
  final double textScale;

  const SpeechBubble({
    required this.character,
    required this.line,
    required this.position,
    required this.tail,
    this.maxWidthFactor = .42,
    this.textScale = 1,
  }) : assert(maxWidthFactor > 0 && maxWidthFactor <= 1),
       assert(textScale > 0);
}

/// Text and placement information for one visible panel.
class ComicPanel {
  final List<String> captions;
  final PanelAnchor captionAnchor;
  final double captionWidthFactor;
  final double captionTextScale;
  final List<SpeechBubble> speechBubbles;

  const ComicPanel({
    this.captions = const [],
    this.captionAnchor = PanelAnchor.topLeft,
    this.captionWidthFactor = .5,
    this.captionTextScale = 1,
    this.speechBubbles = const [],
  }) : assert(captionWidthFactor > 0 && captionWidthFactor <= 1),
       assert(captionTextScale > 0);

  static const silent = ComicPanel();
}

/// One page image, either a three-panel comic page or a clean title card.
class ComicPage {
  final String imagePath;
  final int chapter;
  final ComicPageLayout layout;
  final double aspectRatio;
  final ComicPanel? top;
  final ComicPanel? middle;
  final ComicPanel? bottom;

  const ComicPage.threePanels({
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.middle,
    required this.bottom,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.threePanels;

  const ComicPage.twoPanels({
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.bottom,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.twoPanels,
       middle = null;

  const ComicPage.titleCard({
    required this.imagePath,
    required this.chapter,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.titleCard,
       top = null,
       middle = null,
       bottom = null;

  List<ComicPanel> get panels => switch (layout) {
    ComicPageLayout.twoPanels => [top!, bottom!],
    ComicPageLayout.threePanels => [top!, middle!, bottom!],
    ComicPageLayout.titleCard => const [],
  };
}
