import '../models/comic_page.dart';

/// Manually reviewed illustration geometry, normalized within each panel.
/// These masks describe complete characters, expressions and story actions;
/// they are not recognition estimates. Unreviewed panels use proximity and
/// edge placement, without inventing face locations or changing page layout.
/// Panel-authored magnifierAvoidZones take precedence over this optional map.
List<ComicOverlayZone> comicMagnifierArtworkZones(String pageId, int panel) =>
    _zones[pageId]?.elementAtOrNull(panel) ?? const [];

/// Tighter reviewed face/gesture masks for dense illustrations.
/// Used when the full-character masks leave no nearby room for the passage.
List<ComicOverlayZone> comicMagnifierCriticalZones(String pageId, int panel) =>
    _critical[pageId]?.elementAtOrNull(panel) ??
    comicMagnifierArtworkZones(pageId, panel);

/// Reviewed expressions from the same authored masks, retained even when a
/// dense caption needs a compact reading window over less important details.
/// Indices refer to the explicit geometry below; no runtime face inference.
List<ComicOverlayZone> comicMagnifierFaceZones(String pageId, int panel) {
  final zones = comicMagnifierCriticalZones(pageId, panel);
  final indices = _faces[pageId]?.elementAtOrNull(panel);
  return indices == null ? zones : [for (final i in indices) zones[i]];
}

const _faces = <String, List<List<int>>>{
  'assets/stories/bahubali/comic/page_02.jpeg': [
    [0, 2, 4, 5, 6],
    [0, 3, 4],
    [0, 1, 2, 3],
  ],
  'assets/stories/bahubali/comic/page_03.jpeg': [
    [0, 1, 4, 6],
    [0],
    [0],
  ],
};

const _critical = <String, List<List<ComicOverlayZone>>>{
  'assets/stories/bahubali/comic/page_03.jpeg': [
    [
      ComicOverlayZone(.16, .01, .08, .22), // King's crown and face.
      ComicOverlayZone(.63, .22, .09, .18), // Dancer's face.
      ComicOverlayZone(.525, .23, .05, .075), // Raised hand.
      ComicOverlayZone(.755, .50, .055, .075), // Extended hand.
      ComicOverlayZone(.32, .30, .68, .25), // Audience expressions.
      ComicOverlayZone(.61, .91, .08, .08), // Supporting foot.
      ComicOverlayZone(.91, .73, .09, .27), // Foreground expression.
    ],
    [
      ComicOverlayZone(
        .26,
        .05,
        .12,
        .32,
      ), // Rishabhadeva's head and expression.
      ComicOverlayZone(.30, .53, .22, .29), // Both hands and the removed crown.
    ],
    [
      ComicOverlayZone(0, 0, 1, .28), // All three expressions and onlookers.
      ComicOverlayZone(.44, .57, .08, .15), // Hand pointing to the kingdom map.
      ComicOverlayZone(.55, .53, .09, .10), // Supporting hand at the map.
      ComicOverlayZone(.84, .68, .10, .10), // Bahubali's hand at the table.
    ],
  ],
  'assets/stories/bahubali/comic/page_02.jpeg': [
    [
      ComicOverlayZone(.09, .03, .19, .31), // King's crown and expression.
      ComicOverlayZone(.39, .09, .09, .13), // Raised hand.
      ComicOverlayZone(.485, .14, .095, .18), // Dancer's face.
      ComicOverlayZone(.61, .39, .075, .105), // Outstretched hand.
      ComicOverlayZone(.33, .30, .67, .20), // Audience expressions.
      ComicOverlayZone(0, .60, .10, .25),
      ComicOverlayZone(.93, .65, .07, .27),
      ComicOverlayZone(.45, .91, .08, .075), // Supporting foot.
      ComicOverlayZone(.59, .77, .06, .08), // Lifted foot.
    ],
    [
      ComicOverlayZone(.47, .08, .15, .29), // Dancer's face.
      ComicOverlayZone(.36, 0, .11, .26), // Raised arm.
      ComicOverlayZone(.62, .47, .20, .34), // Central hand gesture.
      ComicOverlayZone(0, 0, .35, .43),
      ComicOverlayZone(.69, 0, .31, .43),
    ],
    [
      ComicOverlayZone(.09, .015, .23, .43), // Divine figure and raised hand.
      ComicOverlayZone(.45, .16, .27, .34), // Dancer's face and reaching hand.
      ComicOverlayZone(.28, .68, .18, .20), // Fallen figure's face.
      ComicOverlayZone(.36, 0, .64, .36), // Audience expressions.
    ],
  ],
};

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
