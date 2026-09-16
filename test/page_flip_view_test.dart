import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

Future<void> mount(
  WidgetTester tester,
  PageFlipView view, {
  bool reduced = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(child: SizedBox(width: 360, height: 600, child: view)),
      ),
    ),
  );
  await tester.runAsync(
    () => ui.FragmentProgram.fromAsset('shaders/page_curl.frag'),
  );
  await tester.pumpAndSettle();
}

const pages = [Text('Page A'), Text('Page B'), Text('Page C')];

void main() {
  testWidgets(
    'partial curl reverses without saving; flick commits once; backward curls',
    (tester) async {
      final changed = <int>[];
      final control = PageFlipViewController();
      await mount(
        tester,
        PageFlipView(
          pages: pages,
          controller: control,
          onPageChanged: changed.add,
        ),
      );
      final rect = tester.getRect(find.byType(PageFlipView));
      final start = Offset(rect.right - 20, rect.center.dy);
      final drag = await tester.startGesture(start);
      await drag.moveBy(const Offset(-30, 0));
      await drag.moveBy(const Offset(-90, 0));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
      expect(changed, isEmpty);
      await drag.moveBy(const Offset(90, 0));
      await tester.pump(const Duration(milliseconds: 150));
      await drag.up();
      await tester.pumpAndSettle();
      expect(changed, isEmpty);
      expect(find.text('Page B'), findsNothing);

      await tester.flingFrom(start, const Offset(-130, 0), 1600);
      await tester.pumpAndSettle();
      expect(changed, [1]);
      control.flipPrevious();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(changed, [1, 0]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'catching a released sheet freezes it and reversal cancels old completion',
    (tester) async {
      final changed = <int>[];
      final control = PageFlipViewController();
      await mount(
        tester,
        PageFlipView(
          pages: pages,
          controller: control,
          onPageChanged: changed.add,
        ),
      );
      control.flipNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(PageFlipView)),
      );
      await tester.pump();
      final frozen = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('page_turn_curl')))
          .painter;
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester
            .widget<CustomPaint>(find.byKey(const ValueKey('page_turn_curl')))
            .painter,
        same(frozen),
      );
      expect(changed, isEmpty);
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(360, 0));
      await tester.pump(const Duration(milliseconds: 150));
      await drag.up();
      await tester.pumpAndSettle();
      expect(changed, isEmpty);
      control.flipNext();
      await tester.pumpAndSettle();
      expect(changed, [1]);
    },
  );

  testWidgets(
    'cancelled curl keeps live scroll state and interactive content',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      var taps = 0;
      await mount(
        tester,
        PageFlipView(
          pages: [
            ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 650),
                TextButton(
                  onPressed: () => taps++,
                  child: const Text('Live glossary'),
                ),
                const SizedBox(height: 650),
              ],
            ),
            const Text('Next'),
          ],
        ),
      );
      scroll.jumpTo(600);
      await tester.pump();
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(PageFlipView)),
      );
      await drag.moveBy(const Offset(-30, 0));
      await drag.moveBy(const Offset(-60, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await drag.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, 600);
      await tester.tap(find.text('Live glossary'));
      expect(taps, 1);
    },
  );

  testWidgets(
    'content replacement cancels snapshots; disposal detaches external handle',
    (tester) async {
      final changed = <int>[];
      final control = PageFlipViewController();
      await mount(
        tester,
        PageFlipView(
          pages: pages,
          controller: control,
          onPageChanged: changed.add,
        ),
      );
      control.flipNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await mount(
        tester,
        PageFlipView(
          pages: const [Text('Translated A'), Text('Translated B')],
          controller: control,
          onPageChanged: changed.add,
        ),
      );
      expect(changed, isEmpty);
      expect(find.text('Translated A'), findsOneWidget);
      expect(find.byKey(const ValueKey('page_turn_curl')), findsNothing);
      control.flipNext();
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      control.flipNext();
      await tester.pumpAndSettle();
      expect(changed, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reduced motion and disabled swipe preserve buttons and end callback',
    (tester) async {
      final changed = <int>[];
      var finished = 0;
      final control = PageFlipViewController();
      await mount(
        tester,
        PageFlipView(
          pages: pages,
          controller: control,
          initialPage: 1,
          gesturesEnabled: false,
          onPageChanged: changed.add,
          onPastLastPage: () => finished++,
        ),
        reduced: true,
      );
      await tester.fling(
        find.byType(PageFlipView),
        const Offset(-200, 0),
        1600,
      );
      await tester.pumpAndSettle();
      expect(changed, isEmpty);
      control.flipNext();
      await tester.pump();
      expect(changed, [2]);
      expect(find.byKey(const ValueKey('page_turn_curl')), findsNothing);
      control.flipNext();
      expect(finished, 1);
    },
  );
}
