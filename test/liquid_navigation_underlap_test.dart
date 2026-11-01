import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;

const _back = ValueKey('liquid_back');
const _title = ValueKey('liquid_title');
const _ground = Color(0xff104050);

Color _stripe(int row, int x) {
  final first = x % 4 < 2;
  return row.isEven
      ? (first ? Colors.black : Colors.white)
      : (first ? const Color(0xffffd000) : const Color(0xff102070));
}

class _Stripes extends CustomPainter {
  const _Stripes(this.row);
  final int row;
  @override
  void paint(Canvas canvas, Size size) {
    for (var x = 0; x < size.width; x += 2) {
      canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), 0, 2, size.height),
        Paint()
          ..isAntiAlias = false
          ..color = _stripe(row, x),
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => row != oldDelegate.row;
}

List<int> _rgba(Color color) => [
  (color.r * 255).round(),
  (color.g * 255).round(),
  (color.b * 255).round(),
  255,
];

Future<(int, Uint8List)> _raster(
  WidgetTester tester,
  GlobalKey boundary,
) async {
  return (await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final result = (image.width, bytes!.buffer.asUint8List());
    image.dispose();
    return result;
  }))!;
}

List<int> _pixel((int, Uint8List) raster, int x, int y) {
  final index = (y * raster.$1 + x) * 4;
  return raster.$2.sublist(index, index + 4);
}

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    AppColors.palette = AppPalette.light;
    Get.reset();
  });

  for (final family in AppColorTheme.values) {
    for (final dark in [false, true]) {
      testWidgets(
        '${family.name} ${dark ? 'dark' : 'light'} blur samples continuous '
        'artwork while surrounding pixels remain untinted',
        (tester) async {
          tester.view.physicalSize = const Size(390, 600);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final palette = family.palette(dark);
          AppColors.palette = palette;
          final boundary = GlobalKey();
          final scroll = ScrollController();
          addTearDown(scroll.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.forLocale(const Locale('en', 'US'), palette),
              home: RepaintBoundary(
                key: boundary,
                child: Scaffold(
                  backgroundColor: _ground,
                  body: FloatingPageOverlay(
                    header: FloatingPageHeader(
                      title: 'Settings',
                      titleKey: _title,
                      backKey: _back,
                      onBack: () {},
                    ),
                    child: FloatingPageScrollView(
                      controller: scroll,
                      underlapAtRest: true,
                      children: [
                        for (var row = 0; row < 20; row++)
                          SizedBox(
                            height: 80,
                            child: CustomPaint(painter: _Stripes(row)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final title = tester.getRect(find.byKey(_title));
          final back = tester.getRect(find.byKey(_back));
          expect(back.size, const Size(48, 48));
          final lenses = find.byType(LiquidNavigationGlass);
          expect(lenses, findsNWidgets(2));
          expect(
            find.descendant(of: lenses, matching: find.byType(BackdropFilter)),
            findsNWidgets(2),
          );
          for (final surface in tester.widgetList<GlassSurface>(
            find.descendant(of: lenses, matching: find.byType(GlassSurface)),
          )) {
            expect(surface.blurSigma, 16);
            expect(surface.fill!.a, lessThanOrEqualTo(.121));
            expect((surface.border! as Border).top.width, lessThan(1));
            expect(surface.sheen, isFalse);
          }
          final original = await _raster(tester, boundary);
          // This point lies inside the circle, clear of its chevron and rim.
          final lensPixel = _pixel(original, 30, 20);
          expect(lensPixel.take(3), everyElement(inExclusiveRange(20, 235)));
          expect(lensPixel, isNot(_rgba(_stripe(0, 30))));
          final samples = <List<int>>[];
          for (final requested in [
            0.0,
            50.0,
            80.0,
            150.0,
            160.0,
            500.0,
            scroll.position.maxScrollExtent,
            0.0,
          ]) {
            scroll.jumpTo(requested);
            await tester.pump();
            final raster = await _raster(tester, boundary);
            // Row boundaries80/160 previously exposed a page-ground gap with
            // an unclipped padded viewport. The real sliver never flashes.
            for (final x in [4, 300, 386]) {
              final row = ((requested + 32) / 80).floor();
              expect(_pixel(raster, x, 32), _rgba(_stripe(row, x)));
            }
            samples.add(_pixel(raster, 30, 20));
            expect(tester.getRect(find.byKey(_title)), title);
            expect(tester.getRect(find.byKey(_back)), back);
          }
          expect(samples[0], isNot(samples[2]));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'native pinned obstruction reveals focus and actions below glass',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var taps = 0;
      const field = ValueKey('focus_field');
      const action = ValueKey('reveal_action');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FloatingPageOverlay(
              header: FloatingPageHeader(title: 'Settings', onBack: () {}),
              child: FloatingPageScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 1000),
                    TextField(key: field, focusNode: focus),
                    const SizedBox(height: 100),
                    TextButton(
                      key: action,
                      onPressed: () => taps++,
                      child: const Text('Reveal action'),
                    ),
                    const SizedBox(height: 1000),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      focus.requestFocus();
      await tester.pumpAndSettle();
      final header = tester.getRect(find.byType(FloatingPageHeader));
      expect(focus.hasFocus, isTrue);
      expect(tester.getRect(find.byKey(field)).top, greaterThan(header.bottom));
      await Scrollable.ensureVisible(tester.element(find.byKey(action)));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(Viewport)).top, 0);
      expect(
        tester.getRect(find.byKey(action)).top,
        greaterThan(header.bottom),
      );
      await tester.tap(find.byKey(action));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '48dp Back has native semantics and cancellable spring feedback',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        var pops = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FloatingPageOverlay(
                header: FloatingPageHeader(
                  title: 'Settings',
                  backKey: _back,
                  onBack: () => pops++,
                ),
                child: FloatingPageScrollView(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final back = tester.getRect(find.byKey(_back));
        expect(back.size, const Size(48, 48));
        final node = tester.getSemantics(find.byType(RoundGlassBackButton));
        expect(node.label, contains('Back'));
        expect(node.flagsCollection.isButton, isTrue);
        double scale() => tester
            .widget<Transform>(
              find
                  .descendant(
                    of: find.byType(SpringPressFeedback),
                    matching: find.byType(Transform),
                  )
                  .first,
            )
            .transform
            .storage[0];
        final gesture = await tester.startGesture(back.center);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        expect(scale(), lessThan(1));
        expect(tester.getRect(find.byKey(_back)).center, back.center);
        expect(tester.getSize(find.byKey(_back)), back.size);
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(scale(), 1);
        expect(pops, 0);
        await tester.tapAt(back.centerLeft + const Offset(2, 0));
        await tester.pumpAndSettle();
        expect(pops, 1);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}
