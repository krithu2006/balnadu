import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/home_scroll_under_header.dart';

const _under = Color(0xFF416E92);
const _size = Size(240, 160);

Future<void> _mount(
  WidgetTester tester, {
  required GlobalKey boundary,
  required ScrollController controller,
  required AppPalette palette,
  Color under = _under,
  bool reducedMotion = false,
}) async {
  AppColors.palette = palette;
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        brightness: palette.brightness,
        colorScheme: ColorScheme.fromSeed(
          seedColor: palette.primaryFill,
          brightness: palette.brightness,
          surface: palette.creamCard,
        ),
      ),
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
                    child: LiquidNavigationGlass(
                      child: SizedBox(width: 112, height: 47),
                    ),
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
  for (final colorTheme in AppColorTheme.values) {
    for (final dark in [false, true]) {
      testWidgets(
        '${colorTheme.name} ${dark ? 'dark' : 'light'} blurs only the local identity lens',
        (tester) async {
          final controller = ScrollController(initialScrollOffset: 24);
          addTearDown(controller.dispose);
          final boundary = GlobalKey();
          await _mount(
            tester,
            boundary: boundary,
            controller: controller,
            palette: colorTheme.palette(dark),
          );
          final pixels = await _pixels(tester, boundary);
          // The old full-width scroll guard covered these artwork samples.
          for (final sample in [(0, 30), (180, 30), (120, 88), (120, 159)]) {
            expect(_at(pixels, sample.$1, sample.$2), _under);
          }
          final lensColor = _at(pixels, 76, 38);
          expect(lensColor, isNot(_under));
          expect(lensColor, isNot(colorTheme.palette(dark).background));
          final lens = find.byType(LiquidNavigationGlass);
          expect(
            find.descendant(of: lens, matching: find.byType(BackdropFilter)),
            findsOneWidget,
          );
          final material = tester.widget<GlassSurface>(
            find.descendant(of: lens, matching: find.byType(GlassSurface)),
          );
          expect(material.blurSigma, greaterThan(0));
          expect(material.fill!.a, lessThanOrEqualTo(.12));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('scroll and return preserve the same translucent lens', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    await _mount(
      tester,
      boundary: boundary,
      controller: controller,
      palette: AppColorTheme.signature.palette(false),
    );
    final top = await _pixels(tester, boundary);
    for (final offset in [12.0, 24.0, 500.0, 12.0, 0.0]) {
      controller.jumpTo(offset);
      await tester.pump();
      expect(await _pixels(tester, boundary), orderedEquals(top));
    }
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('reduced motion keeps a static local lens with no ticker', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    await _mount(
      tester,
      boundary: boundary,
      controller: controller,
      palette: AppColorTheme.forest.palette(false),
      reducedMotion: true,
    );
    controller.jumpTo(24);
    await tester.pump();
    expect(_at(await _pixels(tester, boundary), 180, 30), _under);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
