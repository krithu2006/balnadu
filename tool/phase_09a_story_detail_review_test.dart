import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';

import '../test/phase_06a_notifications_ui_test.dart' show frames, mount;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final (id, width, locale, dark, scale) in [
    ('vidyucchora', 390.0, 'en', false, 1.0),
    ('parshvanath', 390.0, 'en', false, 1.0),
    ('parshvanath', 360.0, 'en', false, 1.0),
    ('bahubali', 390.0, 'en', false, 1.0),
    ('chanakya_muni', 430.0, 'kn', true, 1.0),
    ('shravanabelagola', 320.0, 'hi', false, 1.0),
    ('bahubali', 320.0, 'hi', true, 1.7),
  ]) {
    testWidgets('$id $width $locale $scale', (tester) async {
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary: boundary,
        width: width,
        code: locale,
        dark: dark,
        scale: scale,
        disabledAnimations: scale > 1,
        accessibleNavigation: scale > 1,
      );
      Get.to<void>(() => BahubaliDetailScreen(storyOverride: storyForId(id)));
      await frames(tester, 650);
      await waitAssets(tester);
      await capture(
        tester,
        boundary,
        'screenshots/$id-${width.toInt()}-$locale-$scale.png',
      );
      expect(tester.takeException(), isNull);
    });
  }
}
