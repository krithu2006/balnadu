/// Aspect ratio (width / height) of a generated comic page.
///
/// The page art already contains three panels stacked vertically, so the
/// reader has to letterbox the image to *exactly* this ratio rather than
/// cropping it with `BoxFit.cover` — a crop would slide the panels out from
/// under their caption zones and every overlay would land on the wrong panel.
/// 2:3 matches the usual 1024x1536 portrait page. If the real pages come out
/// at a different ratio, change this one number and the zones re-align.
const double comicPageAspectRatio = 2 / 3;

/// Which corner of a panel *zone* an overlay is pinned to.
///
/// Anchors are relative to the zone (one third of the page), not the screen,
/// so `topLeft` on the middle panel means the top-left of that middle panel.
enum PanelAnchor { topLeft, topRight, bottomLeft, bottomRight }

/// A single line of dialogue, pinned near the speaking character.
class SpeechBubble {
  final String character;
  final String line;
  final PanelAnchor position;

  const SpeechBubble({
    required this.character,
    required this.line,
    required this.position,
  });
}

/// The text overlaid on one of a page's three panels.
///
/// Holds no image of its own — the artwork for all three panels lives in the
/// parent [ComicPage.imagePath] as one combined image, and this just says what
/// text goes where within its third of it.
///
/// Convention for the data in `sample_comic.dart`: when a zone carries both a
/// caption and a bubble, put them in *opposite vertical halves* of the zone
/// (caption `topLeft` + bubble `bottomRight`, say). Panels are only a third of
/// a page tall, so two overlays in the same half will crowd each other and
/// risk covering a face.
///
/// Strings arrive already resolved for the current locale (same convention as
/// [StoryPage.title]/[StoryPage.text] calling `.tr`), so Hindi and Kannada
/// need only new translation keys, never a change here.
class ComicPanel {
  /// Short third-person narration boxes, one sentence each. May be empty for
  /// a panel that carries only dialogue, or that the art speaks for alone.
  final List<String> captions;

  /// Corner of the zone the caption stack sits in.
  final PanelAnchor captionAnchor;

  final List<SpeechBubble> speechBubbles;

  const ComicPanel({
    this.captions = const [],
    this.captionAnchor = PanelAnchor.topLeft,
    this.speechBubbles = const [],
  });

  /// A panel the art tells on its own, with no text over it.
  static const ComicPanel silent = ComicPanel();
}

/// One full comic page: a single image holding three panels stacked top to
/// bottom (with the black gutters already drawn into the art), plus the text
/// that belongs over each of those three panels.
///
/// This is the unit the reader pages through — 14 of them for Bahubali, not
/// one screen per panel. All three panels' captions and bubbles are on screen
/// at once, the way a real printed page reads.
class ComicPage {
  final String imagePath;

  /// 1-based chapter this page belongs to, matching [StoryChapter.number].
  /// Chapters break on page boundaries so the reader's chapter gate can fire
  /// between pages.
  final int chapter;

  final ComicPanel top;
  final ComicPanel middle;
  final ComicPanel bottom;

  const ComicPage({
    required this.imagePath,
    required this.chapter,
    required this.top,
    required this.middle,
    required this.bottom,
  });

  /// The three panels in reading order, for laying out the zone overlays.
  List<ComicPanel> get panels => [top, middle, bottom];
}
