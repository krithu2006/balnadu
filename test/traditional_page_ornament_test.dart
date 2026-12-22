import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/traditional_page_ornament.dart';

void main() {
  testWidgets('ornament is correctly tinted and bounded in each layout', (
    tester,
  ) async {
    final colors = ColorScheme.fromSeed(seedColor: Colors.teal);
    for (final size in [const Size(320, 640), const Size(1024, 720)]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      for (final variant in TraditionalOrnament.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(colorScheme: colors),
            home: TraditionalPageOrnament(variant),
          ),
        );
        final imageFinder = find.byType(Image);
        final image = tester.widget<Image>(imageFinder);
        final provider = image.image as ResizeImage;
        final asset = provider.imageProvider as AssetImage;
        expect(asset.assetName, endsWith('/${variant.asset}.webp'));
        final ink = Color.lerp(colors.tertiary, colors.onSurface, .5)!;
        expect(image.color, ink.withValues(alpha: variant.opacity));
        expect(image.excludeFromSemantics, isTrue);
        expect(imageFinder.hitTestable(), findsNothing);
        expect(tester.getSize(imageFinder).longestSide, lessThanOrEqualTo(350));
        await tester.runAsync(() => rootBundle.load(asset.assetName));
        expect(tester.takeException(), isNull);
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
