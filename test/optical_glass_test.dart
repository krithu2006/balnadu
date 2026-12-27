import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/glass.dart';

void main() {
  testWidgets(
    'bounded lenses retain size, hit targets and one fallback sample',
    (t) async {
      for (final variant in Lens.values) {
        var tapped = false;
        await t.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 180,
                height: 58,
                child: OpticalGlass(
                  lens: variant,
                  radius: BorderRadius.circular(24),
                  displaceEdge: false,
                  child: TextButton(
                    onPressed: () => tapped = true,
                    child: const Text('Read'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(t.getSize(find.byType(OpticalGlass)), const Size(180, 58));
        expect(
          find.byType(BackdropFilter),
          variant.blur == 0 ? findsNothing : findsOneWidget,
        );
        await t.tap(find.text('Read'));
        expect(tapped, isTrue);
        await t.pumpAndSettle();
      }
    },
  );
  testWidgets('high contrast suppresses displacement and protects text', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: const GlassSurface(lens: Lens.navigation, child: Text('Read')),
        ),
      ),
    );
    final fill = t.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(OpticalGlass),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(fill.color.a, closeTo(.82, .01));
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
