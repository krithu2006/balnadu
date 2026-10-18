import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

class _Book {
  final controller = VerticalFlowController();
  final commits = <int>[];
  final builds = <int, int>{};
  final boundary = GlobalKey();
  int current = 2, finished = 0;
  bool reduced = false, enabled = true;
  Size viewport = const Size(800, 600);
  Color accent = const Color(0xFFD59D30);
  late StateSetter rebuild;

  static Color color(int index) => const [
    Color(0xFF3DA77B),
    Color(0xFFD95F50),
    Color(0xFF386DB6),
  ][index % 3];

  Future<void> mount(WidgetTester tester, {bool accessible = false}) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          rebuild = setState;
          return MaterialApp(
            theme: ThemeData(colorScheme: ColorScheme.light(secondary: accent)),
            home: Builder(
              builder: (context) => MediaQuery(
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
                        key: ValueKey('surface_$index'),
                        color: color(index),
                        child: Center(child: Text('Surface $index')),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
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
final _view = find.byType(ManuscriptPageView);
PageController _pages(WidgetTester tester) =>
    tester.widget<ManuscriptPageView>(_view).controller;
Rect _surface(WidgetTester tester, int index) =>
    tester.getRect(find.byKey(ValueKey('surface_$index')));

Future<TestGesture> _drag(WidgetTester tester, double fraction) async {
  final gesture = await tester.startGesture(tester.getCenter(_view));
  await gesture.moveBy(Offset(0, fraction.isNegative ? 24 : -24));
  await tester.pump();
  await _moveTo(tester, gesture, fraction);
  return gesture;
}

// Correct from the actual PageController position after touch slop. The pointer,
// Scrollable recognizer and production physics still perform every movement.
Future<void> _moveTo(
  WidgetTester tester,
  TestGesture gesture,
  double fraction,
) async {
  final target = 2 + fraction;
  await gesture.moveBy(
    Offset(0, (_pages(tester).page! - target) * tester.getSize(_view).height),
  );
  await tester.pump();
  expect(_pages(tester).page, closeTo(target, .00001));
}

Future<List<int>> _pixels(WidgetTester tester, _Book book) async =>
    (await tester.runAsync(() async {
      final image =
          await (book.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List().toList();
    }))!;

void main() {
  testWidgets('initial and restored pages retain settled geometry and pixels', (
    tester,
  ) async {
    final book = _Book();
    await book.mount(tester);
    final geometry = tester.getRect(_view);
    expect(_surface(tester, 2), geometry);
    expect(_scale(tester, 2), 1);
    expect(_opacity(tester, 2), 1);
    expect(_offset(tester, 2), Offset.zero);
    expect(_gold, findsNothing);
    book.rebuild(() => book.current = 5);
    await tester.pump();
    expect(_surface(tester, 5), geometry);
    expect(_scale(tester, 5), 1);
    expect(_opacity(tester, 5), 1);
    expect(_gold, findsNothing);
    expect(book.commits, isEmpty);
    final restored = await _pixels(tester, book);
    book.controller.next();
    await tester.pumpAndSettle();
    book.controller.previous();
    await tester.pumpAndSettle();
    expect(await _pixels(tester, book), restored);
  });

  for (final size in [const Size(800, 600), const Size(430, 900)]) {
    testWidgets(
      'held pointer controls layered depth through 10 25 50 75 and 100 percent at $size',
      (tester) async {
        final book = _Book()..viewport = size;
        await book.mount(tester);
        final viewport = tester.getRect(_view);
        final gesture = await _drag(tester, .1);
        var previousScale = 0.0;
        for (final t in [.1, .25, .5, .75]) {
          await _moveTo(tester, gesture, t);
          final incoming = _surface(tester, 3);
          final outgoing = _surface(tester, 2);
          expect(_scale(tester, 3), inExclusiveRange(.93, 1));
          expect(_scale(tester, 3), greaterThanOrEqualTo(previousScale));
          previousScale = _scale(tester, 3);
          expect(_scale(tester, 2), inExclusiveRange(.975, 1));
          expect(_offset(tester, 3).dy, inInclusiveRange(0, 48));
          expect(_opacity(tester, 2), 1);
          expect(_opacity(tester, 3), 1);
          expect(_gold, findsOneWidget);
          expect(
            outgoing.center.dy,
            closeTo(viewport.center.dy, 10),
            reason: 'Outgoing sheet remains beneath the arriving page',
          );
          expect(incoming.overlaps(outgoing), isTrue);
          expect(incoming.top, greaterThan(outgoing.top));
          expect(incoming.top, lessThan(viewport.bottom));
          final position = _pages(tester).page;
          final held = incoming;
          await tester.pump(const Duration(milliseconds: 200));
          expect(_pages(tester).page, position);
          expect(_surface(tester, 3), held);
          expect(book.commits, isEmpty);
        }
        await _moveTo(tester, gesture, 1);
        expect(_scale(tester, 3), 1);
        expect(_offset(tester, 3), Offset.zero);
        expect(_surface(tester, 3), viewport);
        expect(_gold, findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(book.commits, [3]);
        expect(_surface(tester, 3), viewport);
      },
    );
  }

  for (final fraction in [.25, -.25]) {
    testWidgets(
      'accent paints real theme-colored pixels on the moving leading edge at $fraction',
      (tester) async {
        final book = _Book();
        await book.mount(tester);
        final gesture = await _drag(tester, fraction);
        final incoming = fraction > 0 ? 3 : 1;
        final rect = _surface(tester, incoming);
        final leading = fraction > 0 ? rect.top : rect.bottom;
        final gold = await _pixels(tester, book);
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          await _pixels(tester, book),
          gold,
          reason: 'A held finger freezes the reflection as well as the sheet',
        );
        book.rebuild(() => book.accent = const Color(0xFF00D9F5));
        await tester.pumpAndSettle();
        expect(_pages(tester).page, closeTo(2 + fraction, .00001));
        expect(_surface(tester, incoming), rect);
        final cyan = await _pixels(tester, book);
        final width = tester.getSize(_view).width.round();
        var edgeChanges = 0, interiorChanges = 0;
        for (var i = 0; i < gold.length; i += 4) {
          final delta =
              (gold[i] - cyan[i]).abs() +
              (gold[i + 1] - cyan[i + 1]).abs() +
              (gold[i + 2] - cyan[i + 2]).abs();
          if (delta < 12) continue;
          final y = i ~/ 4 ~/ width;
          if ((y - leading).abs() <= 5) {
            edgeChanges++;
          } else {
            interiorChanges++;
          }
        }
        expect(edgeChanges, greaterThan(200));
        expect(interiorChanges, 0);
        expect(book.commits, isEmpty);
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(_gold, findsNothing);
      },
    );
  }

  testWidgets(
    'rendered reflection advances along the edge with pointer travel',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      final gesture = await _drag(tester, .25);
      Future<double> reflectionCenter() async {
        final rect = _surface(tester, 3);
        book.rebuild(() => book.accent = const Color(0xFFD59D30));
        await tester.pumpAndSettle();
        final gold = await _pixels(tester, book);
        book.rebuild(() => book.accent = const Color(0xFF00D9F5));
        await tester.pumpAndSettle();
        final cyan = await _pixels(tester, book);
        final width = tester.getSize(_view).width.round();
        var weight = 0.0, weightedX = 0.0;
        for (var i = 0; i < gold.length; i += 4) {
          final delta =
              (gold[i] - cyan[i]).abs() +
              (gold[i + 1] - cyan[i + 1]).abs() +
              (gold[i + 2] - cyan[i + 2]).abs();
          if (delta < 12) continue;
          final x = i ~/ 4 % width;
          weight += delta;
          weightedX += delta * (x - rect.left) / rect.width;
        }
        expect(weight, greaterThan(1000));
        return weightedX / weight;
      }

      final earlier = await reflectionCenter();
      await _moveTo(tester, gesture, .65);
      final later = await reflectionCenter();
      expect(later - earlier, greaterThan(.06));
      expect(book.commits, isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_gold, findsNothing);
    },
  );

  testWidgets(
    'programmatic travel takes 500ms commits once and never queues repeated input',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(book.current, 2);
      expect(_pages(tester).page, inExclusiveRange(2.35, 2.65));
      expect(_gold, findsOneWidget);
      book.controller.next();
      await tester.pump(const Duration(milliseconds: 230));
      expect(book.current, 2);
      expect(_pages(tester).page, lessThan(3));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(book.commits, [3]);
      expect(book.current, 3);
      expect(_gold, findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(book.commits, [3]);
    },
  );

  testWidgets(
    'backward entrance reverses with the finger and cancellation preserves saved page',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      final gesture = await _drag(tester, -.35);
      final farther = _surface(tester, 1);
      expect(_offset(tester, 1).dy, lessThan(0));
      expect(_scale(tester, 1), inExclusiveRange(.93, 1));
      expect(farther.overlaps(_surface(tester, 2)), isTrue);
      await _moveTo(tester, gesture, -.15);
      expect(_surface(tester, 1).bottom, lessThan(farther.bottom));
      await _moveTo(tester, gesture, 0);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(book.commits, isEmpty);
      expect(_gold, findsNothing);
      expect(_surface(tester, 2), tester.getRect(_view));
      await tester.fling(_view, const Offset(0, -1800), 12000);
      await tester.pumpAndSettle();
      expect(book.commits, [3]);
      expect(_opacity(tester, 3), 1);
    },
  );

  for (final accessible in [false, true]) {
    testWidgets(
      'reduced motion/accessibility $accessible retains calm functional navigation',
      (tester) async {
        final book = _Book()..reduced = !accessible;
        await book.mount(tester, accessible: accessible);
        final gesture = await _drag(tester, .5);
        for (final index in [2, 3]) {
          expect(_scale(tester, index), 1);
          expect(_opacity(tester, index), 1);
          expect(_offset(tester, index), Offset.zero);
        }
        expect(_gold, findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(book.current, 3);
        book.controller.next();
        await tester.pumpAndSettle();
        expect(book.current, 4);
        expect(_gold, findsNothing);
      },
    );
  }

  testWidgets('disabled turns suspend decoration and preserve saved position', (
    tester,
  ) async {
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
  });

  testWidgets('scroll ticks cache content and disposal detaches commands', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpWidget(const SizedBox.shrink());
    book.controller.next();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('settled pages never replay decoration after lifecycle changes', (
    tester,
  ) async {
    final book = _Book();
    await book.mount(tester);
    book.controller.next();
    await tester.pumpAndSettle();
    final settled = await _pixels(tester, book);
    tester.binding.handleAppLifecycleStateChanged(
      ui.AppLifecycleState.inactive,
    );
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(ui.AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(book.current, 3);
    expect(_scale(tester, 3), 1);
    expect(_gold, findsNothing);
    expect(await _pixels(tester, book), settled);
  });

  testWidgets(
    'mid-turn ownership freezes the exact layered surface and resumes without a jump',
    (tester) async {
      final book = _Book();
      await book.mount(tester);
      book.controller.next();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      final pages = _pages(tester);
      final heldPage = pages.page;
      final heldScale = _scale(tester, 3);
      final heldRect = _surface(tester, 3);
      book.rebuild(() => book.enabled = false);
      await tester.pump();
      expect(pages.page, heldPage);
      expect(_scale(tester, 3), heldScale);
      expect(_surface(tester, 3), heldRect);
      expect(_gold, findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(pages.page, heldPage);
      expect(book.current, 2);
      book.rebuild(() => book.enabled = true);
      await tester.pump();
      expect(pages.page, heldPage);
      expect(_surface(tester, 3), heldRect);
      await tester.pumpAndSettle();
      expect(pages.page, 2);
      expect(book.commits, isEmpty);
      book.controller.next();
      await tester.pumpAndSettle();
      expect(book.current, 3);
    },
  );
}
