import '../models/comic_page.dart';

typedef _Lettering = (ComicOverlayZone, String?, BubbleTail?);

/// Coordinates are relative to one illustrated panel. Top and bottom entries
/// are consecutive, and each pocket is shared by all three translations.
const _placements = <_Lettering>[
  (
    ComicOverlayZone(.32, .025, .39, .22),
    'Shriyaladevi',
    BubbleTail.bottomLeft,
  ),
  (ComicOverlayZone(.025, .035, .35, .25), null, null),
  (ComicOverlayZone(.46, .79, .51, .19), null, null),
  (ComicOverlayZone(.025, .025, .46, .25), null, null),
  (ComicOverlayZone(.22, .80, .57, .18), null, null),
  (ComicOverlayZone(.035, .77, .52, .21), null, null),
  (ComicOverlayZone(.69, .75, .28, .23), null, null),
  (ComicOverlayZone(.03, .05, .32, .24), null, null),
  (ComicOverlayZone(.31, .035, .55, .23), null, null),
  (ComicOverlayZone(.22, .02, .54, .20), null, null),
  (ComicOverlayZone(.03, .77, .56, .21), null, null),
  (ComicOverlayZone(.20, .025, .67, .21), null, null),
  (ComicOverlayZone(.035, .76, .59, .22), null, null),
  (ComicOverlayZone(.47, .72, .50, .25), 'Second queen', BubbleTail.topRight),
  (ComicOverlayZone(.33, .02, .59, .19), null, null),
  (ComicOverlayZone(.37, .018, .45, .22), 'Maridatta', BubbleTail.bottomRight),
  (ComicOverlayZone(.32, .025, .61, .20), null, null),
  (ComicOverlayZone(.46, .02, .51, .21), null, null),
  (ComicOverlayZone(.035, .72, .42, .25), null, null),
  (ComicOverlayZone(.59, .035, .38, .23), null, null),
  (ComicOverlayZone(.03, .025, .43, .25), null, null),
  (ComicOverlayZone(.24, .70, .74, .28), null, null),
  (ComicOverlayZone(.03, .035, .50, .23), null, null),
  (ComicOverlayZone(.18, .025, .64, .21), null, null),
  (ComicOverlayZone(.13, .02, .74, .20), null, null),
  (ComicOverlayZone(.025, .73, .49, .25), null, null),
  (ComicOverlayZone(.025, .06, .29, .29), null, null),
  (
    ComicOverlayZone(.035, .027, .43, .27),
    'Jinadatta Raya',
    BubbleTail.bottomLeft,
  ),
  (ComicOverlayZone(.12, .023, .73, .21), null, null),
  (ComicOverlayZone(.04, .73, .92, .25), null, null),
  (ComicOverlayZone(.035, .75, .55, .23), null, null),
  (ComicOverlayZone(.47, .73, .50, .25), null, null),
];

ComicPanel padmavathiComicPanel(int index, String text) {
  final (zone, speaker, tail) = _placements[index];
  if (speaker != null && tail != null) {
    return ComicPanel(
      speechBubbles: [
        SpeechBubble(
          character: speaker,
          line: text,
          position: PanelAnchor.topCenter,
          tail: tail,
          tailTipFraction: switch (index) {
            27 => .56, // Jinadatta kneels below the middle of the bubble.
            _ => null,
          },
          safeZone: zone,
        ),
      ],
    );
  }
  return ComicPanel(
    captions: [text],
    captionWidthFactor: zone.width,
    captionSafeZone: zone,
  );
}
