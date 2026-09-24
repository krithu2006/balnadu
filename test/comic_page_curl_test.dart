import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  testWidgets('comic captures only the sheet and zoom blocks all navigation', (
    tester,
  ) async {
    await initialize();
    Get.find<ProgressService>().earnedBadgeIds.addAll(
      allBadges.map((badge) => badge.id),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GetMaterialApp(home: ComicReaderScreen()));
    await tester.runAsync(
      () => ui.FragmentProgram.fromAsset('shaders/comic_page_curl.frag'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final flip = find.byType(PageFlipView);
    final bounds = tester.getSize(flip);
    expect(bounds.width / bounds.height, closeTo(2 / 3, .001));
    expect(tester.widget<PageFlipView>(flip).comicSheet, isTrue);
    final frame = find.byKey(const ValueKey('comic_page_frame'));
    expect(frame, findsOneWidget);
    expect(tester.getRect(frame), tester.getRect(flip));
    final border =
        tester.widget<DecoratedBox>(frame).decoration as BoxDecoration;
    expect(border.borderRadius, BorderRadius.circular(14));
    expect(border.border, Border.all(color: Colors.black, width: 4));
    final sheetStack = find
        .ancestor(of: frame, matching: find.byType(Stack))
        .first;
    final layers = tester.widget<Stack>(sheetStack).children;
    expect(layers[0].key, const ValueKey('comic_page_frame'));
    expect(layers[1], isA<PageFlipView>());
    final controller = Get.find<ComicController>();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    await tester.tap(find.byKey(const ValueKey('comic_magnifier_button')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    viewer.transformationController!.value = Matrix4.identity()
      ..translateByDouble(-30, -20, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();
    controller.flipController.flipNext();
    await tester.flingFrom(
      tester.getCenter(find.byType(InteractiveViewer)),
      const Offset(-120, 0),
      1400,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 0);
    expect(find.byKey(const ValueKey('page_turn_curl')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('comic_magnifier_button')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(viewer.transformationController!.value, Matrix4.identity());
    controller.flipController.flipNext();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 1);
    controller.flipController.flipPrevious();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 0);
    final drag = await tester.startGesture(
      tester.getRect(flip).centerRight - const Offset(20, 0),
    );
    await drag.moveBy(const Offset(-30, 0));
    await drag.moveBy(const Offset(-120, 0));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
    // The shader paints inside PageFlipView, which is above the frame sibling.
    expect(tester.getRect(frame), tester.getRect(flip));
    await drag.moveBy(const Offset(150, 0));
    await tester.pump(const Duration(milliseconds: 150));
    await drag.up();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'curl pixels reveal next sheet with opaque back and stable stage',
    (tester) async {
      final capture = GlobalKey();
      final controller = PageFlipViewController();
      Widget sheet(Color color) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ColoredBox(
          color: Colors.black,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: ColoredBox(color: color),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: capture,
              child: ColoredBox(
                color: const Color(0xFF402020),
                child: SizedBox(
                  width: 360,
                  height: 600,
                  child: Center(
                    child: SizedBox(
                      width: 320,
                      height: 480,
                      child: PageFlipView(
                        comicSheet: true,
                        paperColor: const Color(0xFFF5F1E8),
                        controller: controller,
                        pages: [sheet(Colors.red), sheet(Colors.blue)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('shaders/comic_page_curl.frag'),
      );
      await tester.pumpAndSettle();
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(PageFlipView)),
      );
      await drag.moveBy(const Offset(-25, 0));
      await drag.moveBy(const Offset(-135, 0));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
      final boundary =
          capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        return bytes!;
      });
      List<int> pixel(int x, int y) =>
          List.generate(4, (i) => pixels!.getUint8((y * 360 + x) * 4 + i));
      expect(pixel(180, 30), [64, 32, 32, 255]); // Stage above sheet.
      expect(pixel(180, 570), [64, 32, 32, 255]); // Stage below sheet.
      expect(pixel(330, 320)[2], greaterThan(230)); // Next blue page.
      final back = pixel(190, 320);
      expect(back[0], greaterThan(210));
      expect((back[0] - back[1]).abs(), lessThan(12)); // No red ink bleed.
      expect(back[3], 255);
      await drag.up();
      await tester.pumpAndSettle();
    },
  );
}
