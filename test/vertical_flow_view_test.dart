import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';

void main() {
  testWidgets('long prose scrolls before an edge swipe turns the page', (
    tester,
  ) async {
    final controller = VerticalFlowController();
    final commits = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: VerticalFlowView(
          controller: controller,
          currentPage: 0,
          itemCount: 3,
          onPageChanged: commits.add,
          onPastLastPage: () {},
          itemBuilder: (_, index) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: SizedBox(height: 1400, child: Text('Long page $index')),
          ),
        ),
      ),
    );
    final content = find.byType(SingleChildScrollView).first;
    await tester.drag(content, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(commits, isEmpty);
    await tester.drag(content, const Offset(0, -1100));
    await tester.pumpAndSettle();
    expect(commits, [1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resume, lazy pages, commit only on settle, cancellation and bounds',
    (tester) async {
      final controller = VerticalFlowController();
      final commits = <int>[];
      final built = <int>{};
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: VerticalFlowView(
            controller: controller,
            currentPage: 3,
            itemCount: 20,
            onPageChanged: commits.add,
            onPastLastPage: () => finished++,
            itemBuilder: (_, index) {
              built.add(index);
              return ColoredBox(
                color: Colors.amber,
                child: Center(child: Text('Page $index')),
              );
            },
          ),
        ),
      );
      expect(find.text('Page 3'), findsOneWidget);
      expect(built.length, lessThan(4));
      final view = find.byType(ManuscriptPageView);
      final gesture = await tester.startGesture(tester.getCenter(view));
      await gesture.moveBy(const Offset(0, -380));
      await tester.pump();
      expect(commits, isEmpty);
      await gesture.moveBy(const Offset(0, 350));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(commits, isEmpty);
      await tester.fling(view, const Offset(0, -1800), 12000);
      await tester.pumpAndSettle();
      expect(commits, [4]);
      await tester.fling(view, const Offset(0, 1800), 12000);
      await tester.pumpAndSettle();
      expect(commits, [4, 3]);
      controller.next();
      controller.next(); // Repeated commands during settling are ignored.
      await tester.pumpAndSettle();
      expect(commits, [4, 3, 4]);
      expect(finished, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('edges, completion, disabled navigation and reduced motion', (
    tester,
  ) async {
    final controller = VerticalFlowController();
    var current = 0;
    var finished = 0;
    var enabled = true;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: VerticalFlowView(
                controller: controller,
                currentPage: current,
                itemCount: 2,
                turnsEnabled: enabled,
                onPageChanged: (index) => setState(() => current = index),
                onPastLastPage: () => finished++,
                itemBuilder: (_, index) =>
                    ColoredBox(color: Colors.blue, child: Text('$index')),
              ),
            );
          },
        ),
      ),
    );
    final view = find.byType(ManuscriptPageView);
    await tester.fling(view, const Offset(0, 900), 5000);
    await tester.pumpAndSettle();
    expect(current, 0);
    rebuild(() => enabled = false);
    await tester.pump();
    controller.next();
    await tester.fling(view, const Offset(0, -900), 5000);
    await tester.pumpAndSettle();
    expect(current, 0);
    rebuild(() => enabled = true);
    await tester.pump();
    await tester.fling(view, const Offset(0, -900), 5000);
    await tester.pumpAndSettle();
    expect(current, 1);
    await tester.fling(view, const Offset(0, -900), 5000);
    await tester.pumpAndSettle();
    expect(current, 1);
    controller.next();
    expect(finished, 2);
    expect(tester.takeException(), isNull);
  });
}
