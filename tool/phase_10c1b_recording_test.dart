import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/butterfly_trail/screen.dart';
import '../test/color_theme_test.dart' show initialize;
import '../test/adventure/phase10b_pilot_test.dart' show waitImages;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart' show mount, snap;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);
  for (final reduced in [false, true]) {
    testWidgets('record traversal, reduced motion=$reduced', (tester) async {
      final boundary = GlobalKey();
      await initialize();
      await mount(
        tester,
        boundary,
        const ButterflyTrailScreen(),
        reduced: reduced,
        accessibleNavigation: reduced,
      );
      var number = 0;
      Future<void> take([String? action, int length = 10]) async {
        if (action != null) {
          final target = find.byKey(ValueKey('trail-$action'));
          expect(target.hitTestable(), findsOneWidget);
          await tester.tap(target);
          await tester.pump();
        }
        for (var i = 0; i < length; i++) {
          await tester.pump(const Duration(milliseconds: 83));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          final n = (number++).toString().padLeft(4, '0');
          await snap(tester, boundary, 'take-$reduced/$n');
        }
      }

      await waitImages(tester);
      await take(null, 20);
      await take('butterfly');
      await take('latch', 17);
      await take('observe', 12);
      await take('next', 15);
      await take('root');
      await take('screen', 15);
      await take('latch', 17);
      await take('next', 13);
      await take('rabbit');
      await take('skip', 16);
      await take('replay');
      await take('latch', 14);
      await take('next', 12);
      await take('stream');
      if (reduced) {
        await take('slider', 17);
      } else {
        final slider = find.byKey(const ValueKey('trail-slider'));
        final gesture = await tester.startGesture(tester.getCenter(slider));
        for (var i = 0; i < 5; i++) {
          await gesture.moveBy(const Offset(23, 0));
          await take(null, 1);
        }
        await gesture.up();
        await take(null, 17);
      }
      await take('next', 13);
      await take('skip', 17);
      await take('album');
      await take('study-rabbit', 20);
      expect(tester.takeException(), isNull);
    });
  }
}
