// Opt-in evidence from the production reader, real fonts/art and actual
// single-/two-pointer gestures. No alternate magnifier implementation.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as regression;
import 'comic_floating_review_test.dart' as review;
import 'comic_visible_recognition_review_test.dart' show warmArtwork;

void main() {
  setUpAll(() async => Directory(review.output).create(recursive: true));
  setUp(review.loadFonts);
  tearDown(Get.reset);

  for (final config in [
    ('en', false),
    ('kn', false),
    ('hi', false),
    ('en', true),
  ]) {
    testWidgets('combined control ${config.$1} dark=${config.$2}', (
      tester,
    ) async {
      final theme = await initialize();
      final locale = Locale(config.$1);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.find<ProgressService>().saveComicPosition('bahubali', 1);
      theme.setMode(config.$2 ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.themeData,
          locale: locale,
          translations: AppTranslations(),
          builder: (context, child) => RepaintBoundary(
            key: key,
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: child!,
            ),
          ),
          home: ComicReaderScreen(),
        ),
      );
      await review.settle(tester);
      await warmArtwork(tester);
      await review.settle(tester);
      final stem = '${config.$1}_${config.$2 ? 'dark' : 'light'}';
      final handle = find.byKey(regression.handle);
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final viewport = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final fitted = tester.getRect(page);
      final initialDock = tester.getRect(handle);
      final controller = Get.find<ComicController>();
      final originalPage = controller.currentPage.value;
      final backup = Get.find<ProgressService>().exportBackupData();
      InteractiveViewer viewer() => regression.artworkViewer(tester);
      final transform = viewer().transformationController!;
      var frame = 0;

      Future<void> snap(String label, {bool fixed = false}) async {
        expect(
          tester.getRect(find.byType(ComicMagnifierViewingArea)),
          viewport,
        );
        if (fixed) expect(tester.getRect(page), fitted);
        final name = '${stem}_${(frame++).toString().padLeft(3, '0')}_$label';
        await review.capture(tester, key, name, pixelRatio: 1);
        final record = review.evidence[name]! as Map<String, Object>;
        record['timestampMicros'] =
            tester.binding.currentSystemFrameTimeStamp.inMicroseconds;
        record['zoomEnabled'] = tester
            .widget<ComicTextMagnifier>(find.byType(ComicTextMagnifier))
            .artworkZoomEnabled;
        record['artworkScale'] = transform.value.getMaxScaleOnAxis();
        record['matrix'] = transform.value.storage.toList();
        record['iconKeys'] = tester
            .widgetList<Icon>(
              find.descendant(of: handle, matching: find.byType(Icon)),
            )
            .map((icon) => '${icon.key}')
            .toList();
        record['recognitionScale'] = tester
            .widget<Transform>(find.byKey(regression.recognitionScale))
            .transform
            .getMaxScaleOnAxis();
        record['rippleOpacity'] = tester
            .widget<FadeTransition>(find.byKey(regression.ripple))
            .opacity
            .value;
        final visual = tester.getRect(
          find.byKey(const ValueKey('comic_magnifier_visible_handle')),
        );
        record['visibleHandleBounds'] = [
          visual.left,
          visual.top,
          visual.width,
          visual.height,
        ];
        if (record.containsKey('lens')) {
          Rect rect(Object value) {
            final v = (value as List).cast<double>();
            return Rect.fromLTWH(v[0], v[1], v[2], v[3]);
          }

          final popup = rect(record['lens']!);
          for (final mask in record['protectedFaces']! as List) {
            expect(
              popup.overlaps(rect(mask).inflate(2.9)),
              isFalse,
              reason: '$name protects authored expressions',
            );
          }
        }
      }

      final glyphs = <String, List<int>>{};
      Future<void> glyph(String state) async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('comic_magnifier_icon_surface')),
        );
        glyphs[state] = (await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          try {
            final rgba = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '${review.output}/${stem}_glyph_$state.png',
            ).writeAsBytes(png!.buffer.asUint8List());
            return rgba!.buffer.asUint8List().toList();
          } finally {
            image.dispose();
          }
        }))!;
        expect(
          [
            for (var i = 3; i < glyphs[state]!.length; i += 4)
              if (glyphs[state]![i] > 100) i,
          ].length,
          greaterThan(50),
          reason: 'Actual icon glyph must paint at native scale',
        );
      }

      Future<void> tapControl() async {
        final tap = await tester.startGesture(tester.getCenter(handle));
        await tester.pump(const Duration(milliseconds: 60));
        await tap.up();
        await tester.pump();
      }

      await snap('idle', fixed: true);
      await glyph('idle');
      await tapControl();
      await snap('tap_enable', fixed: true);
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        await snap('zoom_icon_transition', fixed: true);
      }
      expect(viewer().scaleEnabled, isTrue);
      expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
      expect(tester.getRect(handle), initialDock);
      await snap('zoom_enabled', fixed: true);
      await glyph('zoom');

      final sourceBeforeZoom = tester.getRect(
        review.target(ComicTextKind.caption),
      );
      final center = viewport.center;
      final first = await tester.startGesture(
        center - const Offset(30, 0),
        pointer: 11,
      );
      final second = await tester.startGesture(
        center + const Offset(30, 0),
        pointer: 12,
      );
      for (var i = 1; i <= 8; i++) {
        final radius = 30 + 50 * i / 8;
        await first.moveTo(center - Offset(radius, 0));
        await second.moveTo(center + Offset(radius, 0));
        await tester.pump(const Duration(milliseconds: 30));
        await snap('pinch');
      }
      await first.up();
      await second.up();
      await review.settle(tester);
      expect(transform.value.getMaxScaleOnAxis(), inInclusiveRange(1.3, 4.001));
      await snap('pinched');
      final beforePan = transform.value.clone();
      final pan = await tester.startGesture(center);
      for (var i = 1; i <= 8; i++) {
        await pan.moveTo(center + Offset(-52 * i / 8, 28 * i / 8));
        await tester.pump(const Duration(milliseconds: 30));
        await snap('pan');
      }
      await pan.up();
      await review.settle(tester);
      expect(transform.value, isNot(beforePan));
      final origin = tester.getTopLeft(find.byType(InteractiveViewer));
      final expected = MatrixUtils.transformRect(
        transform.value,
        sourceBeforeZoom.shift(-origin),
      ).shift(origin);
      final transformed = tester.getRect(review.target(ComicTextKind.caption));
      expect((transformed.topLeft - expected.topLeft).distance, lessThan(.1));
      expect(
        (transformed.bottomRight - expected.bottomRight).distance,
        lessThan(.1),
      );
      expect(controller.currentPage.value, originalPage);
      expect(
        tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
        isFalse,
      );
      expect(find.byKey(regression.lens), findsNothing);
      expect(tester.getRect(handle), initialDock);
      await snap('panned');

      await tapControl();
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        await snap('reset', fixed: true);
      }
      expect(transform.value, Matrix4.identity());
      expect(viewer().scaleEnabled, isFalse);
      expect(
        tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
        isTrue,
      );
      await snap('reset_complete', fixed: true);

      final drag = await tester.startGesture(tester.getCenter(handle));
      final approachStart = tester.getCenter(handle);
      for (var i = 1; i <= 8; i++) {
        await drag.moveTo(
          Offset.lerp(approachStart, const Offset(75, 230), i / 8)!,
        );
        await tester.pump(const Duration(milliseconds: 16));
        await snap('drag', fixed: true);
      }
      await drag.moveTo(
        tester.getCenter(review.target(ComicTextKind.dialogue)),
      );
      await tester.pump();
      await snap('text_acquired', fixed: true);
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        await snap(
          i == 3
              ? 'recognition_peak'
              : i == 8
              ? 'text_icon'
              : 'recognition',
          fixed: true,
        );
        if (i == 8) await glyph('reading');
      }
      expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
      expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
      final popup = tester.getRect(find.byType(ComicLiquidLens));
      final source = tester.getRect(review.target(ComicTextKind.dialogue));
      expect(popup.bottom, lessThan(source.top));
      expect(source.top - popup.bottom, lessThanOrEqualTo(64));
      await snap('reading_held', fixed: true);

      await drag.moveTo(
        tester.getCenter(review.target(ComicTextKind.caption, 1)),
      );
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        await snap('caption_switch', fixed: true);
      }
      expect(
        tester
            .widget<ComicLiquidLens>(find.byType(ComicLiquidLens))
            .target
            .kind,
        ComicTextKind.caption,
      );
      final release = tester.getCenter(handle);
      await drag.up();
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        await snap('release_and_dock', fixed: true);
      }
      await review.settle(tester);
      expect(find.byKey(regression.lens), findsNothing);
      expect(viewer().scaleEnabled, isFalse);
      final docked = tester.getRect(handle);
      expect(docked.left, 374);
      expect(docked.center.dy, closeTo(release.dy, .01));
      expect(
        Get.find<SettingsService>().comicMagnifierDock.normalizedY,
        greaterThan(0),
      );
      expect(Get.find<ProgressService>().exportBackupData(), backup);
      await snap('docked', fixed: true);
      await tapControl();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
      expect(viewer().scaleEnabled, isTrue);
      expect(tester.getRect(handle), docked);
      await snap('next_tap_zoom', fixed: true);

      int alphaDifference(List<int> a, List<int> b) {
        final sideA = math.sqrt(a.length / 4).round();
        final sideB = math.sqrt(b.length / 4).round();
        expect(sideA * sideA * 4, a.length);
        expect(sideB * sideB * 4, b.length);
        // Border widths leave slightly different local glyph-layer sizes.
        // Center the raw pixels on a common 44 dp grid, with no rescaling.
        int alpha(List<int> bytes, int side, int x, int y) {
          final offset = ((44 - side) / 2).floor();
          x -= offset;
          y -= offset;
          return x < 0 || y < 0 || x >= side || y >= side
              ? 0
              : bytes[(y * side + x) * 4 + 3];
        }

        var count = 0;
        for (var y = 0; y < 44; y++) {
          for (var x = 0; x < 44; x++) {
            if ((alpha(a, sideA, x, y) - alpha(b, sideB, x, y)).abs() > 40) {
              count++;
            }
          }
        }
        return count;
      }

      final proof = {
        'idleVersusZoomChangedGlyphPixels': alphaDifference(
          glyphs['idle']!,
          glyphs['zoom']!,
        ),
        'idleVersusReadingChangedGlyphPixels': alphaDifference(
          glyphs['idle']!,
          glyphs['reading']!,
        ),
        'zoomVersusReadingChangedGlyphPixels': alphaDifference(
          glyphs['zoom']!,
          glyphs['reading']!,
        ),
      };
      for (final count in proof.values) {
        expect(count, greaterThan(50));
      }
      await tester.runAsync(
        () => File(
          '${review.output}/${stem}_icon_pixels.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(proof)),
      );
      expect(tester.takeException(), isNull);
    });
  }
  tearDownAll(() async {
    await File('${review.output}/geometry.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(review.evidence),
    );
  });
}
