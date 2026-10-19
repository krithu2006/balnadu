// Actual production readers and pointer-driven frames. Host-rendered evidence;
// this does not establish Android/Impeller runtime acceptance.
// Run the before phase against the starting sources, then after the correction.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as magnifier;
import '../test/reader_page_wheel_readers_test.dart' show settleReader;
import '../test/reader_page_wheel_test.dart' show number;
import 'comic_floating_review_test.dart' show loadFonts;
import 'layered_manuscript_review_test.dart' show warm;

const phase = String.fromEnvironment(
  'READER_VISUAL_PHASE',
  defaultValue: 'after',
);
const output = '.codex-review/reader_visual_bugs';

List<double> coordinates(Rect rect) => [
  rect.left,
  rect.top,
  rect.width,
  rect.height,
];

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  Future<GlobalKey> mount(
    WidgetTester tester, {
    required bool comic,
    required bool dark,
    required ReaderStyle style,
    double width = 390,
  }) async {
    final theme = await initialize();
    Get.locale = const Locale('en');
    Get.find<LanguageService>().currentLocale.value = const Locale('en');
    Get.find<SettingsService>().setReaderStyle(style);
    theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition('bahubali', 3);
    progress.saveComicPosition('bahubali', 1);
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      GetMaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('en'),
        translations: AppTranslations(),
        theme: theme.themeData,
        home: RepaintBoundary(
          key: key,
          child: comic ? ComicReaderScreen() : StoryReaderScreen(),
        ),
      ),
    );
    await warm(tester);
    await settleReader(tester);
    return key;
  }

  Future<void> png(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final image =
          await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1.5);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    });
  }

  for (final comic in [false, true]) {
    for (final dark in [false, true]) {
      final stem =
          'motion_${comic ? 'comic' : 'story'}_${dark ? 'dark' : 'light'}';
      testWidgets('$phase $stem', (tester) async {
        debugDisableShadows = false;
        try {
          final key = await mount(
            tester,
            comic: comic,
            dark: dark,
            style: ReaderStyle.verticalFlow,
          );
          final flow = find.byType(VerticalFlowView);
          final viewport = tester.getRect(flow);
          final pages = tester
              .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
              .controller;
          final controller = tester.widget<VerticalFlowView>(flow).controller;
          final initial = comic ? 1 : 3;
          int current() => comic
              ? Get.find<ComicController>().currentPage.value
              : Get.find<ReaderController>().currentPage.value;
          final records = <Map<String, Object>>[];
          var frame = 0;
          Future<void> snap(String action, {bool keyframe = false}) async {
            final record = <String, Object>{
              'frame': frame,
              'action': action,
              'position': pages.page!,
              'committed': current(),
              'viewport': coordinates(viewport),
              'layered': tester
                  .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
                  .layered,
              'accentVisible': find
                  .byKey(const ValueKey('living_story_scroll_edge'))
                  .evaluate()
                  .isNotEmpty,
            };
            for (var i = initial - 1; i <= initial + 2; i++) {
              final scale = find.byKey(ValueKey('vertical_flow_scale_$i'));
              if (scale.evaluate().isEmpty) continue;
              final surface = find
                  .descendant(of: scale, matching: find.byType(RepaintBoundary))
                  .first;
              record['page_$i'] = {
                'paintBounds': coordinates(tester.getRect(surface)),
                'scale': tester.widget<Transform>(scale).transform.entry(0, 0),
              };
            }
            if (comic) {
              record['frameBounds'] = coordinates(
                tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
              );
            }
            records.add(record);
            final path =
                '$output/$phase/frames/$stem/${(frame++).toString().padLeft(4, '0')}.png';
            await png(tester, key, path);
            if (keyframe) {
              await tester.runAsync(
                () async =>
                    File(path).copy('$output/$phase/${stem}_$action.png'),
              );
            }
          }

          Future<void> frames(String action, [int count = 18]) async {
            for (var i = 0; i < count; i++) {
              await tester.pump(const Duration(milliseconds: 50));
              await snap(action);
            }
          }

          Future<void> fraction(TestGesture gesture, double target) async {
            for (var i = 0; i < 2; i++) {
              final delta = target - pages.page!;
              if (delta.abs() < .00001) break;
              await gesture.moveBy(Offset(0, -delta * viewport.height));
              await tester.pump(
                i == 0 ? const Duration(milliseconds: 50) : Duration.zero,
              );
            }
            expect(pages.page, closeTo(target, .0001));
          }

          void overlap(int outgoing, int incoming) {
            Rect painted(int i) => tester.getRect(
              find
                  .descendant(
                    of: find.byKey(ValueKey('vertical_flow_scale_$i')),
                    matching: find.byType(RepaintBoundary),
                  )
                  .first,
            );
            expect(
              painted(outgoing).intersect(painted(incoming)).height,
              greaterThan(0),
            );
            expect(
              find.byKey(const ValueKey('living_story_scroll_edge')),
              findsOneWidget,
            );
          }

          expect(current(), initial);
          await snap('forward_000', keyframe: true);
          final x = viewport.left + (comic ? viewport.width * .48 : 8);
          final drag = await tester.startGesture(
            Offset(x, viewport.top + viewport.height * .85),
          );
          await drag.moveBy(const Offset(0, -24));
          await tester.pump();
          for (var step = 1; step <= 15; step++) {
            await fraction(drag, initial + step * .05);
            overlap(initial, initial + 1);
            await snap(
              'forward_${(step * 5).toString().padLeft(3, '0')}',
              keyframe: step % 5 == 0,
            );
            expect(current(), initial);
          }
          // Reverse while the pointer is still held; no page is committed.
          await fraction(drag, initial + .5);
          await snap('forward_reversed_050', keyframe: true);
          expect(current(), initial);
          await fraction(drag, initial + .8);
          await snap('forward_resumed');
          await drag.up();
          await frames('forward_settling');
          expect(current(), initial + 1);
          await snap('forward_100', keyframe: true);

          final back = await tester.startGesture(
            Offset(x, viewport.top + viewport.height * .15),
          );
          await back.moveBy(const Offset(0, 24));
          await tester.pump();
          for (var step = 1; step <= 15; step++) {
            await fraction(back, initial + 1 - step * .05);
            overlap(initial + 1, initial);
            await snap(
              'backward_${(step * 5).toString().padLeft(3, '0')}',
              keyframe: step % 5 == 0,
            );
          }
          await back.up();
          await frames('backward_settling');
          expect(current(), initial);
          await snap('backward_100', keyframe: true);
          await tester.flingFrom(
            Offset(x, viewport.top + viewport.height * .85),
            Offset(0, -viewport.height * .7),
            4500,
          );
          await frames('fast_swipe');
          expect(current(), initial + 1);
          controller.next();
          await tester.pump();
          await frames('next');
          expect(current(), initial + 2);
          controller.previous();
          await tester.pump();
          await frames('previous');
          expect(current(), initial + 1);
          await snap('after_navigation', keyframe: true);
          if (comic) {
            final handle = find.byKey(magnifier.handle);
            await tester.tap(handle);
            await tester.pump();
            await magnifier.pinchArtwork(tester);
            await tester.tap(handle);
            await settleReader(tester);
            expect(
              magnifier.artworkViewer(tester).transformationController!.value,
              Matrix4.identity(),
            );
            await snap('after_zoom_reset', keyframe: true);
            await tester.tap(number(initial + 3));
            await settleReader(tester);
            await warm(tester);
            await snap('after_wheel', keyframe: true);
          }
          expect(
            tester
                .widget<Transform>(
                  find.byKey(ValueKey('vertical_flow_scale_${current()}')),
                )
                .transform,
            Matrix4.identity(),
          );
          expect(
            find.byKey(const ValueKey('living_story_scroll_edge')),
            findsNothing,
          );
          await tester.runAsync(
            () => File('$output/$phase/${stem}_trace.json').writeAsString(
              const JsonEncoder.withIndent('  ').convert(records),
            ),
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }

  for (final width in [320.0, 390.0, 430.0]) {
    for (final dark in [false, true]) {
      for (final style in ReaderStyle.values) {
        final stem =
            'frame_${style.name}_${dark ? 'dark' : 'light'}_${width.toInt()}';
        testWidgets('$phase $stem', (tester) async {
          debugDisableShadows = false;
          try {
            final key = await mount(
              tester,
              comic: true,
              dark: dark,
              style: style,
              width: width,
            );
            final frame = find.byKey(const ValueKey('comic_page_frame'));
            final bounds = tester.getRect(frame);
            await png(tester, key, '$output/$phase/$stem.png');
            await tester.runAsync(
              () => File('$output/$phase/$stem.json').writeAsString(
                jsonEncode({
                  'frame': coordinates(bounds),
                  'width': width,
                  'dark': dark,
                  'style': style.name,
                }),
              ),
            );
            if (phase == 'before') {
              // Diagnostic control: remove only the suspect decoration in the
              // render tree. The production before/after PNGs stay unretouched.
              final shadow = find.ancestor(
                of: frame,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is DecoratedBox &&
                      w.decoration is BoxDecoration &&
                      ((w.decoration as BoxDecoration).boxShadow?.isNotEmpty ??
                          false),
                ),
              );
              expect(shadow, findsOneWidget);
              final render = tester.renderObject<RenderDecoratedBox>(shadow);
              final old = render.decoration as BoxDecoration;
              render.decoration = BoxDecoration(borderRadius: old.borderRadius);
              await tester.pump();
              await png(
                tester,
                key,
                '$output/$phase/${stem}_shadow_control.png',
              );
              render.decoration = old;
              await tester.pump();
            }
            expect(tester.getRect(frame), bounds);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          } finally {
            debugDisableShadows = true;
          }
        });
      }
    }
  }
}
