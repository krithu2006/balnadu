// Opt-in production-reader evidence. Phase labels compiled code; it does not
// substitute a baseline implementation. Set COMIC_REVIEW_ROOT to
// .codex-review/comic_motion_polish and COMIC_REVIEW_PHASE to before/after.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as regression;
import 'comic_floating_review_test.dart' as review;

void main() {
  setUpAll(() async {
    await Directory(review.output).create(recursive: true);
  });
  // flutter/assets mock handlers are scoped to a test. Register each time,
  // including after the profiling case; do not reuse a pending image decode.
  setUp(review.loadFonts);
  tearDown(Get.reset);
  testWidgets('host pointer stream workload', (tester) async {
    await regression.mount(tester, width: 430, height: 900);
    await warmArtwork(tester);
    final gesture = await regression.dragTo(
      tester,
      regression.target(ComicTextKind.dialogue),
    );
    final center = tester.getCenter(regression.target(ComicTextKind.dialogue));
    final counts = <String, int>{};
    final samples = <int>[];
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final name = element.widget.runtimeType.toString();
      counts.update(name, (n) => n + 1, ifAbsent: () => 1);
    };
    try {
      for (var i = 0; i < 120; i++) {
        final watch = Stopwatch()..start();
        await gesture.moveTo(
          center + Offset((i % 5 - 2).toDouble(), (i % 3 - 1).toDouble()),
        );
        await tester.pump(const Duration(milliseconds: 16));
        samples.add(watch.elapsedMicroseconds);
        expect(
          tester.getCenter(find.byKey(regression.handle)),
          center + Offset((i % 5 - 2).toDouble(), (i % 3 - 1).toDouble()),
        );
      }
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    final sorted = [...samples]..sort();
    await tester.runAsync(
      () => File('${review.output}/host_workload.json').writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'method':
              'Host debug widget-test wall time for pointer dispatch + pump; not Android frame timing, GPU or a jank benchmark',
          'pointerFrames': samples.length,
          'medianMicroseconds': sorted[sorted.length ~/ 2],
          'p95Microseconds': sorted[(sorted.length * .95).floor()],
          'maxMicroseconds': sorted.last,
          'rebuilds': counts,
          'samplesMicroseconds': samples,
        }),
      ),
    );
    await gesture.up();
    await regression.settle(tester);
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    ('en', false),
    ('kn', false),
    ('hi', false),
    ('en', true),
  ]) {
    testWidgets('polish ${config.$1} dark=${config.$2}', (tester) async {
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
      final button = find.byKey(regression.handle);
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final original = tester.getRect(page);
      var frame = 0;
      Future<void> snap(String label) async {
        expect(tester.getRect(page), original);
        final name = '${stem}_${(frame++).toString().padLeft(3, '0')}_$label';
        await review.capture(tester, key, name);
        final record = review.evidence[name]! as Map<String, Object>;
        record['timestampMicros'] =
            tester.binding.currentSystemFrameTimeStamp.inMicroseconds;
        final lenses = find.byType(ComicLiquidLens);
        if (lenses.evaluate().isNotEmpty) {
          final liquid = tester.widget<ComicLiquidLens>(lenses);
          record['bodyFontSize'] = liquid.style.fontSize!;
          record['bodyLineHeight'] = liquid.metrics.lineHeight;
          record['textScale'] = liquid.scaler.scale(1);
        }
        final scale = find.byKey(
          const ValueKey('comic_magnifier_recognition_scale'),
        );
        if (scale.evaluate().isNotEmpty) {
          record['recognitionScale'] = tester
              .widget<Transform>(scale)
              .transform
              .getMaxScaleOnAxis();
          record['rippleOpacity'] = tester
              .widget<FadeTransition>(
                find.byKey(const ValueKey('comic_magnifier_ripple')),
              )
              .opacity
              .value;
        }
      }

      await snap('idle');
      final start = tester.getCenter(button);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(-44, 35));
      await tester.pump(const Duration(milliseconds: 16));
      await snap('drag');
      await gesture.moveTo(
        tester.getCenter(review.target(ComicTextKind.dialogue)),
      );
      await tester.pump();
      for (var i = 0; i < 11; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        await snap(i == 2 ? 'recognition_peak' : 'recognition');
      }
      await review.settle(tester);
      await snap('fully_readable_dialogue');
      if (config.$1 == 'en') {
        expect(
          tester.getRect(find.byType(ComicLiquidLens)).bottom,
          lessThan(tester.getRect(review.target(ComicTextKind.dialogue)).top),
          reason: 'Larger type must retain the real nearby artwork-safe gap',
        );
      }
      await gesture.moveTo(
        tester.getCenter(review.target(ComicTextKind.caption, 1)),
      );
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        await snap('caption_switch');
      }
      await review.settle(tester);
      await snap('fully_readable_caption');
      // A genuine move to the left at the same height, then release.
      final leftPoint = Offset(62, tester.getCenter(button).dy);
      await gesture.moveTo(leftPoint);
      await tester.pump(const Duration(milliseconds: 16));
      await snap('left_release_point');
      await gesture.up();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        await snap('dismiss_and_dock_left');
      }
      await review.settle(tester);
      await snap('docked_left');
      final left = tester.getCenter(button);
      final second = await tester.startGesture(left);
      final view = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final destination = Offset(view.right - 42, view.bottom - 65);
      for (var i = 1; i <= 10; i++) {
        await second.moveTo(Offset.lerp(left, destination, i / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
        await snap('drag_right');
      }
      await second.up();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        await snap('dock_right');
      }
      await review.settle(tester);
      await snap('docked_right');
      expect(tester.getCenter(button).dy, closeTo(destination.dy, .01));
      expect(tester.takeException(), isNull);
    });
  }
  tearDownAll(() async {
    await File('${review.output}/geometry.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(review.evidence),
    );
  });
}

Future<void> warmArtwork(WidgetTester tester) async {
  final path = tester
      .widget<ComicTextMagnifier>(find.byType(ComicTextMagnifier))
      .pageId;
  final artwork = find.byWidgetPredicate((widget) {
    if (widget is! Image) return false;
    ImageProvider provider = widget.image;
    while (provider is ResizeImage) {
      provider = provider.imageProvider;
    }
    return provider is AssetImage && provider.assetName == path;
  });
  bool decoded() => find
      .descendant(of: artwork, matching: find.byType(RawImage))
      .evaluate()
      .any((e) {
        final image = (e.widget as RawImage).image;
        return image != null && image.width > 100 && image.height > 100;
      });
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    if (decoded()) return;
  }
  expect(
    decoded(),
    isTrue,
    reason:
        'Visual evidence must contain the real decoded illustration, never a loading placeholder',
  );
}
