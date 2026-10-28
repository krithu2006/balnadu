// Flutter-rendered evidence from the production story and comic readers.
// Run once before changing the header, then again with TITLE_CAPTURE_PHASE=after.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'layered_manuscript_review_test.dart' show warm;

const phase = String.fromEnvironment(
  'TITLE_CAPTURE_PHASE',
  defaultValue: 'after',
);
const root = '.codex-review/final_app_visual_consistency/fix2_title';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final width in [320.0, 390.0]) {
    for (final comic in [false, true]) {
      testWidgets(
        '$phase Shravanabelagola ${comic ? 'comic' : 'story'} $width',
        (tester) async {
          final theme = await initialize();
          const locale = LanguageService.english;
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          Get.find<SettingsService>().setAudioNarrationEnabled(false);
          tester.view.physicalSize = Size(width, width == 320 ? 740 : 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final key = GlobalKey();
          await tester.pumpWidget(
            GetMaterialApp(
              debugShowCheckedModeBanner: false,
              translations: AppTranslations(),
              locale: locale,
              fallbackLocale: locale,
              theme: theme.themeData,
              home: RepaintBoundary(
                key: key,
                child: comic
                    ? ComicReaderScreen(storyId: 'shravanabelagola')
                    : StoryReaderScreen(storyId: 'shravanabelagola'),
              ),
            ),
          );
          // The opening prose scene is intentionally text-only. The comic has
          // artwork and must decode it before its screenshot is taken.
          if (comic) {
            await warm(tester);
          } else {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 300)),
            );
          }
          await tester.pumpAndSettle();
          final titleKey = ValueKey(
            comic ? 'comic_header_title' : 'story_reader_header_title',
          );
          final title = find.byKey(titleKey);
          final titleRect = tester.getRect(title);
          final stem = '${comic ? 'comic' : 'story'}_${width.toInt()}_en';
          final path = '$root/$phase/$stem.png';
          await tester.runAsync(() async {
            final image =
                await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 1.5);
            try {
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(path);
              await file.parent.create(recursive: true);
              await file.writeAsBytes(data!.buffer.asUint8List());
            } finally {
              image.dispose();
            }
          });
          final trace = {
            'screen': comic ? 'comic' : 'story',
            'viewport': [width, width == 320 ? 740 : 844],
            'locale': 'en',
            'title': tester.widget<Text>(title).data,
            'titleRect': [
              titleRect.left,
              titleRect.top,
              titleRect.width,
              titleRect.height,
            ],
          };
          File('$root/$phase/$stem.json').writeAsStringSync(
            const JsonEncoder.withIndent('  ').convert(trace),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
