import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/quiz_journey.dart';

void main() {
  for (final (size, title, scale, reduceMotion) in [
    (const Size(320, 640), 'ಚಿತ್ರಕಥೆಯ ರಸಪ್ರಶ್ನೆ', 1.6, true),
    (const Size(740, 360), 'चित्रकथा प्रश्नोत्तरी', 1.3, false),
  ]) {
    testWidgets('quiz glass overlays a live, tappable viewport at $size', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 28),
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      body: QuizJourneyFrame(
                        title: title,
                        showLanguage: false,
                        scrollUnderHeader: true,
                        action: const Text('Submit'),
                        child: FloatingPageScrollView(
                          controller: controller,
                          underlapOnScroll: true,
                          children: [
                            for (var i = 0; i < 20; i++)
                              SizedBox(height: 72, child: Text('Answer $i')),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open quiz'),
              ),
            ),
          ),
        ),
      );

      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.tap(find.text('Open quiz'));
        await tester.pumpAndSettle();
        final viewport = find.byType(CustomScrollView);
        final back = find.byType(RoundGlassBackButton);
        final backBounds = tester.getRect(back);
        final firstAnswer = find.text('Answer 0');
        expect(backBounds.top, greaterThanOrEqualTo(28));
        expect(tester.getTopLeft(viewport).dy, lessThan(backBounds.top));
        expect(
          tester.getTopLeft(firstAnswer).dy,
          greaterThan(tester.getBottomLeft(find.text(title)).dy),
        );
        final scrollDistance =
            tester.getTopLeft(firstAnswer).dy - backBounds.top - 4;
        controller.jumpTo(scrollDistance);
        await tester.pump();
        expect(tester.getTopLeft(firstAnswer).dy, lessThan(backBounds.bottom));
        expect(tester.getRect(back), backBounds);
        expect(back.hitTestable(), findsOneWidget);
        expect(find.byType(BackdropFilter), findsWidgets);
        expect(find.text('Submit').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.fling(viewport, const Offset(0, -130), 1600);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.text('Open quiz'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
