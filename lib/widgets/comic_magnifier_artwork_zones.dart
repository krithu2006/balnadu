import '../models/comic_page.dart';

/// Manually reviewed illustration geometry, normalized within each panel.
/// These masks describe complete characters, expressions and story actions;
/// they are not recognition estimates. Unreviewed panels are protected in full.
/// Panel-authored magnifierAvoidZones take precedence over this optional map.
List<ComicOverlayZone> comicMagnifierArtworkZones(String pageId, int panel) =>
    _zones[pageId]?.elementAtOrNull(panel) ?? const [];

const _zones = <String, List<List<ComicOverlayZone>>>{
  'assets/stories/bahubali/comic/page_02.jpeg': [
    [
      ComicOverlayZone(.04, 0, .30, .78), // King, crown, expression and throne.
      ComicOverlayZone(
        .35,
        .06,
        .39,
        .94,
      ), // Complete dance, including hands/feet.
      ComicOverlayZone(0, .57, .20, .43), // Foreground reactions.
      ComicOverlayZone(.32, .18, .68, .50), // Audience expressions.
      ComicOverlayZone(.80, .55, .20, .45),
    ],
    [
      ComicOverlayZone(.12, 0, .73, 1), // Dance and sudden loss of balance.
      ComicOverlayZone(0, 0, .40, .57),
      ComicOverlayZone(.69, 0, .31, .72),
    ],
    [
      ComicOverlayZone(.03, 0, .31, .58), // King / religious figure and face.
      ComicOverlayZone(.45, .12, .36, .76), // Dancer and expression.
      ComicOverlayZone(.23, .58, .39, .42), // Fallen figure: principal action.
      ComicOverlayZone(.32, 0, .68, .50), // Onlookers.
      ComicOverlayZone(0, .54, .23, .46),
      ComicOverlayZone(.78, .56, .22, .44),
    ],
  ],
  'assets/stories/bahubali/comic/page_11.jpeg': [
    [ComicOverlayZone(.08, 0, .92, 1)], // Full portrait, crown and expression.
    [
      ComicOverlayZone(.14, .02, .65, .98), // Both bodies and helping hands.
      ComicOverlayZone(0, .14, 1, .56), // Audience and seated elder.
    ],
    [
      ComicOverlayZone(.02, .06, .43, .94), // Thrower and outstretched hand.
      ComicOverlayZone(.50, 0, .50, 1), // Bahubali's face and body.
      ComicOverlayZone(.36, .16, .29, .25), // Disc in flight.
      ComicOverlayZone(0, .36, 1, .54), // Audience expressions.
    ],
  ],
};
