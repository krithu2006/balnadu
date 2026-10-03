import 'package:get/get.dart';

import '../models/comic_page.dart';
import 'vidyucchora_story.dart';
import 'vidyucchora_translations.dart';

List<ComicPage> vidyucchoraComicPages() {
  final strings = vidyucchoraTextFor(Get.locale?.languageCode ?? 'en');
  const left = ComicOverlayZone(.025, .025, .60, .30);
  const right = ComicOverlayZone(.375, .025, .60, .30);
  const captions = <String, ComicOverlayZone>{
    '1_t': left,
    '1_b': right,
    '2_t': right,
    '3_t': left,
    '4_t': left,
    '4_b': ComicOverlayZone(.025, .69, .60, .285),
    '5_t': ComicOverlayZone(.025, .025, .75, .21),
    '6_t': ComicOverlayZone(.025, .025, .70, .24),
    '7_b': right,
    '8_b': right,
  };
  const dialogue = <String, ComicOverlayZone>{
    '3_b': right,
    '4_b': right,
    '7_t': ComicOverlayZone(.025, .025, .90, .20),
    '8_t': left,
  };
  ComicPanel panel(int page, String side) {
    final key = '${page}_$side';
    final caption = strings['c$key'];
    final line = strings['c${key}_d'];
    return ComicPanel(
      captions: caption == null ? const [] : [caption],
      captionSafeZone: captions[key],
      captionAnchor: key == '4_b'
          ? PanelAnchor.bottomLeft
          : ['1_b', '2_t', '7_b', '8_b'].contains(key)
          ? PanelAnchor.topRight
          : PanelAnchor.topLeft,
      speechBubbles: line == null
          ? const []
          : [
              SpeechBubble(
                character: page == 3
                    ? strings['jayandhara']!
                    : strings['title']!,
                line: line,
                position: page == 3 || page == 4
                    ? PanelAnchor.topRight
                    : PanelAnchor.topLeft,
                tail: BubbleTail.bottomLeft,
                maxWidthFactor: .60,
                safeZone: dialogue[key],
              ),
            ],
    );
  }

  return List.generate(8, (index) {
    final number = index + 1;
    return ComicPage.twoPanels(
      imagePath:
          '$vidyucchoraArtFolder/comic/page_${number.toString().padLeft(2, '0')}.jpg',
      chapter: 1,
      top: panel(number, 't'),
      bottom: panel(number, 'b'),
    );
  });
}
