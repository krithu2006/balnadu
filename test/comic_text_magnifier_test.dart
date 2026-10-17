import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint, describeIdentity;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/comic_magnifier_artwork_zones.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import 'color_theme_test.dart' show initialize;

const handle = ValueKey('comic_magnifier_button');
const lens = ValueKey('comic_liquid_lens');
const lensText = ValueKey('comic_lens_text');
const recognitionScale = ValueKey('comic_magnifier_recognition_scale');
const ripple = ValueKey('comic_magnifier_ripple');

Future<void> mount(
  WidgetTester tester, {
  String code = 'en',
  bool dark = false,
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduced = false,
  ReaderStyle style = ReaderStyle.pageFlip,
  int page = 1,
}) async {
  final theme = await initialize();
  await Get.find<LanguageService>().init();
  final locale = Locale(code);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  Get.find<SettingsService>().setReaderStyle(style);
  Get.find<ProgressService>().saveComicPosition('bahubali', page);
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: theme.themeData,
      translations: AppTranslations(),
      locale: locale,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduced,
          padding: const EdgeInsets.only(top: 24, bottom: 16),
        ),
        child: child!,
      ),
      home: ComicReaderScreen(),
    ),
  );
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

Finder target(ComicTextKind kind, [int index = 0]) => find
    .byWidgetPredicate((w) => w is ComicMagnifierTarget && w.kind == kind)
    .at(index);

Future<TestGesture> dragTo(WidgetTester tester, Finder to) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byKey(handle)),
  );
  await tester.pump();
  await gesture.moveTo(tester.getCenter(to));
  await settle(tester);
  return gesture;
}

// Check the full animated paint envelope against independently transformed
// authored artwork masks, including the artwork viewport's zoom clipping.
void expectArtworkClear(WidgetTester tester) {
  final envelope = tester.getRect(find.byKey(lens));
  final liquid = tester.widget<ComicLiquidLens>(find.byKey(lens));
  final viewing = find.byType(ComicMagnifierViewingArea);
  final artClip = tester.getRect(
    find.descendant(of: viewing, matching: find.byType(ClipRect)).first,
  );
  final page = tester
      .widget<ComicTextMagnifier>(find.byType(ComicTextMagnifier))
      .pageId;
  final panels =
      find
          .byWidgetPredicate(
            (w) => w is ComicMagnifierPanel && w.pageId == page,
          )
          .evaluate()
          .toList()
        ..sort(
          (a, b) => (a.renderObject as RenderBox)
              .localToGlobal(Offset.zero)
              .dy
              .compareTo(
                (b.renderObject as RenderBox).localToGlobal(Offset.zero).dy,
              ),
        );
  for (var i = 0; i < panels.length; i++) {
    final panel = (panels[i].widget as ComicMagnifierPanel).panel;
    final box = panels[i].renderObject! as RenderBox;
    final zones = panel.magnifierAvoidZones.isNotEmpty
        ? panel.magnifierAvoidZones
        : liquid.artworkFallback
        ? comicMagnifierCriticalZones(page, i)
        : comicMagnifierArtworkZones(page, i);
    final local = [
      for (final z in zones)
        Rect.fromLTWH(
          z.left * box.size.width,
          z.top * box.size.height,
          z.width * box.size.width,
          z.height * box.size.height,
        ),
    ];
    for (final r in local) {
      final protected = MatrixUtils.transformRect(
        box.getTransformTo(null),
        r,
      ).intersect(artClip);
      if (!protected.isEmpty && !liquid.unavoidableArtworkOverlap) {
        expect(
          envelope.overlaps(protected.inflate(3)),
          isFalse,
          reason: 'Entire lens $envelope collides with panel $i: $protected',
        );
      }
    }
  }
}

InteractiveViewer artworkViewer(WidgetTester tester) =>
    tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));

Future<void> pinchArtwork(WidgetTester tester, {double distance = 110}) async {
  final center = tester.getCenter(find.byType(InteractiveViewer));
  final first = await tester.startGesture(
    center - const Offset(30, 0),
    pointer: 21,
  );
  final second = await tester.startGesture(
    center + const Offset(30, 0),
    pointer: 22,
  );
  for (var i = 1; i <= 8; i++) {
    final radius = 30 + (distance - 30) * i / 8;
    await first.moveTo(center - Offset(radius, 0));
    await second.moveTo(center + Offset(radius, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await first.up();
  await second.up();
  await settle(tester);
}

void main() {
  tearDown(Get.reset);

  testWidgets(
    'quick tap toggles the original artwork zoom without moving the dock or progress',
    (tester) async {
      await mount(tester, width: 430, height: 900);
      final button = find.byKey(handle);
      final dock = tester.getRect(button);
      final frame = tester.getRect(
        find.byKey(const ValueKey('comic_page_frame')),
      );
      final controller = artworkViewer(tester).transformationController;
      final progress = Get.find<ProgressService>();
      final backup = progress.exportBackupData();
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      await tester.tap(button);
      await tester.pump();
      expect(artworkViewer(tester).scaleEnabled, isTrue);
      expect(artworkViewer(tester).panEnabled, isTrue);
      await settle(tester);
      expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
      expect(tester.widget<Semantics>(button).properties.toggled, isTrue);
      expect(
        tester.widget<Semantics>(button).properties.label,
        contains('Tap to reset'),
      );
      expect(tester.getRect(button), dock);
      expect(
        tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
        frame,
      );
      expect(
        identical(artworkViewer(tester).transformationController, controller),
        isTrue,
      );
      expect(progress.exportBackupData(), backup);
      expect(find.byKey(lens), findsNothing);
      await tester.tap(button);
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      expect(
        artworkViewer(tester).transformationController!.value,
        Matrix4.identity(),
      );
      expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
      expect(progress.exportBackupData(), backup);
      expect(tester.getRect(button), dock);
    },
  );

  testWidgets('double tap toggles only once and a later single tap resets', (
    tester,
  ) async {
    await mount(tester);
    final button = find.byKey(handle);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 220));
    expect(artworkViewer(tester).scaleEnabled, isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(button);
    await settle(tester);
    expect(artworkViewer(tester).scaleEnabled, isFalse);
    expect(find.byKey(lens), findsNothing);
  });

  testWidgets(
    'tap slop keeps the handle stationary; long holds and cancelled taps do not zoom',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      final origin = tester.getCenter(button);
      var gesture = await tester.startGesture(origin);
      await gesture.moveBy(const Offset(-8, 4));
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.getCenter(button), origin);
      await gesture.up();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isTrue);
      await tester.tap(button);
      await settle(tester);
      gesture = await tester.startGesture(origin);
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      gesture = await tester.startGesture(origin);
      await gesture.cancel();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      expect(tester.getCenter(button), origin);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a second pointer during a handle press suppresses its pending tap',
    (tester) async {
      await mount(tester);
      final first = await tester.startGesture(
        tester.getCenter(find.byKey(handle)),
        pointer: 31,
      );
      await tester.pump();
      final second = await tester.startGesture(
        tester.getCenter(find.byType(InteractiveViewer)),
        pointer: 32,
      );
      await second.up();
      await first.up();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      expect(find.byKey(lens), findsNothing);
    },
  );

  for (final style in ReaderStyle.values) {
    testWidgets(
      '$style genuine pinch and pan work; turning resumes after button reset',
      (tester) async {
        await mount(tester, width: 430, height: 900, style: style);
        final button = find.byKey(handle);
        final dock = tester.getRect(button);
        final view = tester.getRect(find.byType(ComicMagnifierViewingArea));
        final fitted = tester.getRect(
          find.byKey(const ValueKey('comic_page_frame')),
        );
        final controller = Get.find<ComicController>();
        final page = controller.currentPage.value;
        await tester.tap(button);
        await settle(tester);
        await pinchArtwork(tester);
        final transform = artworkViewer(tester).transformationController!;
        expect(
          transform.value.getMaxScaleOnAxis(),
          inInclusiveRange(1.3, 4.001),
        );
        final beforePan = transform.value.clone();
        await tester.dragFrom(view.center, const Offset(-52, 28));
        await settle(tester);
        expect(transform.value, isNot(beforePan));
        expect(
          transform.value.getMaxScaleOnAxis(),
          closeTo(beforePan.getMaxScaleOnAxis(), .01),
        );
        expect(controller.currentPage.value, page);
        expect(find.byKey(lens), findsNothing);
        expect(tester.getRect(button), dock);
        expect(tester.getRect(find.byType(ComicMagnifierViewingArea)), view);
        await tester.tap(find.bySemanticsLabel('Next'), warnIfMissed: false);
        if (style == ReaderStyle.pageFlip) {
          controller.flipController.flipNext();
          expect(
            tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
            isFalse,
          );
        } else {
          controller.verticalController.next();
        }
        await settle(tester);
        expect(controller.currentPage.value, page);
        await tester.tap(button);
        await settle(tester);
        expect(transform.value, Matrix4.identity());
        expect(
          tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
          fitted,
        );
        await tester.dragFrom(
          view.center,
          style == ReaderStyle.pageFlip
              ? const Offset(-270, 0)
              : const Offset(0, -330),
        );
        await settle(tester);
        expect(controller.currentPage.value, page + 1);
        expect(Get.find<ProgressService>().comicPosition('bahubali'), page + 1);
        expect(tester.getRect(button), dock);
      },
    );
  }

  testWidgets(
    'text acquisition changes the real icon; loss and release restore idle without zooming',
    (tester) async {
      await mount(tester, width: 430, height: 900);
      final button = find.byKey(handle);
      final frame = tester.getRect(
        find.byKey(const ValueKey('comic_page_frame')),
      );
      final backup = Get.find<ProgressService>().exportBackupData();
      final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
      expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
      expect(
        tester.widget<Semantics>(button).properties.label,
        contains('Reading enlarged text'),
      );
      expect(tester.widget<Semantics>(button).properties.toggled, isFalse);
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.caption, 1)));
      await settle(tester);
      expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
      await gesture.moveTo(
        Offset(
          180,
          tester.getRect(find.byType(ComicMagnifierViewingArea)).top + 8,
        ),
      );
      await settle(tester);
      expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
      expect(find.byIcon(Icons.document_scanner_outlined), findsNothing);
      expect(find.byKey(lens), findsNothing);
      final release = tester.getCenter(button);
      await gesture.up();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      expect(tester.getCenter(button).dy, closeTo(release.dy, .01));
      expect(
        tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
        frame,
      );
      expect(Get.find<ProgressService>().exportBackupData(), backup);
      await tester.tap(button);
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isTrue);
    },
  );

  testWidgets(
    'dragging text while artwork is zoomed preserves its matrix and zoom mode',
    (tester) async {
      await mount(tester, width: 430, height: 900);
      final button = find.byKey(handle);
      await tester.tap(button);
      await settle(tester);
      await pinchArtwork(tester, distance: 70);
      final matrix = artworkViewer(
        tester,
      ).transformationController!.value.clone();
      final view = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final visible = find
          .byType(ComicMagnifierTarget)
          .evaluate()
          .map((e) => tester.getRect(find.byWidget(e.widget)))
          .where(
            (r) =>
                r.overlaps(view) &&
                r.intersect(view).width > 30 &&
                r.intersect(view).height > 15,
          )
          .first
          .intersect(view);
      final gesture = await tester.startGesture(tester.getCenter(button));
      await gesture.moveTo(visible.center);
      await settle(tester);
      expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
      expect(find.byKey(lens), findsOneWidget);
      expect(artworkViewer(tester).transformationController!.value, matrix);
      await gesture.up();
      await settle(tester);
      expect(artworkViewer(tester).transformationController!.value, matrix);
      expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
      expect(find.byKey(lens), findsNothing);
      final dock = tester.getRect(button);
      await tester.tap(button);
      await settle(tester);
      expect(
        artworkViewer(tester).transformationController!.value,
        Matrix4.identity(),
      );
      expect(tester.getRect(button), dock);
    },
  );

  testWidgets(
    'page and lifecycle changes reset both modes without moving the saved dock',
    (tester) async {
      await mount(tester, width: 430, height: 900);
      final button = find.byKey(handle);
      final drag = await tester.startGesture(tester.getCenter(button));
      await drag.moveTo(const Offset(65, 370));
      await drag.up();
      await settle(tester);
      final dock = tester.getRect(button);
      await tester.tap(button);
      await settle(tester);
      await pinchArtwork(tester);
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.inactive,
      );
      await settle(tester);
      expect(
        artworkViewer(tester).transformationController!.value,
        Matrix4.identity(),
      );
      expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
      expect(tester.getRect(button), dock);
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.resumed,
      );
      await tester.tap(button);
      await settle(tester);
      final pending = await tester.startGesture(tester.getCenter(button));
      await tester.pump();
      Get.find<ComicController>().jumpToPage(2);
      await settle(tester);
      await pending.up();
      await settle(tester);
      expect(artworkViewer(tester).scaleEnabled, isFalse);
      expect(find.byKey(lens), findsNothing);
      expect(tester.getRect(button), dock);
      expect(Get.find<ProgressService>().comicPosition('bahubali'), 2);
    },
  );

  for (final config in [
    ('en', false),
    ('kn', false),
    ('hi', false),
    ('en', true),
  ]) {
    testWidgets(
      '${config.$1} dark=${config.$2} reduced motion keeps all three icon states',
      (tester) async {
        await mount(tester, code: config.$1, dark: config.$2, reduced: true);
        final button = find.byKey(handle);
        await tester.tap(button);
        await settle(tester);
        expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
        final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
        expect(find.byIcon(Icons.document_scanner_outlined), findsOneWidget);
        expect(
          tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
          0,
        );
        expect(
          tester
              .widget<Transform>(find.byKey(recognitionScale))
              .transform
              .getMaxScaleOnAxis(),
          1,
        );
        await gesture.up();
        await settle(tester);
        expect(find.byIcon(Icons.zoom_out_map_rounded), findsOneWidget);
        await tester.tap(button);
        await settle(tester);
        expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'latest pointer tracks directly through target switches without teleporting',
    (tester) async {
      await mount(tester, width: 430, height: 900);
      final button = find.byKey(handle);
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final original = tester.getRect(page);
      final gesture = await tester.startGesture(tester.getCenter(button));
      final points = [
        tester.getCenter(target(ComicTextKind.dialogue)),
        tester.getCenter(target(ComicTextKind.caption)),
        tester.getCenter(target(ComicTextKind.dialogue, 1)),
      ];
      for (final point in points) {
        // Coalesced Android-style samples: the visible frame must use the last
        // sample directly, with no spring, easing or target-driven offset.
        for (var frame = 0; frame < 12; frame++) {
          for (var sample = 0; sample < 4; sample++) {
            await gesture.moveTo(
              point +
                  Offset((frame % 3 + sample).toDouble(), sample.toDouble()),
            );
          }
          await tester.pump(const Duration(milliseconds: 16));
          expect(
            tester.getCenter(button),
            point + Offset((frame % 3 + 3).toDouble(), 3),
          );
          expect(tester.getRect(page), original);
        }
      }
      await gesture.up();
      await settle(tester);
      expect(tester.getRect(page), original);
    },
  );

  testWidgets(
    'recognition fires once per genuine target with one calm gold ripple',
    (tester) async {
      await mount(tester);
      final animation = tester
          .widget<FadeTransition>(find.byKey(ripple))
          .opacity;
      var acquisitions = 0;
      animation.addStatusListener((status) {
        if (status == AnimationStatus.forward) acquisitions++;
      });
      final button = find.byKey(handle);
      final gesture = await tester.startGesture(tester.getCenter(button));
      final point = tester.getCenter(target(ComicTextKind.dialogue));
      await gesture.moveTo(point);
      await tester.pump();
      expect(acquisitions, 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester
            .widget<Transform>(find.byKey(recognitionScale))
            .transform
            .getMaxScaleOnAxis(),
        closeTo(1.12, .001),
      );
      expect(tester.getCenter(button), point);
      expect(animation.value, closeTo(.78 * (1 - 100 / 450), .01));
      await tester.pump(const Duration(milliseconds: 180));
      expect(
        tester
            .widget<Transform>(find.byKey(recognitionScale))
            .transform
            .getMaxScaleOnAxis(),
        1,
      );
      await tester.pump(const Duration(milliseconds: 170));
      expect(animation.value, 0);
      final popup = tester.getRect(find.byKey(lens));
      for (var i = 0; i < 20; i++) {
        await gesture.moveTo(point + Offset(i.isEven ? 1 : -1, 1));
        await tester.pump(const Duration(milliseconds: 16));
        expect(animation.value, 0);
        expect(tester.getRect(find.byKey(lens)), popup);
      }
      expect(acquisitions, 1);
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.caption, 1)));
      await tester.pump();
      expect(acquisitions, 2);
      await settle(tester);
      expect(animation.value, 0);
      await gesture.moveTo(point);
      await tester.pump();
      expect(acquisitions, 3);
      await gesture.up();
      await settle(tester);
      expect(animation.value, 0);
    },
  );

  testWidgets(
    'recognition paints an unclipped ring outside the stable hitbox at 1x',
    (tester) async {
      final theme = await initialize();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme.themeData,
          home: RepaintBoundary(
            key: key,
            child: ComicTextMagnifier(
              pageId: 'recognition-pixels',
              onActiveChanged: (_) {},
              child: const ComicMagnifierViewingArea(
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 100,
                        top: 380,
                        width: 180,
                        height: 40,
                        child: ComicMagnifierTarget(
                          pageId: 'recognition-pixels',
                          id: 'pixels',
                          text: 'Readable',
                          kind: ComicTextKind.dialogue,
                          child: SizedBox.expand(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(handle)),
      );
      final point = tester.getCenter(target(ComicTextKind.dialogue));
      await gesture.moveTo(point);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final touch = tester.getRect(find.byKey(handle));
      final visual = tester.getRect(
        find.byKey(const ValueKey('comic_magnifier_visible_handle')),
      );
      expect(touch.size, const Size.square(48));
      expect(visual.width, closeTo(49.28, .01));
      expect(visual.center, touch.center);
      Future<List<int>> pixels() async => (await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          return (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!.buffer.asUint8List().toList();
        } finally {
          image.dispose();
        }
      }))!;
      final peak = await pixels();
      final quadrants = List.filled(4, 0);
      for (var y = point.dy.floor() - 34; y <= point.dy.ceil() + 34; y++) {
        for (var x = point.dx.floor() - 34; x <= point.dx.ceil() + 34; x++) {
          final delta = Offset(x + .5, y + .5) - point;
          if (delta.distance < 25 || delta.distance > 32) continue;
          final i = (y * 390 + x) * 4;
          if (peak[i] > 70 && peak[i + 1] > 35 && peak[i] > peak[i + 2] + 35) {
            quadrants[(delta.dx >= 0 ? 1 : 0) + (delta.dy >= 0 ? 2 : 0)]++;
          }
        }
      }
      for (final count in quadrants) {
        expect(
          count,
          greaterThan(15),
          reason:
              'All four arcs must paint beyond the 48 dp hitbox at native scale',
        );
      }
      await tester.pump(const Duration(milliseconds: 350));
      final calm = await pixels();
      expect(tester.getRect(find.byKey(handle)), touch);
      expect(
        tester
            .getRect(
              find.byKey(const ValueKey('comic_magnifier_visible_handle')),
            )
            .width,
        44,
      );
      // A real filled handle pixel at radius 23 grows beyond its idle radius 22;
      // the ring is farther out, so this is independent evidence of enlargement.
      final sample = (point.dy.floor() * 390 + (point.dx + 23).floor()) * 4;
      expect(peak[sample] - calm[sample], greaterThan(20));
      await gesture.up();
      await settle(tester);
    },
  );

  test(
    'nearby source placement uses above then below instead of a distant pocket',
    () {
      const viewport = Rect.fromLTWH(0, 0, 400, 650);
      for (final source in [
        const Rect.fromLTWH(150, 300, 100, 40),
        const Rect.fromLTWH(150, 25, 100, 40),
      ]) {
        final rect = placeComicLens(
          viewport: viewport,
          size: const Size(240, 100),
          finger: source.center,
          target: source,
          safePockets: const [Rect.fromLTWH(0, 450, 400, 200)],
        )!;
        if (source.top == 300) {
          expect(rect.bottom, source.top - 12);
        } else {
          expect(rect.top, source.bottom + 12);
        }
      }
    },
  );

  test(
    'compact reading window retains large Unicode passages and bounds a long speaker',
    () {
      final metrics = ComicLensMetrics.measure(
        text: List.filled(12, 'ಕನ್ನಡ ಸಂಯುಕ್ತಾಕ್ಷರಗಳು हिन्दी पाठ').join(' '),
        speaker: List.filled(8, 'ವಕ್ತಾರ').join(' '),
        style: const TextStyle(fontSize: 20, height: 1.36),
        scaler: const TextScaler.linear(2.3),
        viewport: const Size(220, 150),
        direction: TextDirection.ltr,
        compact: true,
      );
      expect(metrics.size.width, lessThanOrEqualTo(204));
      expect(metrics.size.height, lessThanOrEqualTo(134));
      expect(metrics.speakerWidth, lessThanOrEqualTo(68));
      expect(metrics.overflow, greaterThan(0));
      expect(
        metrics.size.width -
            metrics.padding.horizontal -
            metrics.speakerWidth -
            8,
        greaterThan(0),
      );
    },
  );

  testWidgets(
    'release and lifecycle cancel recognition and pending target updates',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      var gesture = await tester.startGesture(tester.getCenter(button));
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.dialogue)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(
        tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
        greaterThan(0),
      );
      await gesture.up();
      await tester.pump();
      expect(
        tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
        0,
      );
      expect(
        tester
            .widget<Transform>(find.byKey(recognitionScale))
            .transform
            .getMaxScaleOnAxis(),
        1,
      );
      await settle(tester);
      final dock = tester.getCenter(button);
      gesture = await tester.startGesture(dock);
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.caption)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.inactive,
      );
      await settle(tester);
      expect(
        tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
        0,
      );
      expect(find.byKey(lens), findsNothing);
      expect(tester.getCenter(button), dock);
      await gesture.cancel();
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.resumed,
      );
      gesture = await tester.startGesture(dock);
      // Release before the scheduled selection callback: no orphan popup/ripple.
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.dialogue)));
      await gesture.up();
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      expect(
        tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
        0,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reduced motion disables recognition while preserving selection and docking',
    (tester) async {
      await mount(tester, reduced: true);
      final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      expect(find.byKey(lens), findsOneWidget);
      expect(
        tester.widget<FadeTransition>(find.byKey(ripple)).opacity.value,
        0,
      );
      expect(
        tester
            .widget<Transform>(find.byKey(recognitionScale))
            .transform
            .getMaxScaleOnAxis(),
        1,
      );
      final released = tester.getCenter(find.byKey(handle));
      await gesture.up();
      await tester.pump();
      expect(tester.getCenter(find.byKey(handle)).dy, released.dy);
      expect(tester.getCenter(find.byKey(handle)).dx, 32);
      expect(find.byKey(lens), findsNothing);
    },
  );

  testWidgets(
    'handle movement does not rebuild or lay out the page and calm popup',
    (tester) async {
      await mount(tester);
      final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      final point = tester.getCenter(target(ComicTextKind.dialogue));
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final pageBox = tester.renderObject<RenderBox>(page);
      var overlayBuilds = 0, popupBuilds = 0, pageBuilds = 0;
      var pageLayouts = 0;
      final pageIdentity = describeIdentity(pageBox);
      final oldPrint = debugPrint;
      final oldLayoutLogging = debugPrintLayouts;
      debugPrintLayouts = true;
      debugPrint = (message, {wrapWidth}) {
        if (message?.startsWith('Laying out ') ?? false) {
          if (message!.contains(pageIdentity)) pageLayouts++;
        } else {
          oldPrint(message, wrapWidth: wrapWidth);
        }
      };
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (element.widget is ComicTextMagnifier) overlayBuilds++;
        if (element.widget is ComicLiquidLens) popupBuilds++;
        if (element.widget is PageFlipView) pageBuilds++;
      };
      try {
        for (var i = 0; i < 30; i++) {
          await gesture.moveTo(point + Offset((i % 3 - 1).toDouble(), 1));
          await tester.pump(const Duration(milliseconds: 16));
          expect(pageBox.debugNeedsLayout, isFalse);
        }
      } finally {
        debugOnRebuildDirtyWidget = null;
        debugPrintLayouts = oldLayoutLogging;
        debugPrint = oldPrint;
      }
      expect(overlayBuilds, 0);
      expect(popupBuilds, 0);
      expect(pageBuilds, 0);
      expect(pageLayouts, 0);
      await gesture.up();
      await settle(tester);
    },
  );

  testWidgets(
    'continuous edge docking in both directions starts each drag at its last dock',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final originalPage = tester.getRect(page);
      final viewing = tester.getRect(find.byType(ComicMagnifierViewingArea));
      expect(tester.getSize(button), const Size(48, 48));
      for (final point in [
        Offset(80, viewing.top + 107.3),
        Offset(305, viewing.top + 281.7),
        Offset(105, viewing.bottom - 61.2),
        Offset(290, viewing.top + 153.6),
      ]) {
        final start = tester.getCenter(button);
        final gesture = await tester.startGesture(start);
        await tester.pump();
        expect(tester.getCenter(button), start);
        final nudge = Offset(start.dx < viewing.center.dx ? 7 : -7, 4);
        await gesture.moveBy(nudge);
        await tester.pump();
        expect(tester.getCenter(button), start);
        await gesture.moveTo(point);
        await settle(tester);
        expect(tester.getCenter(button), point);
        await gesture.up();
        await settle(tester);
        final docked = tester.getCenter(button);
        expect(docked.dx, point.dx < viewing.center.dx ? 32 : 358);
        expect(docked.dy, closeTo(point.dy, .01));
        expect(tester.getRect(page), originalPage);
        expect(find.byKey(lens), findsNothing);
        final settings = Get.find<SettingsService>().comicMagnifierDock;
        expect(settings.right, docked.dx > viewing.center.dx);
        expect(settings.normalizedY, inInclusiveRange(0.0, 1.0));
      }
    },
  );

  testWidgets(
    'no-target release docks and quick taps preserve the saved position',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      // The margin above the artwork contains no dialogue/caption target.
      final viewing = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final gesture = await tester.startGesture(tester.getCenter(button));
      await gesture.moveTo(Offset(70, viewing.top + 25));
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await gesture.up();
      await settle(tester);
      final saved = tester.getCenter(button);
      expect(saved.dx, 32);
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('device_comic_magnifier_dock_v1');
      await tester.tap(button);
      await settle(tester);
      expect(tester.getCenter(button), saved);
      expect(find.byKey(lens), findsNothing);
      expect(prefs.getStringList('device_comic_magnifier_dock_v1'), stored);
    },
  );

  testWidgets(
    'selected release docks while cancellation and interruption retain that dock',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      var gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      final release = tester.getCenter(button);
      expect(find.byKey(lens), findsOneWidget);
      await gesture.up();
      await settle(tester);
      final saved = tester.getCenter(button);
      expect(saved.dy, release.dy);
      expect(saved.dx, 32);
      expect(find.byKey(lens), findsNothing);
      gesture = await dragTo(tester, target(ComicTextKind.caption));
      await gesture.cancel();
      await settle(tester);
      expect(tester.getCenter(button), saved);
      gesture = await dragTo(tester, target(ComicTextKind.caption));
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.inactive,
      );
      await settle(tester);
      expect(tester.getCenter(button), saved);
      expect(find.byKey(lens), findsNothing);
      await gesture.cancel();
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.resumed,
      );
    },
  );

  testWidgets(
    'saved dock survives pages, locale and theme changes, and reader/service recreation',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      final gesture = await tester.startGesture(tester.getCenter(button));
      await gesture.moveTo(const Offset(70, 380.25));
      await gesture.up();
      await settle(tester);
      final saved = tester.getCenter(button);
      Get.find<ComicController>().jumpToPage(2);
      await settle(tester);
      expect(tester.getCenter(button), saved);
      Get.find<LanguageService>().currentLocale.value = const Locale('hi');
      final localeDock = Get.find<SettingsService>().comicMagnifierDock;
      final localeUpdate = Get.updateLocale(const Locale('hi'));
      await settle(tester);
      await localeUpdate;
      expect(tester.getCenter(button).dx, saved.dx);
      expect(
        Get.find<SettingsService>().comicMagnifierDock.normalizedY,
        localeDock.normalizedY,
      );
      final localizedViewing = tester.getRect(
        find.byType(ComicMagnifierViewingArea),
      );
      expect(
        tester.getCenter(button).dy,
        closeTo(
          localizedViewing.top +
              2 +
              24 +
              (localizedViewing.height - 6 - 48) * localeDock.normalizedY,
          .01,
        ),
      );
      Get.find<AppThemeService>().setMode(AppThemeMode.dark);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: Get.find<AppThemeService>().themeData,
          locale: const Locale('hi'),
          translations: AppTranslations(),
          home: ComicReaderScreen(),
        ),
      );
      await settle(tester);
      // Padding changed, so compare the persisted normalized position below.
      final stored = Get.find<SettingsService>().comicMagnifierDock;
      final prior = tester.getCenter(button);
      await tester.pumpWidget(const SizedBox());
      await Get.delete<SettingsService>(force: true);
      await Get.putAsync(() => SettingsService().init());
      expect(
        Get.find<SettingsService>().comicMagnifierDock.right,
        stored.right,
      );
      expect(
        Get.find<SettingsService>().comicMagnifierDock.normalizedY,
        stored.normalizedY,
      );
      await tester.pumpWidget(
        GetMaterialApp(
          theme: Get.find<AppThemeService>().themeData,
          locale: const Locale('hi'),
          translations: AppTranslations(),
          home: ComicReaderScreen(),
        ),
      );
      await settle(tester);
      expect(tester.getCenter(button), prior);
    },
  );

  testWidgets(
    'normalized dock remains visible and clear of controls after rotation and extreme drags',
    (tester) async {
      await mount(tester);
      final button = find.byKey(handle);
      for (final point in [
        const Offset(-100, 2000),
        const Offset(1200, -100),
      ]) {
        final gesture = await tester.startGesture(tester.getCenter(button));
        await gesture.moveTo(point);
        await gesture.up();
        await settle(tester);
        final bounds = tester.getRect(button);
        final viewing = tester.getRect(find.byType(ComicMagnifierViewingArea));
        expect(bounds.top, greaterThanOrEqualTo(viewing.top));
        expect(bounds.bottom, lessThanOrEqualTo(viewing.bottom));
        for (final key in [
          'comic_header_back',
          'comic_header_more',
          'comic_page_number_pill',
        ]) {
          expect(
            bounds.overlaps(tester.getRect(find.byKey(ValueKey(key)))),
            isFalse,
          );
        }
      }
      final stored = Get.find<SettingsService>().comicMagnifierDock;
      for (final size in [
        const Size(844, 390),
        const Size(320, 640),
        const Size(390, 844),
      ]) {
        tester.view.physicalSize = size;
        await settle(tester);
        final bounds = tester.getRect(button);
        final viewing = tester.getRect(find.byType(ComicMagnifierViewingArea));
        expect(bounds.top, greaterThanOrEqualTo(viewing.top));
        expect(bounds.bottom, lessThanOrEqualTo(viewing.bottom));
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(size.width));
        expect(
          Get.find<SettingsService>().comicMagnifierDock.normalizedY,
          stored.normalizedY,
        );
      }
    },
  );

  test(
    'malformed device dock preference falls back without changing profile data',
    () async {
      for (final value in [
        <String>[],
        ['up', '.2'],
        ['left', 'NaN'],
        ['right', 'Infinity'],
      ]) {
        await initialize({'device_comic_magnifier_dock_v1': value});
        final dock = Get.find<SettingsService>().comicMagnifierDock;
        expect(dock.right, isTrue);
        expect(dock.normalizedY, 0);
      }
    },
  );
  const a = ComicTextTarget(
    id: 'a',
    text: 'Caption',
    bounds: Rect.fromLTWH(20, 100, 100, 30),
    kind: ComicTextKind.caption,
  );
  const b = ComicTextTarget(
    id: 'b',
    text: 'Dialogue',
    speaker: 'Speaker',
    bounds: Rect.fromLTWH(150, 100, 100, 30),
    kind: ComicTextKind.dialogue,
  );

  test('narrow artwork gap keeps Page 2 dialogue near its source', () {
    const source = Rect.fromLTWH(25, 294, 105, 30);
    const masks = [
      Rect.fromLTWH(148, 188.5, 264, 39.7),
      Rect.fromLTWH(18, 248, 39.4, 49.6),
      Rect.fromLTWH(384.4, 257.9, 27.6, 53.6),
      Rect.fromLTWH(250.5, 281.7, 23.6, 15.9),
      Rect.fromLTWH(195.3, 309.5, 31.5, 14.9),
    ];
    final placed = placeComicLens(
      viewport: const Rect.fromLTWH(14, 90, 402, 650),
      size: const Size(300, 46),
      target: source,
      finger: source.center,
      protected: masks,
      excluded: [Rect.fromCenter(center: source.center, width: 50, height: 50)],
    )!;
    expect(placed.bottom, lessThan(source.top));
    expect((placed.center - source.center).distance, lessThan(160));
    for (final mask in masks) {
      expect(placed.overlaps(mask.inflate(3)), isFalse);
    }
  });
  test('nearest target, proximity tolerance and empty space', () {
    expect(selectComicText(const Offset(10, 100), [a, b])?.id, 'a');
    expect(selectComicText(const Offset(180, 115), [a, b])?.id, 'b');
    expect(selectComicText(const Offset(130, 115), [a, b])?.id, 'a');
    expect(selectComicText(const Offset(300, 300), [a, b]), isNull);
    expect(selectComicText(Offset.zero, []), isNull);
  });
  test('hysteresis prevents jitter and switches when meaningfully closer', () {
    expect(
      selectComicText(const Offset(139, 115), [a, b], previousId: 'a')?.id,
      'a',
    );
    expect(
      selectComicText(const Offset(148, 115), [a, b], previousId: 'a')?.id,
      'b',
    );
    expect(
      selectComicText(const Offset(10, 300), [a, b], previousId: 'a'),
      isNull,
    );
  });
  test(
    'a clear position above the source wins over side and lower positions',
    () {
      const source = Rect.fromLTWH(150, 300, 100, 35);
      final placed = placeComicLens(
        viewport: const Rect.fromLTWH(0, 0, 400, 650),
        size: const Size(240, 100),
        finger: source.center,
        target: source,
      )!;
      expect(placed.bottom, lessThan(source.top));
      expect((placed.center.dx - source.center.dx).abs(), lessThan(1));
    },
  );
  test(
    'limited artwork space still keeps the whole popup clear of controls',
    () {
      const viewport = Rect.fromLTWH(0, 0, 400, 600);
      const controls = Rect.fromLTWH(0, 500, 400, 100);
      final placed = placeComicLens(
        viewport: viewport,
        size: const Size(280, 160),
        finger: a.bounds.center,
        target: a.bounds,
        protected: [viewport],
        excluded: [controls],
        allowArtworkOverlap: true,
      )!;
      expect(placed.overlaps(controls), isFalse);
      expect(viewport.deflate(8).contains(placed.topLeft), isTrue);
      expect(viewport.deflate(8).contains(placed.bottomRight), isTrue);
    },
  );
  test(
    'lens adapts to full passages and only viewport-sized overflow scrolls',
    () {
      ComicLensMetrics metrics(String text, double scale) =>
          ComicLensMetrics.measure(
            text: text,
            speaker: 'Speaker',
            style: const TextStyle(fontSize: 19, height: 1.42),
            scaler: TextScaler.linear(scale),
            viewport: const Size(320, 740),
            direction: TextDirection.ltr,
          );
      expect(
        metrics('Hello!', 1).size.width,
        lessThan(
          metrics(
            'A much longer sentence that must wrap naturally.',
            1,
          ).size.width,
        ),
      );
      final long = metrics(
        List.filled(30, 'ಕನ್ನಡ ಸಂಯುಕ್ತಾಕ್ಷರಗಳು').join(' '),
        2,
      );
      expect(long.size.width, lessThanOrEqualTo(304));
      expect(long.size.height, lessThanOrEqualTo(724));
      expect(long.textHeight, greaterThan(long.size.height));
      final caption = metrics(
        'A longer caption with several naturally wrapped lines of readable text.',
        1,
      );
      expect(caption.overflow, 0);
      expect(
        caption.size.height,
        closeTo(
          caption.textHeight + caption.speakerHeight + caption.padding.vertical,
          .1,
        ),
      );
    },
  );
  test(
    'even a rim-only artwork collision is rejected; compact space remains usable',
    () {
      const viewport = Rect.fromLTWH(0, 0, 400, 400);
      const artwork = Rect.fromLTWH(0, 80, 400, 320);
      Rect? locate(Size size) => placeComicLens(
        viewport: viewport,
        size: size,
        finger: const Offset(200, 200),
        target: a.bounds,
        protected: [artwork],
      );
      expect(locate(const Size(260, 80)), isNull);
      final compact = locate(const Size(260, 47));
      expect(compact, isNotNull);
      expect(compact!.overlaps(artwork.inflate(3)), isFalse);
    },
  );
  testWidgets(
    'unreviewed artwork and every source box stay fixed throughout magnification',
    (tester) async {
      await mount(tester, page: 0);
      final viewing = find.byType(ComicMagnifierViewingArea);
      final clipping = find
          .descendant(of: viewing, matching: find.byType(ClipRect))
          .first;
      final original = tester.getRect(clipping);
      final page = tester.getRect(
        find.byKey(const ValueKey('comic_page_frame')),
      );
      final source = tester.getRect(target(ComicTextKind.caption));
      final gesture = await dragTo(tester, target(ComicTextKind.caption));
      expect(find.byKey(lens), findsOneWidget);
      expectArtworkClear(tester);
      expect(tester.widget<Text>(find.byKey(lensText)).style!.fontSize, 20);
      expect(tester.getRect(clipping), original);
      expect(
        tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
        page,
      );
      expect(tester.getRect(target(ComicTextKind.caption)), source);
      await gesture.up();
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      expect(tester.getRect(clipping), original);
    },
  );
  testWidgets(
    'directional tip and readable interior stay inside the compact lens',
    (tester) async {
      const size = Size(286, 82);
      for (final direction in [
        const Offset(1, 0),
        const Offset(-1, 0),
        const Offset(0, 1),
        const Offset(0, -1),
        const Offset(1, 1),
        const Offset(-1, -1),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox.fromSize(
                size: size,
                child: ComicLiquidLens(
                  target: a,
                  metrics: const ComicLensMetrics(size, 23, 0, 23),
                  style: const TextStyle(fontSize: 19),
                  scaler: TextScaler.noScaling,
                  dark: false,
                  direction: direction,
                  reducedMotion: true,
                ),
              ),
            ),
          ),
        );
        final clip = tester
            .widget<ClipPath>(find.byType(ClipPath))
            .clipper!
            .getClip(size);
        expect(clip.getBounds().left, greaterThanOrEqualTo(0));
        expect(clip.getBounds().top, greaterThanOrEqualTo(0));
        expect(clip.getBounds().right, lessThanOrEqualTo(size.width));
        expect(clip.getBounds().bottom, lessThanOrEqualTo(size.height));
        for (final point in [
          const Offset(30, 18),
          const Offset(256, 18),
          const Offset(30, 64),
          const Offset(256, 64),
        ]) {
          expect(clip.contains(point), isTrue);
        }
      }
    },
  );
  for (final viewport in [
    const Size(390, 844),
    const Size(430, 900),
    const Size(430, 720),
  ]) {
    testWidgets(
      'Page 2 drag at $viewport keeps dialogue readable and artwork clear',
      (tester) async {
        await mount(tester, width: viewport.width, height: viewport.height);
        final fixedPage = tester.getRect(
          find.byKey(const ValueKey('comic_page_frame')),
        );
        final fixedSource = tester.getRect(target(ComicTextKind.dialogue));
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(handle)),
        );
        await tester.pump();
        for (var pass = 0; pass < 2; pass++) {
          final start = tester.getCenter(find.byKey(handle));
          final end = tester.getCenter(target(ComicTextKind.dialogue));
          for (var i = 1; i <= 18; i++) {
            await gesture.moveTo(Offset.lerp(start, end, i / 18)!);
            await tester.pump(const Duration(milliseconds: 16));
            expect(
              tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
              fixedPage,
            );
            expect(tester.getRect(target(ComicTextKind.dialogue)), fixedSource);
            if (find.byKey(lens).evaluate().isNotEmpty) {
              expectArtworkClear(tester);
            }
          }
          await settle(tester);
        }
        final liquid = tester.widget<ComicLiquidLens>(find.byKey(lens));
        expect(liquid.target.text, 'What a graceful dancer!');
        expect(
          liquid.metrics.textHeight + liquid.metrics.speakerHeight,
          lessThanOrEqualTo(
            liquid.metrics.size.height - liquid.metrics.padding.vertical + .1,
          ),
        );
        expectArtworkClear(tester);
        await gesture.up();
        await settle(tester);
        expect(find.byKey(lens), findsNothing);
      },
    );
  }
  testWidgets(
    'lens shader compiles independently of the existing curl shader',
    (tester) async {
      final program = await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('shaders/comic_liquid_lens.frag'),
      );
      expect(program, isNotNull);
      final shader = program!.fragmentShader();
      shader.dispose();
    },
  );
  testWidgets(
    'fallback preserves colorful artwork through the glass interior',
    (tester) async {
      final key = GlobalKey();
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 270,
                  height: 120,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ColoredBox(color: Color(0xFF245EBD)),
                            ),
                            Expanded(
                              child: ColoredBox(color: Color(0xFFE9AC36)),
                            ),
                          ],
                        ),
                      ),
                      ComicLiquidLens(
                        target: a,
                        metrics: const ComicLensMetrics(Size(270, 120), 27, 0),
                        style: TextStyle(
                          fontSize: 19,
                          color: dark ? Colors.white : Colors.black,
                        ),
                        scaler: TextScaler.noScaling,
                        dark: dark,
                        direction: const Offset(0, 1),
                        reducedMotion: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pixels = (await tester.runAsync(() async {
          final picture = await boundary.toImage();
          try {
            return (await picture.toByteData())!.buffer.asUint8List();
          } finally {
            picture.dispose();
          }
        }))!;
        for (final sample in [
          (55, const Color(0xFF245EBD)),
          (220, const Color(0xFFE9AC36)),
        ]) {
          final offset = (90 * 270 + sample.$1) * 4;
          final expected = sample.$2.toARGB32();
          expect(pixels[offset], closeTo((expected >> 16) & 255, 40));
          expect(pixels[offset + 1], closeTo((expected >> 8) & 255, 40));
          expect(pixels[offset + 2], closeTo(expected & 255, 40));
          expect((pixels[offset] - pixels[offset + 2]).abs(), greaterThan(45));
        }
      }
    },
  );
  testWidgets(
    'secondary header taps, active route disposal and locale changes are safe',
    (tester) async {
      await mount(tester);
      var gesture = await dragTo(tester, target(ComicTextKind.caption));
      await tester.tap(find.byKey(const ValueKey('comic_header_more')));
      await settle(tester);
      expect(find.byKey(const ValueKey('comic_more_menu')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('comic_header_back')));
      await settle(tester);
      expect(find.byType(ComicReaderScreen), findsOneWidget);
      Get.find<LanguageService>().setLanguage(const Locale('kn', 'IN'));
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await gesture.cancel();
      gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      await tester.pumpWidget(const SizedBox());
      await gesture.moveBy(const Offset(20, 0));
      await gesture.cancel();
      await tester.pump(const Duration(seconds: 2));
      expect(Get.find<ComicController>().textMagnifierActive, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  test('placement stays safe and avoids protected artwork and source', () {
    const protected = Rect.fromLTWH(20, 150, 350, 360);
    for (final finger in [
      const Offset(0, 100),
      const Offset(390, 450),
      const Offset(10, 820),
    ]) {
      final rect = placeComicLens(
        viewport: const Rect.fromLTWH(0, 0, 390, 844),
        size: const Size(240, 90),
        finger: finger,
        target: a.bounds,
        protected: [protected],
        artwork: [protected],
      )!;
      expect(rect.left, greaterThanOrEqualTo(8));
      expect(rect.right, lessThanOrEqualTo(382));
      expect(rect.top, greaterThanOrEqualTo(8));
      expect(rect.bottom, lessThanOrEqualTo(836));
      expect(rect.overlaps(protected), isFalse);
      expect(rect.overlaps(a.bounds), isFalse);
    }
  });
  test('navigation and floating controls are hard placement exclusions', () {
    const viewing = Rect.fromLTWH(14, 10, 362, 650);
    const controls = Rect.fromLTWH(0, 670, 390, 150);
    const floating = Rect.fromLTWH(300, 20, 54, 54);
    for (final point in [
      const Offset(15, 650),
      const Offset(380, 790),
      const Offset(320, 35),
    ]) {
      final placed = placeComicLens(
        viewport: viewing,
        size: const Size(260, 130),
        finger: point,
        target: Rect.fromCenter(center: point, width: 90, height: 40),
        excluded: [floating, controls],
      );
      expect(placed, isNotNull);
      expect(placed!.overlaps(controls), isFalse);
      expect(placed.overlaps(floating), isFalse);
      expect(placed.left, greaterThanOrEqualTo(viewing.left + 8));
      expect(placed.bottom, lessThanOrEqualTo(viewing.bottom - 8));
    }
    expect(
      placeComicLens(
        viewport: viewing,
        size: const Size(260, 130),
        finger: Offset.zero,
        target: a.bounds,
        excluded: [viewing],
      ),
      isNull,
    );
  });
  testWidgets('lens stays above navigation through target transitions', (
    tester,
  ) async {
    await mount(tester);
    final area = tester.getRect(find.byType(ComicMagnifierViewingArea));
    final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
    for (final destination in [
      target(ComicTextKind.caption, 2),
      target(ComicTextKind.caption),
      target(ComicTextKind.dialogue, 1),
    ]) {
      await gesture.moveTo(tester.getCenter(destination));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final bounds = tester.getRect(find.byKey(lens));
        expectArtworkClear(tester);
        expect(bounds.bottom, lessThanOrEqualTo(area.bottom - 7));
        expect(bounds.top, greaterThanOrEqualTo(area.top + 7));
        expect(bounds.left, greaterThanOrEqualTo(area.left + 7));
        expect(bounds.right, lessThanOrEqualTo(area.right - 7));
      }
    }
    await gesture.up();
    await tester.pump();
    await settle(tester);
    expect(find.byKey(lens), findsNothing);
  });
  testWidgets(
    'only the handle starts magnification; tap enables artwork without a popup',
    (tester) async {
      await mount(tester);
      await tester.drag(target(ComicTextKind.caption), const Offset(0, 30));
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await tester.tap(find.byKey(handle));
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      expect(
        tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
        isFalse,
      );
    },
  );
  testWidgets(
    'release clears selection immediately and fades the floating popup',
    (tester) async {
      await mount(tester);
      final gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      await gesture.up();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('comic_magnifier_selection')),
        findsNothing,
      );
      expect(find.byKey(lens), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 60));
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(lens),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
    },
  );
  testWidgets(
    'drag follows pointer, detects exact text, swaps and clears in empty space',
    (tester) async {
      await mount(tester);
      final resting = tester.getCenter(find.byKey(handle));
      final caption = tester.widget<ComicMagnifierTarget>(
        target(ComicTextKind.caption),
      );
      final gesture = await dragTo(tester, target(ComicTextKind.caption));
      expect(tester.getCenter(find.byKey(handle)), isNot(resting));
      expect(tester.widget<Text>(find.byKey(lensText)).data, caption.text);
      expect(
        find.descendant(
          of: find.byKey(lens),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
      final dialogue = tester.widget<ComicMagnifierTarget>(
        target(ComicTextKind.dialogue),
      );
      await gesture.moveTo(tester.getCenter(target(ComicTextKind.dialogue)));
      await settle(tester);
      expect(find.byKey(lens), findsOneWidget);
      expect(find.byKey(lensText), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(lensText)).data, dialogue.text);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('comic_lens_speaker')))
            .data,
        dialogue.speaker,
      );
      await gesture.moveTo(resting);
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await gesture.up();
      await settle(tester);
      expect(tester.getCenter(find.byKey(handle)), resting);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a fully fitting caption does not rebuild for unused reading progress',
    (tester) async {
      await mount(tester);
      final bounds = tester.getRect(target(ComicTextKind.caption, 1));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(handle)),
      );
      await tester.pump();
      for (var x = bounds.left - 25; x <= bounds.center.dx; x += 4) {
        await gesture.moveTo(Offset(x, bounds.center.dy));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.moveTo(bounds.center);
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester.widget<ComicLiquidLens>(find.byKey(lens)).readingProgress,
        0,
      );
      await gesture.moveTo(Offset(bounds.right - 3, bounds.center.dy));
      await tester.pump();
      expect(
        tester.widget<ComicLiquidLens>(find.byKey(lens)).metrics.overflow,
        0,
      );
      expect(
        tester.widget<ComicLiquidLens>(find.byKey(lens)).readingProgress,
        0,
      );
      await gesture.up();
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
    },
  );
  testWidgets(
    'long scaled captions start at the first line and can reveal the complete last line',
    (tester) async {
      await initialize();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fullText = [
        'First line',
        ...List.filled(24, 'A long caption for progressive reading.'),
        'Last line',
      ].join('\n');
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: ComicTextMagnifier(
              pageId: 'long-caption',
              onActiveChanged: (_) {},
              child: ComicMagnifierViewingArea(
                child: Stack(
                  children: [
                    Positioned(
                      left: 100,
                      top: 300,
                      width: 160,
                      height: 30,
                      child: ComicMagnifierTarget(
                        pageId: 'long-caption',
                        id: 'long',
                        text: fullText,
                        kind: ComicTextKind.caption,
                        child: const ColoredBox(color: Colors.amber),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      final bounds = tester.getRect(target(ComicTextKind.caption));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(handle)),
      );
      await gesture.moveTo(Offset(bounds.left - 25, bounds.center.dy));
      await settle(tester);
      final liquid = tester.widget<ComicLiquidLens>(find.byKey(lens));
      expect(liquid.metrics.overflow, greaterThan(0));
      expect(liquid.readingProgress, 0);
      expect(tester.widget<Text>(find.byKey(lensText)).data, fullText);
      expect(
        tester.widget<Text>(find.byKey(lensText)).overflow,
        isNot(TextOverflow.ellipsis),
      );
      expect(
        tester.getTopLeft(find.byKey(lensText)).dy,
        greaterThanOrEqualTo(
          tester.getRect(find.byKey(lens)).top +
              liquid.metrics.padding.top -
              .1,
        ),
      );
      await gesture.moveTo(Offset(bounds.right + 25, bounds.center.dy));
      await tester.pump();
      expect(
        tester.widget<ComicLiquidLens>(find.byKey(lens)).readingProgress,
        1,
      );
      expect(
        tester.getBottomRight(find.byKey(lensText)).dy,
        closeTo(
          tester.getRect(find.byKey(lens)).bottom -
              liquid.metrics.padding.bottom,
          .1,
        ),
      );
      await gesture.up();
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );
  for (final style in ReaderStyle.values) {
    testWidgets(
      '$style blocks all turns and secondary pointers until release',
      (tester) async {
        await mount(tester, style: style);
        final controller = Get.find<ComicController>();
        final original = controller.currentPage.value;
        final gesture = await dragTo(tester, target(ComicTextKind.caption));
        if (style == ReaderStyle.pageFlip) {
          final flip = tester.widget<PageFlipView>(find.byType(PageFlipView));
          expect(flip.turnsEnabled, isFalse);
          expect(flip.gesturesEnabled, isFalse);
          controller.flipController.flipNext();
        } else {
          expect(
            tester
                .widget<VerticalFlowView>(find.byType(VerticalFlowView))
                .turnsEnabled,
            isFalse,
          );
          controller.verticalController.next();
        }
        await tester.tap(find.bySemanticsLabel('Next'), warnIfMissed: false);
        await settle(tester);
        expect(controller.currentPage.value, original);
        await gesture.up();
        await settle(tester);
        expect(find.byKey(lens), findsNothing);
        if (style == ReaderStyle.pageFlip) {
          controller.flipController.flipNext();
        } else {
          controller.verticalController.next();
        }
        await settle(tester);
        await settle(tester);
        expect(controller.currentPage.value, original + 1);
        expect(
          Get.find<ProgressService>().comicPosition('bahubali'),
          original + 1,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final code in ['kn', 'hi', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        '$code dark=$dark preserves text, fonts, compact lens and screen insets',
        (tester) async {
          await mount(
            tester,
            code: code,
            dark: dark,
            width: 320,
            textScale: 1.4,
          );
          for (final kind in ComicTextKind.values) {
            final source = tester.widget<ComicMagnifierTarget>(target(kind));
            final gesture = await dragTo(tester, target(kind));
            final text = tester.widget<Text>(find.byKey(lensText));
            expect(text.data, source.text);
            expect(text.style!.fontSize, greaterThanOrEqualTo(20));
            expect(
              text.style!.fontFamily,
              contains(switch (code) {
                'kn' => 'NotoSansKannada',
                'hi' => 'NotoSansDevanagari',
                _ => 'Nunito',
              }),
            );
            expect(text.textScaler!.scale(19), closeTo(26.6, .01));
            final measured = tester
                .widget<ComicLiquidLens>(find.byKey(lens))
                .metrics;
            expect(
              tester.getSize(find.byKey(lensText)).height,
              closeTo(measured.textHeight, .1),
            );
            final rect = tester.getRect(find.byKey(lens));
            expectArtworkClear(tester);
            final clip = tester
                .widget<ClipPath>(
                  find
                      .descendant(
                        of: find.byKey(lens),
                        matching: find.byType(ClipPath),
                      )
                      .first,
                )
                .clipper!
                .getClip(rect.size);
            // Fully wrapped lines must fit the clear interior, including the
            // last line beside the curved lower edge (regression from visual QA).
            for (final corner in [
              Offset(30, measured.padding.top),
              Offset(rect.width - 30, measured.padding.top),
              Offset(30, rect.height - measured.padding.bottom),
              Offset(rect.width - 30, rect.height - measured.padding.bottom),
            ]) {
              expect(
                clip.contains(corner),
                isTrue,
                reason: '$code $dark: $corner in ${rect.size}',
              );
            }
            expect(rect.left, greaterThanOrEqualTo(8));
            expect(rect.right, lessThanOrEqualTo(312));
            expect(rect.top, greaterThanOrEqualTo(24 + 56));
            expect(rect.bottom, lessThanOrEqualTo(844 - 16));
            expect(rect.height, lessThanOrEqualTo(700));
            await gesture.cancel();
            await settle(tester);
            expect(find.byKey(lens), findsNothing);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('edge proximity detects caption without clipping lens', (
    tester,
  ) async {
    await mount(tester);
    final rect = tester.getRect(target(ComicTextKind.caption));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(handle)),
    );
    await tester.pump();
    await gesture.moveTo(Offset(rect.right + 20, rect.center.dy));
    await settle(tester);
    final lensRect = tester.getRect(find.byKey(lens));
    expect(lensRect.right, lessThanOrEqualTo(382));
    expect(lensRect.left, greaterThanOrEqualTo(8));
    await gesture.up();
    await settle(tester);
  });
  testWidgets(
    'cancel, lifecycle interruption, resize and disposal clean up safely',
    (tester) async {
      await mount(tester);
      final resting = tester.getCenter(find.byKey(handle));
      var gesture = await dragTo(tester, target(ComicTextKind.caption));
      await gesture.cancel();
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      expect(tester.getCenter(find.byKey(handle)), resting);
      gesture = await dragTo(tester, target(ComicTextKind.caption));
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.inactive,
      );
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await gesture.cancel();
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.resumed,
      );
      gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      tester.view.physicalSize = const Size(844, 390);
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      await gesture.cancel();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reduced motion docks immediately and direct page changes clear selection',
    (tester) async {
      await mount(tester, reduced: true);
      var gesture = await dragTo(tester, target(ComicTextKind.caption));
      final released = tester.getCenter(find.byKey(handle));
      await gesture.up();
      await tester.pump();
      expect(tester.getCenter(find.byKey(handle)).dy, released.dy);
      expect(find.byKey(lens), findsNothing);
      gesture = await dragTo(tester, target(ComicTextKind.dialogue));
      Get.find<ComicController>().jumpToPage(3);
      await settle(tester);
      expect(find.byKey(lens), findsNothing);
      expect(
        tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
        isTrue,
      );
      await gesture.cancel();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('artwork zoom is independent and resets on page change', (
    tester,
  ) async {
    await mount(tester);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(viewer.scaleEnabled, isFalse);
    await tester.tap(find.byKey(handle));
    await settle(tester);
    expect(artworkViewer(tester).scaleEnabled, isTrue);
    viewer.transformationController!.value = Matrix4.diagonal3Values(2, 2, 1);
    await settle(tester);
    final zoomedTarget = tester.getCenter(target(ComicTextKind.caption));
    viewer.transformationController!.value = Matrix4.identity()
      ..translateByDouble(180 - zoomedTarget.dx, 300 - zoomedTarget.dy, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await settle(tester);
    expect(
      tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
      isFalse,
    );
    final gesture = await dragTo(tester, target(ComicTextKind.caption));
    expect(find.byKey(lens), findsOneWidget);
    expectArtworkClear(tester);
    await gesture.up();
    await settle(tester);
    expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 2);
    Get.find<ComicController>().jumpToPage(2);
    await settle(tester);
    expect(viewer.transformationController!.value, Matrix4.identity());
    expect(tester.takeException(), isNull);
  });
}
