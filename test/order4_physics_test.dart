import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/search_lens.dart';
import 'package:jain_stories_app/widgets/optical_glass.dart';
import 'package:jain_stories_app/widgets/glass_gesture.dart';
import 'search_spring_step3_test.dart' show mount, key;
import 'color_theme_test.dart' show initialize;
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);
  testWidgets('Search grid shares both axes across widths and text wrapping', (
    t,
  ) async {
    await initialize();
    await mount(t);
    for (final width in [320, 390, 600, 820, 1024]) {
      t.view.physicalSize = Size(width.toDouble(), 1100);
      await t.pumpAndSettle();
      final cells = [
        for (final id in ['view_all', 'values', 'unread', 'reading'])
          t.getRect(key('discover_$id')),
      ];
      expect(cells.map((c) => c.size).toSet(), hasLength(1));
      expect(cells.first.top, cells[1].top);
      expect(cells.first.left, cells[2].left);
      expect(
        cells[1].left - cells.first.right,
        closeTo(cells[2].top - cells.first.bottom, .01),
      );
      expect(cells.first.height, greaterThanOrEqualTo(cells.first.width));
    }
  });
  testWidgets(
    'One live filter and editor throughout contact, hold, reversal, interruption and cancel',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 280,
                height: 50,
                child: SearchLens(lens: Lens.search, child: TextField()),
              ),
            ),
          ),
        ),
      );
      final filter = find.byType(BackdropFilter);
      final element = t.element(filter);
      final editor = t.element(find.byType(EditableText));
      final bounds = t.getRect(find.byType(EditableText));
      final glass = find.byType(OpticalGlass);
      final material = t.element(glass);
      double check() {
        expect(t.element(filter), same(element));
        expect(t.element(glass), same(material));
        expect(t.widget<OpticalGlass>(glass).lens, Lens.search);
        expect(t.element(find.byType(EditableText)), same(editor));
        expect(t.getRect(find.byType(EditableText)), bounds);
        return t
            .widget<Transform>(
              find
                  .descendant(
                    of: find.byType(SearchLens),
                    matching: find.byType(Transform),
                  )
                  .first,
            )
            .transform
            .storage[12];
      }

      final g = await t.startGesture(bounds.center);
      await t.pump();
      check();
      await g.moveBy(
        const Offset(30, 0),
        timeStamp: const Duration(milliseconds: 30),
      );
      await t.pump();
      final right = check();
      expect(right, greaterThan(0));
      await t.pump(const Duration(milliseconds: 600));
      expect(check(), right);
      await g.moveBy(
        const Offset(-64, 0),
        timeStamp: const Duration(milliseconds: 670),
      );
      await t.pump();
      expect(check(), lessThan(0));
      await g.up(timeStamp: const Duration(milliseconds: 675));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      final moving = check();
      final next = await t.startGesture(bounds.center);
      await t.pump();
      expect(check(), closeTo(moving, .001));
      await next.cancel();
      await t.pumpAndSettle();
      expect(check(), 0);
    },
  );
  testWidgets('Measured signed release energy and settling vary with input', (
    t,
  ) async {
    final motion = GlassGesture(const TestVSync());
    addTearDown(motion.dispose);
    Future<double> measure(int ms, int pause, {bool cancel = false}) async {
      const size = Size(280, 48);
      motion.sample(const PointerDownEvent(), size);
      for (int i = 1; i <= 6; i++) {
        motion.sample(
          PointerMoveEvent(
            position: Offset(i * 6, 0),
            timeStamp: Duration(milliseconds: i * ms),
          ),
          size,
        );
      }
      final held = motion.x.value;
      motion.release(
        cancel
            ? const PointerCancelEvent()
            : PointerUpEvent(timeStamp: Duration(milliseconds: 6 * ms + pause)),
      );
      expect(motion.x.value, held);
      await t.pump();
      var peak = held, low = held;
      int elapsed = 0;
      while (motion.x.isAnimating && elapsed < 1500) {
        await t.pump(const Duration(milliseconds: 8));
        elapsed += 8;
        if (motion.x.value > peak) peak = motion.x.value;
        if (motion.x.value < low) low = motion.x.value;
      }
      debugPrint(
        'TRACE step=${ms}ms pause=$pause cancel=$cancel distance=${motion.distance} velocity=${motion.velocity.dx} release=${motion.releaseVelocity.dx} strain=$held peak=$peak rebound=$low settled=${elapsed}ms',
      );
      expect(motion.x.value, 0);
      expect(peak, lessThan(1.6));
      if (cancel || pause > 500) {
        expect(motion.releaseVelocity.distance, lessThan(.1));
      }
      return peak;
    }

    final slow = await measure(80, 5);
    final medium = await measure(20, 5);
    final fast = await measure(5, 5);
    expect(slow, lessThan(medium));
    expect(medium, lessThan(fast));
    await measure(5, 800);
    await measure(5, 0, cancel: true);
  });
}
