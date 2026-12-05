import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

void main() {
  test(
    'caption colors keep contrast over an ornament with a dense glass fill',
    () {
      for (final theme in AppColorTheme.values) {
        for (final dark in [false, true]) {
          final colors = theme.palette(dark);
          for (final ground in [
            colors.cream,
            colors.creamWarm,
            colors.creamTint,
          ]) {
            final ornament = Color.alphaBlend(
              colors.saffronText.withValues(alpha: dark ? .12 : .13),
              ground,
            );
            final surface = Color.alphaBlend(
              colors.creamCard.withValues(alpha: dark ? .88 : .80),
              ornament,
            );
            for (final text in [colors.ink, colors.inkSoft]) {
              final luminances = [
                surface.computeLuminance(),
                text.computeLuminance(),
              ]..sort();
              expect(
                (luminances.last + .05) / (luminances.first + .05),
                greaterThanOrEqualTo(4.5),
                reason: '${theme.name}, dark: $dark',
              );
            }
          }
        }
      }
    },
  );

  testWidgets('ornament leaves foreground input and semantics available', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var accepted = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Center(
                child: TextButton(
                  onPressed: () => accepted++,
                  child: const Text('Open reading'),
                ),
              ),
              const Positioned.fill(child: GlassLotusOrnament()),
            ],
          ),
        ),
      ),
    );
    final ornament = find.byType(GlassLotusOrnament);
    expect(
      find.descendant(of: ornament, matching: find.byType(CustomPaint)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ornament, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Open reading'), findsOneWidget);
    semantics.dispose();
    await tester.tap(find.text('Open reading'));
    expect(accepted, 1);
  });

  for (final accessible in [false, true]) {
    testWidgets(
      'spring stays static with ${accessible ? 'accessibleNavigation' : 'disableAnimations'}',
      (tester) async {
        var accepted = 0;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: !accessible,
                accessibleNavigation: accessible,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Center(
                child: SpringPressFeedback.builder(
                  builder: (context, states) => TextButton(
                    statesController: states,
                    onPressed: () => accepted++,
                    child: const Text('Read'),
                  ),
                ),
              ),
            ),
          ),
        );
        final scale = find
            .descendant(
              of: find.byType(SpringPressFeedback),
              matching: find.byType(Transform),
            )
            .first;
        final press = await tester.startGesture(
          tester.getCenter(find.text('Read')),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.widget<Transform>(scale).transform.storage[0], 1);
        await press.up();
        await tester.pumpAndSettle();
        expect(accepted, 1);
      },
    );
  }
}
