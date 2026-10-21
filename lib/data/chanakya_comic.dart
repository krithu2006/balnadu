import 'package:get/get.dart';
import '../models/comic_page.dart';
import 'chanakya_art_metadata.dart';
import 'chanakya_translations.dart';

const chanakyaComicArtFolder = 'assets/stories/chanakya_muni/comic';

// Empty pockets measured against the final generated artwork.
// Coordinates are local to one of the two equally sized 1024x768 panels.
const chanakyaCaptionZones = <String, ComicOverlayZone>{
  '1_t': ComicOverlayZone(.02, .03, .56, .25),
  '1_b': ComicOverlayZone(.42, .01, .55, .18),
  '2_t': ComicOverlayZone(.02, .025, .50, .27),
  '2_b': ComicOverlayZone(.55, .025, .43, .27),
  '3_t': ComicOverlayZone(.02, .02, .50, .20),
  '3_b': ComicOverlayZone(.40, .015, .58, .20),
  '4_t': ComicOverlayZone(.02, .02, .54, .25),
  '4_b': ComicOverlayZone(.02, .71, .40, .26),
  '5_t': ComicOverlayZone(.02, .025, .55, .27),
  '5_b': ComicOverlayZone(.55, .02, .43, .27),
  '6_t': ComicOverlayZone(.54, .02, .44, .28),
  '6_b': ComicOverlayZone(.56, .025, .42, .23),
  '7_t': ComicOverlayZone(.02, .025, .51, .28),
  '7_b': ComicOverlayZone(.02, .02, .57, .20),
  '8_t': ComicOverlayZone(.14, .02, .48, .27),
  '8_b': ComicOverlayZone(.57, .02, .41, .24),
  '9_t': ComicOverlayZone(.02, .02, .58, .23),
  '9_b': ComicOverlayZone(.51, .02, .47, .23),
  '10_t': ComicOverlayZone(.55, .02, .43, .25),
  '10_b': ComicOverlayZone(.03, .02, .59, .18),
  '11_t': ComicOverlayZone(.51, .02, .47, .27),
  '11_b': ComicOverlayZone(.02, .02, .37, .28),
  '12_t': ComicOverlayZone(.03, .03, .44, .27),
  '12_b': ComicOverlayZone(.02, .025, .48, .30),
  '13_t': ComicOverlayZone(.61, .02, .37, .31),
  '13_b': ComicOverlayZone(.02, .02, .54, .22),
  '14_t': ComicOverlayZone(.02, .02, .47, .27),
  '14_b': ComicOverlayZone(.50, .02, .48, .19),
  '15_t': ComicOverlayZone(.02, .02, .60, .20),
  '15_b': ComicOverlayZone(.02, .02, .51, .28),
  '16_t': ComicOverlayZone(.68, .025, .30, .31),
  '16_b': ComicOverlayZone(.56, .02, .42, .29),
  '17_t': ComicOverlayZone(.47, .025, .51, .26),
  '17_b': ComicOverlayZone(.02, .025, .50, .25),
  '18_t': ComicOverlayZone(.02, .02, .48, .21),
  '18_b': ComicOverlayZone(.59, .025, .39, .29),
  '19_t': ComicOverlayZone(.02, .18, .54, .21),
  '19_b': ComicOverlayZone(.53, .02, .45, .19),
  '20_t': ComicOverlayZone(.02, .02, .60, .24),
  '20_b': ComicOverlayZone(.02, .02, .60, .26),
  '21_t': ComicOverlayZone(.02, .02, .51, .21),
  '21_b': ComicOverlayZone(.47, .02, .51, .24),
  '22_t': ComicOverlayZone(.52, .02, .46, .24),
  '22_b': ComicOverlayZone(.02, .02, .52, .26),
  '23_t': ComicOverlayZone(.49, .02, .49, .26),
  '23_b': ComicOverlayZone(.02, .02, .51, .28),
  '24_t': ComicOverlayZone(.02, .02, .58, .20),
  '24_b': ComicOverlayZone(.49, .02, .49, .24),
  '25_t': ComicOverlayZone(.02, .02, .51, .30),
  '25_b': ComicOverlayZone(.02, .02, .51, .27),
  '26_t': ComicOverlayZone(.17, .02, .36, .27),
  '26_b': ComicOverlayZone(.53, .02, .45, .28),
  '27_t': ComicOverlayZone(.02, .02, .51, .29),
  '27_b': ComicOverlayZone(.53, .02, .45, .29),
  '28_t': ComicOverlayZone(.02, .02, .53, .28),
  '28_b': ComicOverlayZone(.63, .02, .35, .29),
  '29_t': ComicOverlayZone(.02, .02, .67, .18),
  '29_b': ComicOverlayZone(.40, .02, .58, .24),
  '30_t': ComicOverlayZone(.02, .02, .58, .22),
  '30_b': ComicOverlayZone(.49, .02, .49, .26),
  '31_t': ComicOverlayZone(.59, .02, .39, .28),
  '31_b': ComicOverlayZone(.02, .02, .55, .15),
  '32_t': ComicOverlayZone(.55, .02, .43, .26),
  '32_b': ComicOverlayZone(.02, .02, .43, .28),
  '33_t': ComicOverlayZone(.02, .02, .62, .21),
  // The birth/death sequence needs a wider band above both figures.
  '33_b': ComicOverlayZone(.36, .02, .62, .26),
  '34_t': ComicOverlayZone(.02, .02, .59, .25),
  '34_b': ComicOverlayZone(.56, .02, .42, .27),
  '35_t': ComicOverlayZone(.40, .02, .58, .25),
  '35_b': ComicOverlayZone(.02, .02, .59, .25),
  '36_t': ComicOverlayZone(.48, .02, .50, .25),
  '36_b': ComicOverlayZone(.02, .02, .68, .19),
  '37_t': ComicOverlayZone(.52, .02, .46, .25),
  '37_b': ComicOverlayZone(.02, .02, .49, .24),
  '38_t': ComicOverlayZone(.02, .02, .59, .16),
  '38_b': ComicOverlayZone(.55, .02, .43, .27),
  '39_t': ComicOverlayZone(.47, .02, .51, .20),
  '39_b': ComicOverlayZone(.51, .02, .47, .23),
  '40_t': ComicOverlayZone(.02, .02, .56, .23),
  '40_b': ComicOverlayZone(.61, .02, .37, .30),
  '41_t': ComicOverlayZone(.56, .02, .42, .26),
  '41_b': ComicOverlayZone(.03, .02, .60, .28),
};
const chanakyaDialogueZones = <String, (ComicOverlayZone, BubbleTail)>{
  '3_t': (ComicOverlayZone(.60, .02, .38, .21), BubbleTail.bottomRight),
  '5_b': (ComicOverlayZone(.02, .02, .51, .27), BubbleTail.bottomRight),
  '6_b': (ComicOverlayZone(.02, .02, .51, .23), BubbleTail.bottomRight),
  '7_t': (ComicOverlayZone(.56, .025, .42, .28), BubbleTail.bottomLeft),
  '9_b': (ComicOverlayZone(.02, .02, .45, .21), BubbleTail.bottomRight),
  '12_b': (ComicOverlayZone(.56, .025, .42, .30), BubbleTail.bottomRight),
  '15_b': (ComicOverlayZone(.56, .02, .42, .28), BubbleTail.bottomLeft),
  '16_b': (ComicOverlayZone(.02, .02, .51, .29), BubbleTail.bottomRight),
  '18_t': (ComicOverlayZone(.54, .02, .44, .21), BubbleTail.bottomRight),
  '21_t': (ComicOverlayZone(.56, .02, .42, .19), BubbleTail.bottomRight),
  '23_b': (ComicOverlayZone(.56, .02, .42, .28), BubbleTail.bottomRight),
  '25_t': (ComicOverlayZone(.56, .02, .42, .30), BubbleTail.bottomRight),
  '25_b': (ComicOverlayZone(.56, .02, .42, .27), BubbleTail.bottomRight),
  '26_t': (ComicOverlayZone(.56, .02, .42, .27), BubbleTail.bottomRight),
  '26_b': (ComicOverlayZone(.02, .02, .46, .28), BubbleTail.bottomRight),
  '27_t': (ComicOverlayZone(.56, .02, .42, .29), BubbleTail.bottomRight),
  '27_b': (ComicOverlayZone(.02, .02, .46, .29), BubbleTail.bottomRight),
  '32_b': (ComicOverlayZone(.48, .02, .50, .28), BubbleTail.bottomLeft),
};

// Tail tips are fractions of the bubble width, aimed at the drawn speaker.
// Keep this separate from caption placement: narration never identifies a speaker.
const chanakyaDialogueTailTips = <String, double>{
  '3_t': .58, // Kapi, right.
  '5_b': .60, // Vasantaka, left.
  '6_b': .55, // Kapi, left.
  '7_t': .30, // Subandhu, right.
  '9_b': .62, // Vasantaka, left.
  '12_b': .50, // Subandhu, right.
  '15_b': .40, // Subandhu, right.
  '16_b': .82, // Chanakya, left of the palace door.
  '18_t': .50, // Disguised Chanakya, right.
  '21_t': .50, // Chanakya, right of Chandrabhukta.
  '23_b': .65, // Chanakya, right of the earth mound.
  '25_t': .50, // Chanakya, right.
  '25_b': .50, // Elderly woman, right.
  '26_t': .50, // Elderly woman, right.
  '26_b': .65, // Elderly woman, left.
  '27_t': .50, // Chanakya, right.
  '27_b': .65, // Elderly woman, left.
  '32_b': .05, // Chanakya, centre beside the chariot wheel.
};

List<ComicPage> chanakyaComicPages() {
  final strings = chanakyaTextFor(Get.locale?.languageCode ?? 'en');
  ComicPanel panel(int index, bool top) {
    final n = index + 1;
    final side = top ? 't' : 'b';
    final key = 'chanakya_c${n}_$side';
    final pocket = '${n}_$side';
    final notes = top
        ? chanakyaComicPlacementNotes[index].$1
        : chanakyaComicPlacementNotes[index].$2;
    final caption = strings[key]!.trim();
    final dialogue = strings['${key}_d1'];
    final hasDialogue = dialogue != null && dialogue.trim().isNotEmpty;
    final right = notes.split(';').first.contains('right');
    final low = notes.split(';').first.contains('lower');
    final captionZone =
        chanakyaCaptionZones[pocket] ??
        ComicOverlayZone(right ? .37 : .025, low ? .72 : .025, .60, .25);
    final bubbleLayout =
        chanakyaDialogueZones[pocket] ??
        (
          ComicOverlayZone(right ? .025 : .53, .32, .44, .30),
          right ? BubbleTail.bottomRight : BubbleTail.bottomLeft,
        );
    return ComicPanel(
      sceneDescription: top
          ? chanakyaComicScenes[index].$1
          : chanakyaComicScenes[index].$2,
      visualDirection: notes,
      captions: caption.isEmpty ? const [] : [caption],
      captionSafeZone: captionZone,
      captionWidthFactor: .60,
      heightWeight: 1,
      speechBubbles: [
        if (hasDialogue)
          SpeechBubble(
            character: strings['${key}_d1_speaker']!,
            line: dialogue,
            position: right ? PanelAnchor.topLeft : PanelAnchor.topRight,
            tail: bubbleLayout.$2,
            tailTipFraction: chanakyaDialogueTailTips[pocket],
            safeZone: bubbleLayout.$1,
            maxWidthFactor: .44,
          ),
      ],
    );
  }

  return List.generate(
    41,
    (index) => ComicPage.twoPanels(
      imagePath: chanakyaComicImages[index],
      chapter: 1,
      top: panel(index, true),
      bottom: panel(index, false),
    ),
  );
}
