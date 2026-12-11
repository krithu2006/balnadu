import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/phase_06a_notifications_ui_test.dart' show frames, mount;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_03a_reader_review_test.dart' show capture, root;

const _phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final (id, width, height, locale, dark, scale, peacock) in [
    for (final story in allStories())
      (story.id, 390.0, 844.0, 'en', false, 1.0, false),
    ('parshvanath', 360.0, 780.0, 'en', false, 1.0, false),
    ('chanakya_muni', 430.0, 932.0, 'kn', true, 1.0, true),
    ('shravanabelagola', 320.0, 740.0, 'hi', false, 1.0, false),
    ('bahubali', 320.0, 740.0, 'hi', true, 1.7, false),
    ('vidyucchora', 390.0, 1000.0, 'en', true, 1.0, false),
    ('padmavathi_hombucha', 800.0, 1100.0, 'kn', false, 1.0, true),
    ('namokara_mantra_mahime', 1280.0, 900.0, 'en', true, 1.0, true),
  ]) {
    final suffix = height == 1000 ? '-tall' : '';
    final name = '$id-${width.toInt()}-$locale-$scale$suffix';
    testWidgets(name, (tester) async {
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
      tester.view.physicalSize = Size(width, height);
      if (peacock) {
        Get.find<AppThemeService>().setColorTheme(AppColorTheme.peacock);
      }
      final story = storyForId(id);
      Get.to<void>(() => BahubaliDetailScreen(storyOverride: story));
      await frames(tester, 650);
      final hero = find.byKey(const ValueKey('story_detail_hero_image'));
      final raw = find.descendant(of: hero, matching: find.byType(RawImage));
      for (var attempt = 0; attempt < 100; attempt++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (raw.evaluate().isNotEmpty &&
            tester.renderObject<RenderImage>(raw).image != null) {
          break;
        }
      }
      final image = tester.renderObject<RenderImage>(raw);
      expect(image.image, isNotNull, reason: storyDetailArtworkPath(story));
      final source = Size(
        image.image!.width.toDouble(),
        image.image!.height.toDouble(),
      );
      final box = tester.getRect(raw);
      final fitted = applyBoxFit(image.fit!, source, box.size);
      final painted = image.alignment
          .resolve(TextDirection.ltr)
          .inscribe(fitted.destination, box);
      final nav = tester.getRect(find.byType(GlassNavCluster));
      final actions = [
        for (final mode in ['story', 'comic'])
          find.byKey(ValueKey('story_detail_read_$mode')),
      ];
      final actionsAboveNav = actions.every(
        (action) => tester.getRect(action).bottom <= nav.top,
      );
      await capture(tester, boundary, 'screenshots/$name.png');
      if (_phase == 'after') {
        expect(painted.width, closeTo(box.width, .5));
        expect(painted.height, closeTo(box.height, .5));
        if (id != 'bahubali') expect(fitted.source, source);
        if (scale == 1) {
          expect(actionsAboveNav, isTrue);
        } else {
          await tester.drag(
            find.byKey(const ValueKey('story_detail_scroll')),
            const Offset(0, -500),
          );
          await tester.pumpAndSettle();
          for (final action in actions) {
            expect(tester.getRect(action).bottom, lessThanOrEqualTo(nav.top));
          }
        }
      }
      final output = File('$root/measurements/$name.json');
      await tester.runAsync(() async {
        await output.create(recursive: true);
        await output.writeAsString(
          const JsonEncoder.withIndent('  ').convert({
            'asset': storyDetailArtworkPath(story),
            'viewport': [width, height],
            'palette': peacock ? 'Peacock' : 'Signature',
            'dark': dark,
            'source': [source.width, source.height],
            'fit': image.fit!.name,
            'sourcePainted': [fitted.source.width, fitted.source.height],
            'frame': [box.left, box.top, box.width, box.height],
            'painted': [
              painted.left,
              painted.top,
              painted.width,
              painted.height,
            ],
            'actionsAboveNavAtRest': actionsAboveNav,
          }),
        );
      });
      expect(tester.takeException(), isNull);
    });
  }
}
