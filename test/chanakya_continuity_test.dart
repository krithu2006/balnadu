import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/chanakya_comic.dart';
import 'package:jain_stories_app/data/chanakya_story.dart';
import 'package:jain_stories_app/data/chanakya_translations.dart';

void main() {
  final manifest =
      jsonDecode(
            File(
              'docs/content/chanakya/chanakya_manifest.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final fixture = jsonDecode(
    File('test/fixtures/chanakya_approved_content.json').readAsStringSync(),
  );

  test('screenplay, manifest, fixture and live readers stay in sync', () {
    expect(manifest, fixture);
    final script = File(
      'docs/content/chanakya/chanakya_comic_kn_hi_en.md',
    ).readAsStringSync();
    final pages = manifest['pages'] as List;
    expect(pages, hasLength(41));
    for (final code in ['kn', 'hi', 'en']) {
      Get.locale = Locale(code);
      final comic = chanakyaComicPages();
      final story = chanakyaMuniStory();
      final strings = chanakyaTextFor(code);
      expect(comic, hasLength(41));
      expect(story.pages, hasLength(42));
      for (var i = 0; i < 41; i++) {
        final source = pages[i] as Map;
        expect(source['page'], i + 1);
        expect(story.pages[i].text, source['story_text'][code]);
        expect(comic[i].imagePath, source['comic_image']);
        expect(comic[i].panels, hasLength(2));
        for (final (side, key, panel) in [
          ('top', 't', comic[i].top!),
          ('bottom', 'b', comic[i].bottom!),
        ]) {
          final data = source['comic_panels'][side] as Map;
          final caption = data['caption_$code'] as String;
          expect(caption.trim(), isNotEmpty);
          expect(
            script,
            contains('**Caption (${code.toUpperCase()}):** $caption'),
          );
          expect(strings['chanakya_c${i + 1}_$key'], caption);
          expect(panel.captions.single, caption);
          expect(panel.sceneDescription, data['scene']);
        }
      }
      expect(story.pages.last.text, manifest['moral']['text'][code]);
    }
  });

  test('key transitions and Jain ending remain understandable', () {
    final en = chanakyaTextFor('en');
    expect(en['chanakya_c1_b'], contains('go back in time'));
    expect(en['chanakya_c7_t'], contains("Kapi's son Subandhu"));
    expect(en['chanakya_c11_b'], contains('Subandhu'));
    expect(en['chanakya_c15_b'], contains('humiliate'));
    expect(en['chanakya_c16_b'], contains('vowed'));
    expect(en['chanakya_c19_b'], contains('Chandrabhukta'));
    expect(en['chanakya_c20_b'], contains('resist poison'));
    expect(en['chanakya_c26_b'], contains('cooler edge'));
    expect(en['chanakya_c27_b'], contains('before attacking'));
    expect(en['chanakya_c33_t'], contains('poison'));
    expect(en['chanakya_c33_b'], contains('Bindusagara'));
    expect(en['chanakya_c33_b'], contains('drop on his head'));
    expect(en['chanakya_c34_t'], contains('grieving for Chandramati'));
    expect(chanakyaKN['chanakya_c38_t'], startsWith('ತನ್ನನ್ನು ಕ್ಷಮಿಸಿದ್ದ'));
    expect(en['chanakya_c36_t'], contains('Acharya Mativara'));
    expect(en['chanakya_c36_b'], contains('Digambara Jain monk'));
    expect(
      en['chanakya_c37_b'],
      contains("opening scene's Sona River cowshed"),
    );
    expect(
      en['chanakya_c41_b'],
      contains('Sarvartha Vimana of Sanatkumara Kalpa'),
    );
    expect(en['chanakya_c41_b'], isNot(contains('moksha')));
    for (final code in ['kn', 'hi', 'en']) {
      final text = chanakyaTextFor(code);
      for (final number in [1, 7, 16, 19, 27, 33, 34, 36, 37, 41]) {
        expect(text['chanakya_c${number}_t']?.trim(), isNotEmpty);
        expect(text['chanakya_c${number}_b']?.trim(), isNotEmpty);
      }
    }
  });
}
