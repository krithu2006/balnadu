import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      for (final painting in HeritagePainting.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  HeritageSurface(painting),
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

        final finder = find.byType(Image);
        final image = tester.widget<Image>(finder);
        final provider = image.image as ResizeImage;
        final asset = provider.imageProvider as AssetImage;
        expect(asset.assetName, endsWith('/${painting.file}.webp'));
        expect(provider.width, lessThanOrEqualTo(720));
        expect(image.color, isNull);
        expect(image.excludeFromSemantics, isTrue);
        expect(finder.hitTestable(), findsNothing);
        expect(find.text('Open').hitTestable(), findsOneWidget);
        if (painting == HeritagePainting.inbox) {
          expect(image.fit, BoxFit.contain);
          expect(tester.getSize(finder).width, lessThanOrEqualTo(240));
        } else {
          expect(image.fit, BoxFit.cover);
          expect(tester.getSize(finder), size);
        }
        await tester.runAsync(() => rootBundle.load(asset.assetName));
        expect(tester.takeException(), isNull);
      }
    }
  });
}
