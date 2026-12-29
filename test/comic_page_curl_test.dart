import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/parshvanath_comic.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  testWidgets('Shravan cover is static and curl starts at real page two', (
    tester,
  ) async {
    await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(home: ComicReaderScreen(storyId: 'shravanabelagola')),
    );
    await tester.runAsync(
      () => ui.FragmentProgram.fromAsset('shaders/comic_page_curl.frag'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final pages = shravanabelagolaComicPages();
    expect(pages[0].aspectRatio, closeTo(1086 / 1448, .0001));
    expect(pages[1].aspectRatio, closeTo(1024 / 1536, .0001));
    expect(pages[2].aspectRatio, closeTo(1024 / 1535, .0001));
    expect(pages[6].aspectRatio, closeTo(1023 / 1537, .0001));
    expect(pages[0].aspectRatio, isNot(pages[1].aspectRatio));

    final controller = Get.find<ComicController>();
    final staticCover = find.byKey(const ValueKey('shravan_static_cover'));
    expect(staticCover, findsOneWidget);
    expect(find.byType(PageFlipView), findsNothing);
    var frameSize = tester.getSize(
      find.byKey(const ValueKey('comic_page_frame')),
    );
    expect(
      frameSize.width / frameSize.height,
      closeTo(pages[0].aspectRatio, .002),
    );
    var art = tester.widget<Image>(
      find.descendant(of: staticCover, matching: find.byType(Image)),
    );
    expect(
      (art.image as ResizeImage).imageProvider,
      isA<AssetImage>().having(
        (p) => p.assetName,
        'assetName',
        pages[0].imagePath,
      ),
    );
    expect(art.fit, BoxFit.contain);

    // Page 1 -> 2 is immediate and reports the real (zero-based) page index.
    tester
        .widget<InkWell>(
          find.descendant(
            of: find.bySemanticsLabel('next'),
            matching: find.byType(InkWell),
          ),
        )
        .onTap!();
    await tester.pump();
    expect(controller.currentPage.value, 1);
    expect(find.byKey(const ValueKey('shravan_static_cover')), findsNothing);
    final flip = find.byType(PageFlipView);
    expect(flip, findsOneWidget);
    final flipWidget = tester.widget<PageFlipView>(flip);
    expect(flipWidget.pages, hasLength(9));
    expect(flipWidget.currentPage, 0);
    expect(flipWidget.initialPage, 0);
    frameSize = tester.getSize(find.byKey(const ValueKey('comic_page_frame')));
    expect(
      frameSize.width / frameSize.height,
      closeTo(pages[1].aspectRatio, .002),
    );
    art = tester.widget<Image>(
      find.descendant(of: flip, matching: find.byType(Image)).first,
    );
    expect(
      (art.image as ResizeImage).imageProvider,
      isA<AssetImage>().having(
        (p) => p.assetName,
        'assetName',
        pages[1].imagePath,
      ),
    );
    expect(art.fit, BoxFit.contain);

    controller.flipController.flipNext();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 2);
    expect(tester.widget<PageFlipView>(flip).currentPage, 1);
    frameSize = tester.getSize(find.byKey(const ValueKey('comic_page_frame')));
    expect(
      frameSize.width / frameSize.height,
      closeTo(pages[2].aspectRatio, .002),
    );

    // Curl back to real page 2, then the page-2 -> cover transition is direct.
    controller.flipController.flipPrevious();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage.value, 1);
    controller.onPageChanged(0);
    await tester.pump();
    expect(controller.currentPage.value, 0);
    expect(find.byType(PageFlipView), findsNothing);
    expect(find.byKey(const ValueKey('shravan_static_cover')), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Shravan resume starts at the saved real page after the cover', (
    tester,
  ) async {
    await initialize();
    Get.find<ProgressService>().saveComicPosition('shravanabelagola', 3);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(home: ComicReaderScreen(storyId: 'shravanabelagola')),
    );
    await tester.pump(const Duration(seconds: 1));
    final controller = Get.find<ComicController>();
    expect(controller.initialPage, 3);
    expect(controller.currentPage.value, 3);
    expect(find.byKey(const ValueKey('shravan_static_cover')), findsNothing);
    final flip = tester.widget<PageFlipView>(find.byType(PageFlipView));
    expect(flip.pages, hasLength(9));
    expect(flip.initialPage, 2);
    expect(flip.currentPage, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Bahubali and Parshvanath retain per-page frame geometry', (
    tester,
  ) async {
    await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final storyId in ['bahubali', 'parshvanath']) {
      await tester.pumpWidget(const SizedBox());
      if (Get.isRegistered<ComicController>()) {
        Get.delete<ComicController>(force: true);
      }
      await tester.pumpWidget(
        GetMaterialApp(home: ComicReaderScreen(storyId: storyId)),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      final pages = storyId == 'bahubali'
          ? bahubaliStoryComicPages()
          : parshvanathComicPages();
      final controller = Get.find<ComicController>();
      final flip = find.byType(PageFlipView);
      expect(flip, findsOneWidget);
      expect(find.byKey(const ValueKey('shravan_static_cover')), findsNothing);
      expect(tester.widget<PageFlipView>(flip).pages, hasLength(pages.length));
      expect(tester.widget<PageFlipView>(flip).initialPage, 0);
      final varyingPage = storyId == 'bahubali' ? 11 : 8;
      if (storyId == 'parshvanath') {
        expect(pages[3].aspectRatio, closeTo(1023 / 1537, .0001));
      } else {
        expect(pages[4].aspectRatio, closeTo(1024 / 1536, .0001));
        expect(pages[11].aspectRatio, closeTo(1024 / 1535, .0001));
      }
      controller.currentPage.value = varyingPage;
      await tester.pump(const Duration(milliseconds: 100));

      final size = tester.getSize(flip);
      expect(
        size.width / size.height,
        closeTo(pages[varyingPage].aspectRatio, .002),
        reason: storyId,
      );
      final pageImage = tester.widget<Image>(
        find.descendant(of: flip, matching: find.byType(Image)),
      );
      final provider = pageImage.image as ResizeImage;
      expect(
        (provider.imageProvider as AssetImage).assetName,
        pages[varyingPage].imagePath,
      );
      expect(pageImage.fit, BoxFit.contain);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'comic pages remain flat and full after invalid, cancelled, and completed turns',
    (tester) async {
      final capture = GlobalKey();
      final controller = PageFlipViewController();
      final changed = <int>[];
      Widget sheet(String asset) => Padding(
        padding: const EdgeInsets.all(4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Image.asset(asset, fit: BoxFit.contain),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: capture,
              child: SizedBox(
                width: 320,
                height: 480,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black, width: 4),
                      ),
                    ),
                    PageFlipView(
                      comicSheet: true,
                      paperColor: const Color(0xFFF5F1E8),
                      controller: controller,
                      onPageChanged: changed.add,
                      pages: [
                        sheet('assets/stories/bahubali/comic/page_15.jpeg'),
                        sheet('assets/stories/bahubali/comic/page_16.jpeg'),
                      ],
                    ),
                  ],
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

      Future<void> expectFlat(int index) async {
        expect(changed.isEmpty ? 0 : changed.last, index);
        expect(find.byKey(const ValueKey('page_turn_curl')), findsNothing);
        final boundary =
            capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final data = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          image.dispose();
          return bytes!;
        });
        // Both real page assets have coloured art 20 px inside the left rim.
        // The curl's opaque, pale paper would make this sample near-neutral.
        const offset = (90 * 320 + 20) * 4;
        final red = data!.getUint8(offset);
        final green = data.getUint8(offset + 1);
        final blue = data.getUint8(offset + 2);
        expect(
          red > 205 &&
              green > 205 &&
              blue > 195 &&
              (red - green).abs() < 25 &&
              (green - blue).abs() < 25,
          isFalse,
          reason: 'Page ${index + 1} left edge is blank: ($red, $green, $blue)',
        );
      }

      await expectFlat(0);
      final bounds = tester.getRect(find.byType(PageFlipView));
      final invalid = await tester.startGesture(bounds.centerLeft);
      await invalid.moveBy(const Offset(120, 0));
      await invalid.up();
      await tester.pumpAndSettle();
      await expectFlat(0);

      final cancel = await tester.startGesture(
        bounds.centerRight - const Offset(20, 0),
      );
      await cancel.moveBy(const Offset(-25, 0));
      await cancel.moveBy(const Offset(-85, 0));
      await tester.pump();
      await cancel.moveBy(const Offset(110, 0));
      await cancel.up();
      await tester.pumpAndSettle();
      await expectFlat(0);

      controller.flipNext();
      await tester.pumpAndSettle();
      await expectFlat(1);
      controller.flipPrevious();
      await tester.pumpAndSettle();
      await expectFlat(0);
      expect(changed, [1, 0]);
      expect(tester.takeException(), isNull);
    },
  );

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
    // Outside stroke preserves the original 14 dp outer curve and 4 dp frame.
    expect(border.borderRadius, BorderRadius.circular(14 - 4));
    expect(
      border.border,
      Border.all(
        color: Colors.black,
        width: 4,
        strokeAlign: BorderSide.strokeAlignOutside,
      ),
    );
    final artClip = find
        .descendant(
          of: find.byType(ComicPageView),
          matching: find.byType(ClipRRect),
        )
        .first;
    expect(tester.widget<ClipRRect>(artClip).borderRadius, border.borderRadius);
    expect(tester.getSize(artClip), tester.getSize(frame));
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
    // Artwork pinch zoom remains independent of the text drag handle.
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
    // Returning a pinch to 1x restores page turns.
    viewer.transformationController!.value = Matrix4.identity();
    await tester.pump();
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
