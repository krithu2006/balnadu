import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

void main() {
  final capture = find.byKey(const ValueKey('paint_capture'));
  const colors = [Color(0xFF1565C0), Color(0xFFB71C1C), Color(0xFF1B5E20)];

  Future<VerticalFlowController> mount(
    WidgetTester tester, {
    bool disableAnimations = false,
    bool accessibleNavigation = false,
  }) async {
    final controller = VerticalFlowController();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Center(
          child: SizedBox(
            width: 240,
            height: 400,
            child: MediaQuery(
              data: MediaQueryData(
                disableAnimations: disableAnimations,
                accessibleNavigation: accessibleNavigation,
              ),
              child: RepaintBoundary(
                key: const ValueKey('paint_capture'),
                child: VerticalFlowView(
                  controller: controller,
                  currentPage: 1,
                  itemCount: 3,
                  onPageChanged: (_) {},
                  onPastLastPage: () {},
                  itemBuilder: (_, i) => ColoredBox(color: colors[i]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Rect painted(WidgetTester tester, int page) => tester.getRect(
    find
        .descendant(
          of: find.byKey(ValueKey('vertical_flow_scale_$page')),
          matching: find.byType(RepaintBoundary),
        )
        .first,
  );

  Future<Color> pixel(WidgetTester tester, Offset global) async {
    final local = global - tester.getTopLeft(capture);
    return (await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(capture)
          .toImage(pixelRatio: 1);
      try {
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final offset = (local.dy.floor() * image.width + local.dx.floor()) * 4;
        return Color.fromARGB(
          bytes.getUint8(offset + 3),
          bytes.getUint8(offset),
          bytes.getUint8(offset + 1),
          bytes.getUint8(offset + 2),
        );
      } finally {
        image.dispose();
      }
    }))!;
  }

  Future<void> moveTo(
    WidgetTester tester,
    TestGesture finger,
    double page,
  ) async {
    final pages = tester
        .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
        .controller;
    for (var i = 0; i < 2; i++) {
      final difference = page - pages.page!;
      if (difference.abs() < .00001) break;
      await finger.moveBy(Offset(0, -difference * 400));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(pages.page, closeTo(page, .00001));
  }

  for (final direction in [-1, 1]) {
    testWidgets(
      'Android configuration paints overlapping scaled sheets, direction $direction',
      (tester) async {
        await mount(tester);
        final viewport = tester.getRect(capture);
        final finger = await tester.startGesture(viewport.center);
        await finger.moveBy(Offset(0, -24.0 * direction));
        await tester.pump();
        final incoming = 1 + direction;
        for (final fraction in [.25, .5, .75, .5, .25]) {
          await moveTo(tester, finger, 1 + direction * fraction);
          final arriving = painted(tester, incoming);
          final departing = painted(tester, 1);
          final overlap = arriving.intersect(departing).intersect(viewport);
          expect(overlap.height, greaterThan(20));
          expect(
            arriving.width,
            inExclusiveRange(viewport.width * .93, viewport.width),
          );
          expect(
            departing.width,
            inExclusiveRange(viewport.width * .975, viewport.width),
          );
          // The pixel in the actual overlapping area must belong to the
          // arriving sheet in BOTH directions, not just have correct transforms.
          expect(await pixel(tester, overlap.center), colors[incoming]);
          expect(
            find.byKey(const ValueKey('living_story_scroll_edge')),
            findsOneWidget,
          );
        }
        await moveTo(tester, finger, 1);
        await finger.up();
        await tester.pumpAndSettle();
        expect(painted(tester, 1), viewport);
        expect(await pixel(tester, viewport.center), colors[1]);
        expect(
          find.byKey(const ValueKey('living_story_scroll_edge')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final screenReader in [false, true]) {
    testWidgets(
      'explicit ${screenReader ? 'accessible navigation' : 'reduced motion'} uses calm page geometry',
      (tester) async {
        await mount(
          tester,
          disableAnimations: !screenReader,
          accessibleNavigation: screenReader,
        );
        final finger = await tester.startGesture(tester.getCenter(capture));
        await finger.moveBy(const Offset(0, -24));
        await tester.pump();
        await moveTo(tester, finger, 1.5);
        expect(
          painted(tester, 1).intersect(painted(tester, 2)).height,
          closeTo(0, .001),
        );
        expect(
          find.byKey(const ValueKey('living_story_scroll_edge')),
          findsNothing,
        );
        expect(
          tester
              .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
              .layered,
          isFalse,
        );
        await moveTo(tester, finger, 1);
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
