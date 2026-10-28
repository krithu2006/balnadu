// Opt-in before/after evidence from the production Search and Comic widgets.
// Run with --dart-define=FINAL_VISUAL_PHASE=before or after.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts, settle;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const _root = '.codex-review/final_app_visual_consistency';
const _phase = String.fromEnvironment(
  'FINAL_VISUAL_PHASE',
  defaultValue: 'before',
);

List<double> _rect(Rect rect) => [rect.left, rect.top, rect.right, rect.bottom];

void _writeJson(String stem, Object value) {
  final file = File('$_root/geometry/${stem}_$_phase.json');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(value));
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundary,
  String stem,
) async {
  await tester.pump();
  await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_root/screenshots/$_phase/$stem.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final config in [
    (390, 'en', false),
    (390, 'en', true),
    (360, 'en', false),
    (412, 'en', false),
    (320, 'hi', false),
    (320, 'kn', false),
    (600, 'en', false),
    (1024, 'en', false),
  ]) {
    testWidgets('Search $_phase ${config.$1} ${config.$2} dark=${config.$3}', (
      tester,
    ) async {
      final theme = await initialize();
      final locale = Locale(config.$2);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(config.$3 ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = Size(config.$1.toDouble(), 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: theme.themeData,
          builder: (context, child) =>
              RepaintBoundary(key: boundary, child: child!),
          home: HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      Get.find<HomeController>().changeTab(1);
      await tester.pumpAndSettle();
      await waitAssets(tester);

      final stem =
          'search_${config.$1}_${config.$2}_${config.$3 ? 'dark' : 'light'}';
      final cards = <String, Object>{};
      for (final story in allStories()) {
        final card = find.byKey(ValueKey('discover_story_${story.id}'));
        final cover = find.byKey(ValueKey('discover_cover_${story.id}'));
        final title = find.descendant(
          of: card,
          matching: find.text(story.title),
        );
        final description = find.descendant(
          of: card,
          matching: find.text(story.storyCardDescription),
        );
        final cardRect = tester.getRect(card);
        final coverRect = tester.getRect(cover);
        final titleRect = tester.getRect(title);
        final descriptionRect = tester.getRect(description);
        cards[story.id] = {
          'card_rect_dp': _rect(cardRect),
          'cover_rect_dp': _rect(coverRect),
          'title_rect_dp': _rect(titleRect),
          'description_rect_dp': _rect(descriptionRect),
          'cover_to_title_gap_dp': titleRect.top - coverRect.bottom,
          'bottom_blank_dp': cardRect.bottom - descriptionRect.bottom,
        };
      }
      _writeJson(stem, {
        'source': 'production HomeScreen/SearchTab widgets',
        'phase': _phase,
        'viewport_dp': [config.$1, 844],
        'locale': config.$2,
        'dark': config.$3,
        'rail_rect_dp': _rect(
          tester.getRect(find.byKey(const ValueKey('discover_story_rail'))),
        ),
        'cards': cards,
      });
      await _capture(tester, boundary, stem);
      expect(tester.takeException(), isNull);
    });
  }

  for (final config in [
    ('bahubali', 1, 'en', false),
    ('bahubali', 1, 'hi', false),
    // These are the Shravanabelagola chapter pages visible in the recording.
    ('shravanabelagola', 1, 'en', false),
    ('shravanabelagola', 2, 'en', false),
    ('chanakya_muni', 0, 'en', false),
    ('vidyucchora', 0, 'en', false),
    ('vidyucchora', 0, 'hi', false),
    ('vidyucchora', 0, 'kn', false),
    ('gajakumara_muni', 0, 'kn', false),
    ('bahubali', 1, 'en', true),
  ]) {
    testWidgets(
      'Comic $_phase ${config.$1} page=${config.$2 + 1} ${config.$3} dark=${config.$4}',
      (tester) async {
        final theme = await initialize();
        final locale = Locale(config.$3);
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.find<ProgressService>().saveComicPosition(config.$1, config.$2);
        theme.setMode(config.$4 ? AppThemeMode.dark : AppThemeMode.light);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          GetMaterialApp(
            debugShowCheckedModeBanner: false,
            translations: AppTranslations(),
            locale: locale,
            theme: theme.themeData,
            builder: (context, child) =>
                RepaintBoundary(key: boundary, child: child!),
            home: ComicReaderScreen(storyId: config.$1),
          ),
        );
        // The reader has continuously scheduled visual state; a fixed sample
        // sequence is deterministic, while pumpAndSettle cannot finish.
        await settle(tester);
        await waitAssets(tester);
        await settle(tester);

        final page = comicPagesForStory(config.$1)[config.$2];
        final frameRect = tester.getRect(
          find.byKey(const ValueKey('comic_page_frame')),
        );
        final panelElements = find
            .byWidgetPredicate(
              (widget) =>
                  widget is ComicMagnifierPanel &&
                  widget.pageId == page.imagePath,
            )
            .evaluate()
            .toList();
        final targets = find.byWidgetPredicate(
          (widget) =>
              widget is ComicMagnifierTarget &&
              widget.pageId == page.imagePath &&
              widget.kind == ComicTextKind.caption,
        );
        final captions = <Object>[];
        for (final target in targets.evaluate()) {
          final widget = target.widget as ComicMagnifierTarget;
          final rect = tester.getRect(
            find.byElementPredicate((element) => identical(element, target)),
          );
          expect(rect.left, greaterThanOrEqualTo(frameRect.left));
          expect(rect.top, greaterThanOrEqualTo(frameRect.top));
          expect(rect.right, lessThanOrEqualTo(frameRect.right));
          expect(rect.bottom, lessThanOrEqualTo(frameRect.bottom));
          captions.add({
            'id': widget.id.toString(),
            'text': widget.text,
            'rect_dp': _rect(rect),
          });
        }
        if (_phase == 'after' &&
            config.$1 == 'shravanabelagola' &&
            config.$2 == 2) {
          // The painted dividers in source page_17.jpeg are at 587 and 1053
          // of 1535 pixels. Both narration boxes must clear those gutters.
          final innerTop = frameRect.top + 4;
          final innerHeight = frameRect.height - 8;
          final paintedFirst = innerTop + innerHeight * 587 / 1535;
          final paintedSecond = innerTop + innerHeight * 1053 / 1535;
          final middleRect =
              (captions[1] as Map<String, Object>)['rect_dp']! as List<double>;
          final bottomRect =
              (captions[2] as Map<String, Object>)['rect_dp']! as List<double>;
          expect(middleRect[1], greaterThan(paintedFirst + 6));
          expect(bottomRect[1], greaterThan(paintedSecond + 6));
        }
        final stem =
            'comic_${config.$1}_p${config.$2 + 1}_${config.$3}_${config.$4 ? 'dark' : 'light'}';
        _writeJson(stem, {
          'source': 'production ComicReaderScreen and ComicPageView widgets',
          'phase': _phase,
          'viewport_dp': [390, 844],
          'story_id': config.$1,
          'page_index': config.$2,
          'image_path': page.imagePath,
          'image_aspect_ratio': page.aspectRatio,
          'frame_rect_dp': _rect(frameRect),
          'panels': [
            for (final (index, panel) in page.panels.indexed)
              {
                'height_weight': panel.heightWeight,
                'panel_rect_dp': _rect(
                  tester.getRect(
                    find.byElementPredicate(
                      (element) => identical(element, panelElements[index]),
                    ),
                  ),
                ),
                'caption_anchor': panel.captionAnchor.name,
                'caption_width_factor': panel.captionWidthFactor,
                'caption_text_scale': panel.captionTextScale,
                'caption_safe_zone': panel.captionSafeZone == null
                    ? null
                    : [
                        panel.captionSafeZone!.left,
                        panel.captionSafeZone!.top,
                        panel.captionSafeZone!.width,
                        panel.captionSafeZone!.height,
                      ],
              },
          ],
          'captions': captions,
        });
        await _capture(tester, boundary, stem);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
