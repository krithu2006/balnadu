import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

class _Book {
  final controller = VerticalFlowController();
  final commits = <int>[];
  final builds = <int, int>{};
  final boundary = GlobalKey();
  int current = 2, finished = 0;
  bool reduced = false, enabled = true;
  late StateSetter rebuild;

  Future<void> mount(WidgetTester tester, {bool accessible = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                accessibleNavigation: accessible,
              ),
              child: RepaintBoundary(
                key: boundary,
                child: VerticalFlowView(
                  controller: controller,
                  currentPage: current,
                  itemCount: 8,
                  turnsEnabled: enabled,
                  pageLabel: (index) => 'Page ${index + 1}',
                  onPageChanged: (index) {
                    commits.add(index);
                    setState(() => current = index);
                  },
                  onPastLastPage: () => finished++,
                  itemBuilder: (_, index) {
                    builds.update(
                      index,
                      (count) => count + 1,
                      ifAbsent: () => 1,
                    );
                    return ColoredBox(
                      color: const Color(0xFFF4EADA),
                      child: Center(child: Text('Surface $index')),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
  }
}

double _scale(WidgetTester tester, int index) => tester
    .widget<Transform>(find.byKey(ValueKey('vertical_flow_scale_$index')))
    .transform
    .entry(0, 0);
double _opacity(WidgetTester tester, int index) => tester
    .widget<Opacity>(find.byKey(ValueKey('vertical_flow_opacity_$index')))
    .opacity;
Offset _offset(WidgetTester tester, int index) {
  final xyz = tester
      .widget<Transform>(find.byKey(ValueKey('vertical_flow_page_$index')))
      .transform
      .getTranslation();
  return Offset(xyz.x, xyz.y);
}

final _gold = find.byKey(const ValueKey('living_story_scroll_edge'));
final _view = find.byType(PageView);

Future<TestGesture> _drag(WidgetTester tester, double fraction) async {
  final gesture = await tester.startGesture(tester.getCenter(_view));
  await gesture.moveBy(const Offset(0, -24));
  await tester.pump();
  await gesture.moveBy(Offset(0, -tester.getSize(_view).height * fraction));
  await tester.pump();
  return gesture;
}

void main() {
  testWidgets(
    'initial and externally restored pages are clear and have no acknowledgment',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      expect(_scale(tester, 2), 1);
      expect(_opacity(tester, 2), 1);
      expect(_offset(tester, 2), Offset.zero);
      expect(_gold, findsNothing);
      book.rebuild(() => book.current = 5);
      await tester.pump();
      expect(_scale(tester, 5), 1);
      expect(_opacity(tester, 5), 1);
      expect(_gold, findsNothing);
      expect(book.commits, isEmpty);
    },
  );

  testWidgets(
    'entrance tracks actual scroll, stays still under the finger and preserves layout',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      final geometry = tester.getRect(_view);
      final gesture = await _drag(tester, .16);
      final small = _scale(tester, 3);
      expect(small, inExclusiveRange(.975, 1));
      expect(_opacity(tester, 3), inInclusiveRange(.92, 1));
      expect(_offset(tester, 3).dy, inExclusiveRange(0, 14));
      expect(_scale(tester, 2), 1);
      expect(
        _opacity(tester, 2),
        1,
        reason: 'Outgoing text stays completely opaque',
      );
      final position = tester.widget<PageView>(_view).controller!.page;
      await tester.pump(const Duration(milliseconds: 200));
      expect(_scale(tester, 3), small);
      expect(tester.widget<PageView>(_view).controller!.page, position);
      await gesture.moveBy(Offset(0, -geometry.height * .30));
      await tester.pump();
      expect(_scale(tester, 3), greaterThan(small));
      expect(
        _opacity(tester, 3),
        1,
        reason: 'Fully opaque before becoming primary',
      );
      expect(tester.getRect(_view), geometry);
      expect(book.commits, isEmpty);
      await gesture.moveBy(Offset(0, -geometry.height * .30));
      await tester.pump();
      expect(_scale(tester, 3), 1);
      expect(_offset(tester, 3), Offset.zero);
      expect(
        _gold,
        findsNothing,
        reason: 'Crossing a threshold while held is not a committed turn',
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(book.commits, [3]);
      expect(_scale(tester, 3), 1);
      expect(tester.getRect(_view), geometry);
    },
  );

  testWidgets(
    'gold acknowledges only a completed turn and does not loop or replay on jitter',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 460));
      await tester.pump();
      expect(book.current, 3);
      expect(_gold, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 90));
      expect(_gold, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 220));
      expect(_gold, findsNothing);
      final gesture = await _drag(tester, .04);
      await gesture.moveBy(Offset(0, tester.getSize(_view).height * .04));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(book.current, 3);
      expect(book.commits, [3]);
      expect(_gold, findsNothing);
      book.controller.previous();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 460));
      await tester.pump();
      expect(book.current, 2);
      expect(
        _gold,
        findsOneWidget,
        reason: 'Meaningful revisits can acknowledge once',
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('edge reflection paints pixels only in the empty upper border', (
    tester,
  ) async {
    final book = _Book();
    await book.mount(tester);
    book.controller.next();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 460));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    Future<List<int>> pixels() async => (await tester.runAsync(() async {
      final image =
          await (book.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List().toList();
    }))!;
    final lit = await pixels();
    await tester.pumpAndSettle();
    final calm = await pixels();
    final width = tester.getSize(_view).width.round();
    var borderChanges = 0, interiorChanges = 0;
    for (var i = 0; i < lit.length; i += 4) {
      if ((lit[i] - calm[i]).abs() +
              (lit[i + 1] - calm[i + 1]).abs() +
              (lit[i + 2] - calm[i + 2]).abs() <
          6) {
        continue;
      }
      if (i ~/ 4 ~/ width < 5) {
        borderChanges++;
      } else {
        interiorChanges++;
      }
    }
    expect(borderChanges, greaterThan(20));
    expect(interiorChanges, 0);
  });

  testWidgets(
    'programmatic travel takes 440ms, commits once and never queues repeated input',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(book.current, 2);
      expect(
        tester.widget<PageView>(_view).controller!.page,
        inExclusiveRange(2, 3),
      );
      book.controller.next();
      await tester.pump(const Duration(milliseconds: 240));
      await tester.pumpAndSettle();
      expect(book.commits, [3]);
      expect(book.current, 3);
    },
  );

  testWidgets(
    'backward entrance, fast fling and cancellation retain one-page boundaries',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      final gesture = await tester.startGesture(tester.getCenter(_view));
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump();
      await gesture.moveBy(const Offset(0, 180));
      await tester.pump();
      expect(_offset(tester, 1).dy, lessThan(0));
      expect(_scale(tester, 1), inExclusiveRange(.975, 1));
      await gesture.moveBy(const Offset(0, -180));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(book.commits, isEmpty);
      expect(_gold, findsNothing);
      await tester.fling(_view, const Offset(0, -1800), 12000);
      await tester.pumpAndSettle();
      expect(book.commits, [3]);
      expect(find.text('Surface 3'), findsOneWidget);
      expect(_opacity(tester, 3), 1);
    },
  );

  for (final accessible in [false, true]) {
    testWidgets(
      'reduced motion/accessibility $accessible leaves functional navigation without decoration',
      (tester) async {
        final book = _Book()..reduced = !accessible;
        await book.mount(tester, accessible: accessible);
        final gesture = await _drag(tester, .50);
        for (final index in [2, 3]) {
          expect(_scale(tester, index), 1);
          expect(_opacity(tester, index), 1);
          expect(_offset(tester, index), Offset.zero);
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(book.current, 3);
        expect(_gold, findsNothing);
        book.controller.next();
        await tester.pumpAndSettle();
        expect(book.current, 4);
        expect(_gold, findsNothing);
      },
    );
  }

  testWidgets(
    'disabled turns suspend decoration and do not change position or saved index',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.rebuild(() => book.enabled = false);
      await tester.pump();
      book.controller.next();
      await tester.fling(_view, const Offset(0, -400), 5000);
      await tester.pumpAndSettle();
      expect(book.current, 2);
      expect(_scale(tester, 2), 1);
      expect(_gold, findsNothing);
      book.rebuild(() => book.enabled = true);
      await tester.pump();
      book.controller.next();
      await tester.pumpAndSettle();
      expect(book.current, 3);
    },
  );

  testWidgets(
    'scroll ticks do not rebuild content and disposal detaches commands and ticker',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      final gesture = await _drag(tester, .1);
      final before = Map.of(book.builds);
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, -5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(book.builds, before);
      expect(book.builds.length, lessThanOrEqualTo(3));
      await gesture.up();
      await tester.pumpAndSettle();
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 460));
      await tester.pumpWidget(const SizedBox.shrink());
      book.controller.next();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'backgrounding cancels acknowledgment without replaying or moving the page',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 460));
      await tester.pump();
      expect(_gold, findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.inactive,
      );
      await tester.pump();
      expect(_gold, findsNothing);
      tester.binding.handleAppLifecycleStateChanged(
        ui.AppLifecycleState.resumed,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(book.current, 3);
      expect(_scale(tester, 3), 1);
      expect(_gold, findsNothing);
    },
  );

  testWidgets(
    'taking gesture ownership mid-turn freezes the surface and resumes without a jump',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      final pages = tester.widget<PageView>(_view).controller!;
      final heldPage = pages.page;
      final heldScale = _scale(tester, 3);
      book.rebuild(() => book.enabled = false);
      await tester.pump();
      expect(pages.page, heldPage);
      expect(_scale(tester, 3), heldScale);
      await tester.pump(const Duration(seconds: 1));
      expect(pages.page, heldPage);
      expect(book.current, 2);
      book.rebuild(() => book.enabled = true);
      await tester.pump();
      expect(
        pages.page,
        heldPage,
        reason: 'Releasing ownership must not jump to a page',
      );
      await tester.pumpAndSettle();
      expect(pages.page, 2);
      expect(book.commits, isEmpty);
      book.controller.next();
      await tester.pumpAndSettle();
      expect(book.current, 3);
    },
  );
}
