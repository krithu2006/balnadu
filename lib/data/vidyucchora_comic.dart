import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'vidyucchora_art_direction.dart';
import 'vidyucchora_story.dart';
import 'vidyucchora_translations.dart';

/// Every comic page maps to the same source page, including the final moral.
/// The generated artwork contains no lettering; captions and dialogue remain
/// localized Flutter overlays in measured pockets clear of every face.
List<ComicPage> vidyucchoraComicPages() {
  final strings = vidyucchoraTextFor(Get.locale?.languageCode ?? 'en');
  return List.generate(vidyucchoraPageCount, (index) {
    final number = index + 1;
    ComicPanel panel(String side) => ComicPanel(
      heightWeight: number == 17 ? (side == 't' ? 54 : 46) : 1,
      captions: [strings['c${number}_$side']!],
      // Safe zones are broad placement pockets, not a mandate to span the
      // artwork. Narrower narration leaves more of the illustrated sky open.
      captionWidthFactor: .82,
      captionSafeZone: number == 8 && side == 'b'
          ? const ComicOverlayZone(.02, .02, .96, .20)
          : number == 11 && side == 'b'
          ? const ComicOverlayZone(.02, .02, .96, .20)
          : number == 12 && side == 't'
          ? const ComicOverlayZone(.02, .02, .76, .28)
          : number == 9 && side == 'b'
          ? const ComicOverlayZone(.02, .02, .96, .25)
          : number == 13
          ? const ComicOverlayZone(.02, .02, .70, .30)
          : const ComicOverlayZone(.02, .02, .96, .30),
      sceneDescription: strings['p${number}_title']!,
      visualDirection: vidyucchoraScenes[index][side == 't' ? 0 : 1],
      speechBubbles: strings['c${number}_${side}_d'] == null
          ? const []
          : [
              SpeechBubble(
                character: strings['c${number}_${side}_speaker']!,
                line: strings['c${number}_${side}_d']!,
                kind: number == 9 || (number == 12 && side == 'b')
                    ? BubbleKind.thought
                    : BubbleKind.speech,
                position: PanelAnchor.bottomLeft,
                tail: number == 14 && side == 'b'
                    ? BubbleTail.topLeft
                    : BubbleTail.bottomLeft,
                maxWidthFactor: .96,
                // Page 14's necklace exchange occupies the lower middle. Keep
                // the plea below the hands, in the foreground paving band.
                safeZone: number == 14 && side == 'b'
                    ? const ComicOverlayZone(.02, .82, .96, .17)
                    : number == 18 && side == 't'
                    ? const ComicOverlayZone(.02, .80, .96, .18)
                    : const ComicOverlayZone(.02, .65, .96, .32),
              ),
            ],
    );
    return ComicPage.twoPanels(
      imagePath:
          '$vidyucchoraArtFolder/comic/page_${number.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      title: strings['p${number}_title']!,
      imagePrompt: vidyucchoraComicPrompt(index),
      moralImagePath: number == vidyucchoraPageCount
          ? '$vidyucchoraArtFolder/moral.png'
          : '',
      top: panel('t'),
      bottom: panel('b'),
    );
  });
}
