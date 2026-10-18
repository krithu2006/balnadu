// Genuine matched production-reader manuscript transition evidence.
// Run before source edits with --dart-define=MANUSCRIPT_PHASE=before.
// Host software Flutter renderer; native phone viewport, actual pointers.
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
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as magnifier;
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment('MANUSCRIPT_PHASE', defaultValue: 'after');
const output = '.codex-review/layered_manuscript/$phase';
final evidence = <String, Object>{};

PageController pageController(WidgetTester tester, Finder flow) {
  final manuscript = find.descendant(
    of: flow,
    matching: find.byKey(const ValueKey('vertical_flow_viewport')),
  );
  // The production manuscript viewport exposes the same PageController as
  // the original PageView. No alternate controller or mocked page is used.
  final dynamic viewport = tester.widget(
    manuscript.evaluate().isNotEmpty
        ? manuscript
        : find.descendant(of: flow, matching: find.byType(PageView)),
  );
  return viewport.controller as PageController;
}

Future<void> warm(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    final images = tester.widgetList<RawImage>(find.byType(RawImage));
    if (images.any((image) => (image.image?.width ?? 0) > 100)) {
      // Also let the production neighbouring-page cache finish before dragging.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(seconds: 1));
      return;
    }
  }
  fail('Review requires the actual decoded artwork');
}

void main() {
  setUpAll(() async {
    await Directory(output).create(recursive: true);
    final prior = File('$output/geometry.json');
    if (prior.existsSync()) {
      evidence.addAll(
        Map<String, Object>.from(jsonDecode(await prior.readAsString()) as Map),
      );
    }
  });
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final comic in [false, true]) {
    for (final config in [
      ('en', false),
      ('kn', false),
      ('en', true),
      ('kn', true),
    ]) {
      testWidgets('${comic ? 'comic' : 'story'} ${config.$1} dark=${config.$2}', (
        tester,
      ) async {
        final theme = await initialize();
        final locale = Locale(config.$1);
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
        final progress = Get.find<ProgressService>();
        final initial = comic ? 1 : 13;
        if (comic) {
          progress.saveComicPosition('bahubali', initial);
        } else {
          progress.saveReaderPosition('bahubali', initial);
        }
        theme.setMode(config.$2 ? AppThemeMode.dark : AppThemeMode.light);
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          GetMaterialApp(
            debugShowCheckedModeBanner: false,
            translations: AppTranslations(),
            locale: locale,
            theme: theme.themeData,
            builder: (context, child) => RepaintBoundary(
              key: boundaryKey,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
                child: child!,
              ),
            ),
            home: comic
                ? ComicReaderScreen()
                : StoryReaderScreen(storyId: 'bahubali'),
          ),
        );
        await warm(tester);
        final flow = find.byType(VerticalFlowView);
        final viewport = tester.getRect(flow);
        int current() => comic
            ? Get.find<ComicController>().currentPage.value
            : Get.find<ReaderController>().currentPage.value;
        final controller = tester.widget<VerticalFlowView>(flow).controller;
        var stem =
            '${comic ? 'comic' : 'story'}_${config.$1}_${config.$2 ? 'dark' : 'light'}';
        var frame = 0;
        Future<void> snap(String label) async {
          final name = '${stem}_${(frame++).toString().padLeft(3, '0')}_$label';
          // InteractiveViewer legitimately transforms the whole flow while
          // artwork zoom is active; its unzoomed layout must remain fixed.
          final matrix = comic
              ? magnifier.artworkViewer(tester).transformationController!.value
              : null;
          if (matrix == null || matrix.getMaxScaleOnAxis() == 1) {
            expect(tester.getRect(flow), viewport);
          }
          final pages = pageController(tester, flow);
          final record = <String, Object>{
            'timestampMicros':
                tester.binding.currentSystemFrameTimeStamp.inMicroseconds,
            'committed': current(),
            'position': pages.page!,
            'fractionFromInitial': pages.page! - initial,
            if (matrix != null) 'artworkMatrix': matrix.storage.toList(),
            'viewport': [
              viewport.left,
              viewport.top,
              viewport.width,
              viewport.height,
            ],
          };
          for (final index in [
            initial - 1,
            initial,
            initial + 1,
            initial + 2,
          ]) {
            final surface = find.byKey(ValueKey('vertical_flow_scale_$index'));
            if (surface.evaluate().isEmpty) continue;
            final rect = tester.getRect(surface);
            final paint = find
                .descendant(of: surface, matching: find.byType(RepaintBoundary))
                .first;
            final reading = tester.getRect(paint);
            record['page_$index'] = <String, Object>{
              'scale': tester.widget<Transform>(surface).transform.entry(0, 0),
              'opacity':
                  find
                      .byKey(ValueKey('vertical_flow_opacity_$index'))
                      .evaluate()
                      .isNotEmpty
                  ? tester
                        .widget<Opacity>(
                          find.byKey(ValueKey('vertical_flow_opacity_$index')),
                        )
                        .opacity
                  : 1.0,
              'bounds': [rect.left, rect.top, rect.width, rect.height],
              'readingBounds': [
                reading.left,
                reading.top,
                reading.width,
                reading.height,
              ],
            };
          }
          final oldGold = find.byKey(
            const ValueKey('living_story_scroll_edge'),
          );
          final newGold = find.byWidgetPredicate(
            (widget) =>
                widget.key is ValueKey<String> &&
                (widget.key as ValueKey<String>).value.startsWith(
                  'manuscript_edge_',
                ),
          );
          record['goldVisible'] =
              oldGold.evaluate().isNotEmpty || newGold.evaluate().isNotEmpty;
          record['accentSurfaces'] = [
            for (final element in newGold.evaluate())
              {
                'key': element.widget.key.toString(),
                'bounds': () {
                  final bounds = tester.getRect(find.byWidget(element.widget));
                  return [bounds.left, bounds.top, bounds.width, bounds.height];
                }(),
              },
          ];
          final art = find.byType(ComicPageView);
          if (comic) {
            record['artPages'] = [
              for (final widget in tester.widgetList<ComicPageView>(art))
                widget.page.imagePath,
            ];
            record['zoomEnabled'] = tester
                .widget<ComicTextMagnifier>(find.byType(ComicTextMagnifier))
                .artworkZoomEnabled;
          }
          evidence[name] = record;
          await tester.runAsync(() async {
            final boundary =
                boundaryKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 1);
            try {
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                '$output/$name.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
            } finally {
              image.dispose();
            }
          });
        }

        Future<void> frames(String label, int count, [int ms = 30]) async {
          for (var i = 0; i < count; i++) {
            await tester.pump(Duration(milliseconds: ms));
            await snap(label);
          }
        }

        final start = Offset(
          viewport.left + (comic ? viewport.width * .48 : 8),
          viewport.top + viewport.height * .82,
        );
        await snap('initial_settled');
        final gesture = await tester.startGesture(start);
        await gesture.moveBy(const Offset(0, -24));
        await tester.pump();
        final pages = pageController(tester, flow);
        // The pointer, rather than jumpTo/animateTo, produces these exact
        // PageController fractions. Correct for consumed initial drag slop.
        for (var step = 1; step <= 16; step++) {
          final fraction = step * .05;
          final target = initial + fraction;
          for (var correction = 0; correction < 2; correction++) {
            final delta = target - pages.page!;
            if (delta.abs() < .00001) break;
            await gesture.moveBy(Offset(0, -delta * viewport.height));
            await tester.pump(
              correction == 0
                  ? const Duration(milliseconds: 30)
                  : Duration.zero,
            );
          }
          expect(pages.page!, closeTo(target, .0001));
          await snap(
            'slow_enter_p${(fraction * 100).round().toString().padLeft(3, '0')}',
          );
          expect(current(), initial);
        }
        await gesture.up();
        await frames('focus_and_gold', 22);
        expect(current(), initial + 1);
        await snap('slow_enter_p100_settled_reading');
        // The same genuine reverse and fast gestures in both compiled versions.
        final back = await tester.startGesture(
          Offset(start.dx, viewport.top + viewport.height * .15),
        );
        await back.moveBy(const Offset(0, 24));
        await tester.pump();
        for (var step = 1; step <= 10; step++) {
          await back.moveBy(Offset(0, viewport.height * .075));
          await frames('backward', 1);
        }
        await back.up();
        await frames('backward_settle', 22);
        expect(current(), initial);
        await tester.flingFrom(start, Offset(0, -viewport.height * .70), 4500);
        await frames('fast_fling', 22);
        expect(current(), initial + 1);
        // Exercise the actual visible Next control, including its hit target.
        await tester.tap(find.byIcon(Icons.chevron_right_rounded).last);
        await tester.pump();
        await frames('next_button', 26);
        expect(current(), initial + 2);
        await tester.tap(find.byIcon(Icons.chevron_left_rounded).last);
        await tester.pump();
        await frames('previous_button', 26);
        expect(current(), initial + 1);
        if (comic && config.$1 == 'en' && !config.$2) {
          final handle = find.byKey(magnifier.handle);
          await tester.tap(handle);
          await frames('zoom_enabled', 7);
          await magnifier.pinchArtwork(tester);
          await frames('pinched', 4);
          await tester.tap(handle);
          await frames('zoom_reset', 7);
          final source = magnifier.target(ComicTextKind.dialogue);
          final drag = await tester.startGesture(tester.getCenter(handle));
          await drag.moveTo(tester.getCenter(source));
          await frames('magnifier_compatible', 16);
          expect(find.byType(ComicLiquidLens), findsOneWidget);
          await drag.up();
          await frames('released_docked', 12);
          if (phase == 'after') {
            stem = 'comic_inflight_ownership';
            frame = 0;
            controller.next();
            await tester.pump();
            await frames('turn_approach', 6);
            final pages = pageController(tester, flow);
            final paused = pages.page;
            await snap('before_takeover');
            final owner = await tester.startGesture(tester.getCenter(handle));
            await owner.moveBy(const Offset(-32, 20));
            await tester.pump();
            await snap('owner_acquired');
            for (var i = 0; i < 12; i++) {
              await frames('held_frozen', 1);
              expect(pages.page, paused);
            }
            await owner.up();
            await tester.pump();
            await frames('resumed_settle', 24);
            expect(current(), initial + 1);
          }
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }

  for (final comic in [false, true]) {
    testWidgets('${comic ? 'comic' : 'story'} unchanged page curl', (
      tester,
    ) async {
      final theme = await initialize();
      Get.locale = const Locale('en');
      final progress = Get.find<ProgressService>();
      if (comic) {
        progress.saveComicPosition('bahubali', 1);
      } else {
        progress.saveReaderPosition('bahubali', 3);
      }
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: const Locale('en'),
          theme: theme.themeData,
          builder: (_, child) => RepaintBoundary(key: key, child: child),
          home: comic
              ? ComicReaderScreen()
              : StoryReaderScreen(storyId: 'bahubali'),
        ),
      );
      await warm(tester);
      expect(find.byType(VerticalFlowView), findsNothing);
      final curl = find.byType(PageFlipView);
      final bounds = tester.getRect(curl);
      Future<void> snap(String label) async {
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$output/${comic ? 'comic' : 'story'}_curl_$label.png',
          ).writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
      }

      await snap('settled');
      final finger = await tester.startGesture(
        Offset(bounds.right - 12, bounds.center.dy),
      );
      await finger.moveBy(const Offset(-24, 0));
      await tester.pump();
      await finger.moveBy(Offset(-bounds.width * .45, 0));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await snap('drag');
      await finger.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await snap('next');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  tearDownAll(
    () async => File(
      '$output/geometry.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(evidence)),
  );
}
