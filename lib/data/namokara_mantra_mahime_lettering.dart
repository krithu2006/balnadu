import '../models/comic_page.dart';

typedef _Placement = (ComicOverlayZone, String?, BubbleTail?, double?);

// Each pocket is measured in one panel and shared by all three languages.
const _placements = <_Placement>[
  (ComicOverlayZone(.025, .02, .59, .25), null, null, null),
  (
    ComicOverlayZone(.13, .016, .51, .24),
    'Vibhishana',
    BubbleTail.bottomRight,
    .70,
  ),
  (ComicOverlayZone(.282, .015, .46, .33), null, null, null),
  (ComicOverlayZone(.025, .02, .57, .22), null, null, null),
  (ComicOverlayZone(.51, .022, .45, .245), null, null, null),
  (ComicOverlayZone(.035, .014, .64, .155), null, null, null),
  (ComicOverlayZone(.20, .018, .55, .25), null, null, null),
  (
    ComicOverlayZone(.18, .018, .53, .24),
    'Vrishabhadhwaja',
    BubbleTail.bottomLeft,
    .12,
  ),
  (ComicOverlayZone(.26, .785, .66, .20), null, null, null),
  (
    ComicOverlayZone(.18, .012, .51, .26),
    'Padmaruchi',
    BubbleTail.bottomLeft,
    .15,
  ),
  (
    ComicOverlayZone(.32, .014, .39, .25),
    'Vrishabhadhwaja',
    BubbleTail.bottomRight,
    .93,
  ),
  (ComicOverlayZone(.13, .018, .74, .24), null, null, null),
  (ComicOverlayZone(.22, .018, .56, .23), null, null, null),
  (ComicOverlayZone(.11, .018, .73, .24), null, null, null),
];

ComicPanel namokaraComicPanel(int index, String text) {
  final (zone, speaker, tail, tip) = _placements[index];
  if (speaker != null && tail != null) {
    return ComicPanel(
      speechBubbles: [
        SpeechBubble(
          character: speaker,
          line: text,
          position: PanelAnchor.topCenter,
          tail: tail,
          tailTipFraction: tip,
          safeZone: zone,
        ),
      ],
    );
  }
  return ComicPanel(
    captions: [text],
    captionWidthFactor: zone.width,
    captionSafeZone: zone,
    // A slightly smaller starting size keeps dense copy from wrapping into
    // extra lines that the reader would have to scale down even further.
    captionTextScale: switch (index) {
      2 => .78,
      4 || 8 || 13 => .87,
      _ => 1,
    },
  );
}
