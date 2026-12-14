/// Default width / height ratio of the portrait comic pages.
const double comicPageAspectRatio = 2 / 3;

/// The art layout used by a reader page.
enum ComicPageLayout { twoPanels, threePanels, titleCard, singlePanel }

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

/// Where a short speech pointer or thought chain points toward its speaker.
enum BubbleTail { topLeft, topRight, bottomLeft, bottomRight, leftUp, leftDown }

enum BubbleKind { speech, thought }

/// A measured empty rectangle in one artwork panel, in normalized coordinates.
/// Its height is a hard boundary, including the bubble's tail. Text may wrap
/// within this pocket but must never expand into the adjacent character.
class ComicOverlayZone {
  final double left, top, width, height;

  const ComicOverlayZone(this.left, this.top, this.width, this.height)
    : assert(left >= 0 && top >= 0),
      assert(width > 0 && height > 0),
      assert(left + width <= 1.001 && top + height <= 1.001);
}

class SpeechBubble {
  final String character;
  final String line;
  final PanelAnchor position;
  final BubbleTail tail;
  final BubbleKind kind;
  final double maxWidthFactor;
  final double textScale;
  final ComicOverlayZone? safeZone;
  final double? tailTipFraction;

  const SpeechBubble({
    required this.character,
    required this.line,
    required this.position,
    required this.tail,
    this.kind = BubbleKind.speech,
    this.maxWidthFactor = .42,
    this.textScale = 1,
    this.safeZone,
    this.tailTipFraction,
  }) : assert(maxWidthFactor > 0 && maxWidthFactor <= 1),
       assert(textScale > 0),
       assert(
         tailTipFraction == null ||
             (tailTipFraction >= 0 && tailTipFraction <= 1),
       );
}

/// Text and placement information for one visible panel.
class ComicPanel {
  final String sceneDescription;
  final String visualDirection;
  final List<String> captions;
  final PanelAnchor captionAnchor;
  final double captionWidthFactor;
  final double captionTextScale;
  final List<SpeechBubble> speechBubbles;
  final ComicOverlayZone? captionSafeZone;

  /// Optional panel-relative pockets in caption reading order.
  final List<ComicOverlayZone> captionZones;

  /// Optional, artwork-reviewed pockets for the transient reading lens.
  /// Coordinates are relative to this panel, just like captionSafeZone.
  final List<ComicOverlayZone> magnifierSafeZones;

  /// Optional protected faces, idols, gestures or story objects. Without
  /// authored metadata the reader conservatively protects the panel centre.
  final List<ComicOverlayZone> magnifierAvoidZones;

  /// Relative artwork height; equal panels remain the default for other stories.
  final int heightWeight;

  const ComicPanel({
    this.sceneDescription = '',
    this.visualDirection = '',
    this.captions = const [],
    this.captionAnchor = PanelAnchor.topLeft,
    this.captionWidthFactor = .5,
    this.captionTextScale = 1,
    this.speechBubbles = const [],
    this.captionSafeZone,
    this.captionZones = const [],
    this.magnifierSafeZones = const [],
    this.magnifierAvoidZones = const [],
    this.heightWeight = 1,
  }) : assert(captionWidthFactor > 0 && captionWidthFactor <= 1),
       assert(captionTextScale > 0),
       assert(heightWeight > 0);

  static const silent = ComicPanel();
}

/// One page image, either a three-panel comic page or a clean title card.
class ComicPage {
  final String title;
  final String subtitle;
  final String imagePrompt;
  final bool screenplay;
  final String moralImagePath;
  final String imagePath;
  final int chapter;
  final ComicPageLayout layout;
  final double aspectRatio;
  final ComicPanel? top;
  final ComicPanel? middle;
  final ComicPanel? bottom;
  final bool integratedLettering;

  const ComicPage.threePanels({
    this.title = '',
    this.imagePrompt = '',
    this.screenplay = false,
    this.moralImagePath = '',
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.middle,
    required this.bottom,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.threePanels,
       subtitle = '',
       integratedLettering = false;

  const ComicPage.twoPanels({
    this.title = '',
    this.imagePrompt = '',
    this.screenplay = false,
    this.moralImagePath = '',
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.bottom,
    this.aspectRatio = comicPageAspectRatio,
    this.integratedLettering = false,
  }) : layout = ComicPageLayout.twoPanels,
       subtitle = '',
       middle = null;

  const ComicPage.titleCard({
    this.title = '',
    this.subtitle = '',
    this.imagePrompt = '',
    this.screenplay = false,
    this.moralImagePath = '',
    required this.imagePath,
    required this.chapter,
    this.aspectRatio = comicPageAspectRatio,
  }) : layout = ComicPageLayout.titleCard,
       integratedLettering = false,
       top = null,
       middle = null,
       bottom = null;

  const ComicPage.singlePanel({
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.aspectRatio,
  }) : layout = ComicPageLayout.singlePanel,
       title = '',
       subtitle = '',
       imagePrompt = '',
       screenplay = false,
       moralImagePath = '',
       integratedLettering = true,
       middle = null,
       bottom = null;

  List<ComicPanel> get panels => switch (layout) {
    ComicPageLayout.twoPanels => [top!, bottom!],
    ComicPageLayout.threePanels => [top!, middle!, bottom!],
    ComicPageLayout.titleCard => const [],
    ComicPageLayout.singlePanel => [top!],
  };
}
