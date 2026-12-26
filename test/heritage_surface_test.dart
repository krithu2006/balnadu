import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/heritage_surface.dart';

void main() {
  testWidgets('heritage art is responsive and leaves interaction accessible', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in [
      const Size(320, 640),
      const Size(740, 360),
      const Size(1024, 720),
    ]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      for (final page in HeritagePage.values) {
        for (final painting in AppColorTheme.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    HeritageSurface(
                      page: page,
                      palette: painting.palette(false),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () {},
                        child: const Text('Open'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          final finder = find.byType(VectorGraphic);
          expect(finder, findsOneWidget);
          final graphic = tester.widget<VectorGraphic>(finder);
          final wide = size.longestSide / size.shortestSide < 1.5;
          final prefix = page == HeritagePage.standard
              ? ''
              : '${page.name}-${wide ? "wide-" : ""}';
          expect(
            (graphic.loader as AssetBytesLoader).assetName,
            'assets/heritage/$prefix${painting.name}.svg',
          );
          expect(graphic.fit, BoxFit.cover);
          expect(
            tester.widget<VectorGraphic>(finder).excludeFromSemantics,
            isTrue,
          );
          expect(find.byType(Image), findsNothing);
          expect(find.text('Open').hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
