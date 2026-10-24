// Opt-in host Flutter evidence from the actual production detail screen.
// No alternative buttons, screenshots, artwork or layout are substituted.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment(
  'STORY_SPRING_PHASE',
  defaultValue: 'after',
);
const output = '.codex-review/story_detail_spring/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    for (final resume in [false, true]) {
      final stem = '${dark ? 'dark' : 'light'}${resume ? '_resume' : ''}';
      testWidgets('$phase $stem actual story detail pointer capture', (
        t,
      ) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final theme = await initialize();
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        Get.locale = LanguageService.english;
        Get.find<LanguageService>().currentLocale.value =
            LanguageService.english;
        if (resume) {
          Get.find<ProgressService>().readerPositions['bahubali'] = 2;
          Get.find<ProgressService>().comicPositions['bahubali'] = 2;
        }
        final boundary = GlobalKey();
        await t.pumpWidget(
          GetMaterialApp(
            debugShowCheckedModeBanner: false,
            translations: AppTranslations(),
            locale: LanguageService.english,
            fallbackLocale: LanguageService.english,
            theme: theme.themeData,
            home: RepaintBoundary(
              key: boundary,
              child: BahubaliDetailScreen(
                storyOverride: storyForId('bahubali'),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        // Allow real asset decoding while continuing the fake frame clock.
        for (var attempt = 0; attempt < 6; attempt++) {
          await t.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 150));
          });
          await t.pump(const Duration(milliseconds: 300));
        }
        expect(
          t
              .widgetList<RawImage>(find.byType(RawImage))
              .any((w) => w.image != null),
          isTrue,
          reason: 'The production hero artwork must decode before capture.',
        );
        final bounds = <String, Object>{};
        Future<void> capture(String name) async {
          await t.pump();
          await t.runAsync(() async {
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('$output/$name.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await capture('${stem}_rest');
        for (final action in ['story', 'comic']) {
          final button = find.byKey(ValueKey('story_detail_read_$action'));
          final rect = t.getRect(button);
          bounds[action] = <double>[
            rect.left,
            rect.top,
            rect.width,
            rect.height,
          ];
          var frame = 0;
          Future<void> frameCapture() => capture(
            'frames/${stem}_$action/${(frame++).toString().padLeft(4, '0')}',
          );
          await frameCapture();
          final gesture = await t.startGesture(t.getCenter(button));
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 33));
            await frameCapture();
          }
          await capture('${stem}_${action}_pressed');
          // Cancellation preserves the real screen, and exercises its actual
          // return-to-rest path without changing or delaying its tap callback.
          await gesture.cancel();
          for (var i = 0; i < 20; i++) {
            await t.pump(const Duration(milliseconds: 33));
            await frameCapture();
            if (i == 2) await capture('${stem}_${action}_release');
          }
          await t.pumpAndSettle();
          await capture('${stem}_${action}_settled');
          expect(t.takeException(), isNull);
        }
        File(
          '$output/${stem}_geometry.json',
        ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(bounds));
      });
    }
  }
}
