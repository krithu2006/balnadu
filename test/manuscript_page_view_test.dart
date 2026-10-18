import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';

void main() {
  Future<PageController> mount(
    WidgetTester tester, {
    required bool layered,
    required List<int> taps,
    required List<int> builds,
  }) async {
    final controller = PageController(initialPage: 1);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 240,
            height: 400,
            child: RepaintBoundary(
              key: const ValueKey('capture'),
              child: ManuscriptPageView(
                controller: controller,
                physics: const ClampingScrollPhysics(),
                anchor: 1,
                layered: layered,
                itemCount: 3,
                itemBuilder: (context, index) {
                  builds[index]++;
                  return GestureDetector(
                    key: ValueKey('sheet_$index'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps[index]++,
                    child: ColoredBox(
                      color: [Colors.green, Colors.red, Colors.blue][index],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Future<int> pixel(WidgetTester tester, int x, int y) async {
    return (await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final offset = (y * image.width + x) * 4;
      final color = Color.fromARGB(
        bytes.getUint8(offset + 3),
        bytes.getUint8(offset),
        bytes.getUint8(offset + 1),
        bytes.getUint8(offset + 2),
      );
      image.dispose();
      return color.toARGB32();
    }))!;
  }

  for (final direction in [-1, 1]) {
    testWidgets(
      'incoming sheet paints and receives taps above anchored outgoing ($direction)',
      (tester) async {
        final taps = [0, 0, 0];
        final builds = [0, 0, 0];
        final controller = await mount(
          tester,
          layered: true,
          taps: taps,
          builds: builds,
        );
        final viewport = tester.getRect(find.byType(ManuscriptPageView));
        controller.jumpTo((1 + direction * .5) * 400);
        await tester.pump();

        final outgoing = tester.getRect(find.byKey(const ValueKey('sheet_1')));
        final incoming = tester.getRect(
          find.byKey(ValueKey('sheet_${1 + direction}')),
        );
        expect(outgoing, viewport);
        expect(incoming.top - outgoing.top, direction * 200);
        expect(outgoing.intersect(incoming).height, 200);
        expect(controller.page, closeTo(1 + direction * .5, .000001));

        final incomingY = direction == 1 ? 300 : 100;
        final outgoingY = direction == 1 ? 100 : 300;
        expect(
          await pixel(tester, 120, incomingY),
          (direction == 1 ? Colors.blue : Colors.green).toARGB32(),
        );
        expect(await pixel(tester, 120, outgoingY), Colors.red.toARGB32());
        await tester.tapAt(
          viewport.topLeft + Offset(120, incomingY.toDouble()),
        );
        await tester.tapAt(
          viewport.topLeft + Offset(120, outgoingY.toDouble()),
        );
        expect(taps[1 + direction], 1);
        expect(taps[1], 1);

        // Fractional movement changes paint geometry, never rebuilds content.
        final built = List<int>.of(builds);
        controller.jumpTo((1 + direction * .7) * 400);
        await tester.pump();
        expect(builds, built);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('sheet_1'))),
          viewport.topLeft,
        );

        // Reversing an interrupted turn restores the exact original surface.
        controller.jumpToPage(1);
        await tester.pump();
        expect(tester.getRect(find.byKey(const ValueKey('sheet_1'))), viewport);
        expect(await pixel(tester, 120, 200), Colors.red.toARGB32());
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('calm mode retains normal page slots and lazy children', (
    tester,
  ) async {
    final builds = [0, 0, 0];
    final controller = await mount(
      tester,
      layered: false,
      taps: [0, 0, 0],
      builds: builds,
    );
    expect(builds, [0, 1, 0]);
    final viewport = tester.getRect(find.byType(ManuscriptPageView));
    controller.jumpTo(600);
    await tester.pump();
    final outgoing = tester.getRect(find.byKey(const ValueKey('sheet_1')));
    final incoming = tester.getRect(find.byKey(const ValueKey('sheet_2')));
    expect(outgoing.top, viewport.top - 200);
    expect(incoming.top, viewport.top + 200);
    expect(outgoing.bottom, incoming.top);
    expect(builds, [0, 1, 1]);
    expect(await pixel(tester, 120, 100), Colors.red.toARGB32());
    expect(await pixel(tester, 120, 300), Colors.blue.toARGB32());
    expect(tester.takeException(), isNull);
  });
}
