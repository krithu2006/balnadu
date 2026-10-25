import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/home_scroll_under_header.dart';

const _under = Color(0xFF416E92);
const _size = Size(240, 160);

Future<void> _mount(
  WidgetTester tester, {
  required GlobalKey boundary,
  required ScrollController controller,
  required Color background,
  Color under = _under,
  bool reducedMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(
              size: _size,
              child: RepaintBoundary(
                key: boundary,
                child: HomeScrollUnderHeader(
                  backgroundColor: background,
                  scrollable: ListView(
                    controller: controller,
                    padding: EdgeInsets.zero,
                    children: [
                      SizedBox(height: 1000, child: ColoredBox(color: under)),
                    ],
                  ),
                  header: const Positioned(
                    left: 22,
                    top: 14,
                    child: SizedBox(width: 112, height: 47),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<Uint8List> _pixels(WidgetTester tester, GlobalKey key) async =>
    (await tester.runAsync(() async {
      final render =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return bytes!.buffer.asUint8List();
    }))!;

Color _at(Uint8List pixels, int x, int y) {
  final i = (y * _size.width.toInt() + x) * 4;
  return Color.fromARGB(pixels[i + 3], pixels[i], pixels[i + 1], pixels[i + 2]);
}

void main() {
  for (final palette in AppColorTheme.values) {
    for (final dark in [false, true]) {
      testWidgets(
        '${palette.name} ${dark ? 'dark' : 'light'} keeps the logo guard opaque and the material bounded',
        (tester) async {
          final controller = ScrollController(initialScrollOffset: 24);
          addTearDown(controller.dispose);
          final boundary = GlobalKey();
          final background = palette.palette(dark).background;
          await _mount(
            tester,
            boundary: boundary,
            controller: controller,
            background: background,
          );
          final pixels = await _pixels(tester, boundary);
          // Includes the final row of the original opaque protection band.
          for (final y in [0, 14, 30, 61, 63]) {
            for (final x in [0, 22, 120, 239]) {
              expect(_at(pixels, x, y), background);
            }
          }
          for (final y in [88, 89, 159]) {
            expect(_at(pixels, 120, y), _under);
          }
          final feather = _at(pixels, 120, 71);
          expect(feather, isNot(background));
          expect(feather, isNot(_under));
          // A background-aware base plus contact depth remains within the
          // authored palette and underlying art; no global gloss or glow.
          final originalFade = Color.alphaBlend(
            background.withValues(alpha: (88 - 71.5) / 24),
            _under,
          );
          for (final channels in [
            (feather.r, originalFade.r),
            (feather.g, originalFade.g),
            (feather.b, originalFade.b),
          ]) {
            expect(channels.$1, lessThan(channels.$2));
            expect((channels.$1 - channels.$2).abs(), lessThan(.045));
          }
          expect(find.byType(BackdropFilter), findsNothing);
        },
      );
    }
  }

  testWidgets('top and return-to-top paint no new surface or rim', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    await _mount(
      tester,
      boundary: boundary,
      controller: controller,
      background: AppColorTheme.signature.palette(false).background,
    );
    final top = await _pixels(tester, boundary);
    for (var y = 0; y < _size.height; y++) {
      for (var x = 0; x < _size.width; x++) {
        expect(_at(top, x, y), _under);
      }
    }
    controller.jumpTo(500);
    await tester.pump();
    controller.jumpTo(0);
    await tester.pump();
    expect(await _pixels(tester, boundary), orderedEquals(top));
  });

  testWidgets('scroll-linked material reverses from its live progress', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    final background = AppColorTheme.peacock.palette(true).background;
    await _mount(
      tester,
      boundary: boundary,
      controller: controller,
      background: background,
    );
    controller.jumpTo(12);
    await tester.pump();
    final half = await _pixels(tester, boundary);
    final halfColor = _at(half, 120, 30);
    final expectedHalf = Color.alphaBlend(
      background.withValues(alpha: .5),
      _under,
    );
    for (final pair in [
      (halfColor.r, expectedHalf.r),
      (halfColor.g, expectedHalf.g),
      (halfColor.b, expectedHalf.b),
    ]) {
      expect(pair.$1, closeTo(pair.$2, 1 / 255));
    }
    controller.jumpTo(24);
    await tester.pump();
    controller.jumpTo(12);
    await tester.pump();
    expect(await _pixels(tester, boundary), orderedEquals(half));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('reduced motion keeps direct scroll feedback without a ticker', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    final background = AppColorTheme.forest.palette(false).background;
    await _mount(
      tester,
      boundary: boundary,
      controller: controller,
      background: background,
      reducedMotion: true,
    );
    controller.jumpTo(24);
    await tester.pump();
    expect(_at(await _pixels(tester, boundary), 120, 63), background);
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.byType(BackdropFilter), findsNothing);
  });
}
