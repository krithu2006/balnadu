import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/dev/motion_lab/lab_widgets.dart';
import 'package:jain_stories_app/dev/motion_lab/lab_spring.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import '../tool/comic_floating_review_test.dart' show loadFonts;

Widget harness(
  Widget child, {
  bool reduced = false,
  double scale = 1,
  AppColorTheme palette = AppColorTheme.signature,
  bool dark = false,
}) => MaterialApp(
  theme: AppTheme.forLocale(const Locale('en'), palette.palette(dark)),
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      disableAnimations: reduced,
      textScaler: TextScaler.linear(scale),
    ),
    child: Scaffold(
      body: Center(child: SizedBox(width: 350, child: child)),
    ),
  ),
);

void main() {
  setUp(loadFonts);
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  testWidgets(
    'press responds while held, cancels, releases, disabled/loading block',
    (t) async {
      var count = 0;
      Widget button({bool disabled = false, bool loading = false}) => harness(
        SpringGlassButton(
          label: 'Read',
          icon: Icons.book,
          loading: loading,
          onPressed: disabled ? null : () => count++,
        ),
      );
      await t.pumpWidget(button());
      final control = find.byType(InkWell);
      final gesture = await t.startGesture(t.getCenter(control));
      await t.pump(const Duration(milliseconds: 140));
      await t.pump(const Duration(milliseconds: 100));
      final transform = t.widget<Transform>(
        find.ancestor(of: control, matching: find.byType(Transform)).first,
      );
      expect(transform.transform.storage[0], lessThan(1));
      await gesture.cancel();
      await t.pumpAndSettle();
      expect(count, 0);
      for (var i = 0; i < 8; i++) {
        await t.tap(control);
        await t.pump(const Duration(milliseconds: 25));
      }
      await t.pumpAndSettle();
      expect(count, 8);
      await t.pumpWidget(button(disabled: true));
      await t.tap(control);
      expect(count, 8);
      await t.pumpWidget(button(loading: true));
      await t.tap(control);
      expect(count, 8);
      await t.pumpWidget(const SizedBox());
      expect(t.takeException(), isNull);
    },
  );
  for (final reduced in [false, true]) {
    testWidgets(
      'morph reverses, actions, Escape and outside dismissal reduced=$reduced',
      (t) async {
        var action = '';
        await t.pumpWidget(
          harness(
            ExpandingReadingPill(
              compactLabel: 'Read',
              storyLabel: 'Read Story',
              comicLabel: 'Read Comic',
              onAction: (v) => action = v,
            ),
            reduced: reduced,
          ),
        );
        for (var i = 0; i < 5; i++) {
          await t.tap(find.text('Read').last);
          await t.pump(const Duration(milliseconds: 80));
          await t.tapAt(const Offset(10, 10));
          await t.pump(const Duration(milliseconds: 80));
        }
        await t.pumpAndSettle();
        await t.tap(find.text('Read').last);
        await t.pumpAndSettle();
        await t.tap(find.text('Read Comic'));
        await t.pumpAndSettle();
        expect(action, 'Read Comic');
        await t.tap(find.text('Read').last);
        await t.pumpAndSettle();
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
        expect(t.getSize(find.byType(LabGlass).first).width, closeTo(145, 1));
        expect(find.byType(ExpandingReadingPill), findsOneWidget);
        await t.tap(find.text('Read').last);
        await t.pump(const Duration(milliseconds: 30));
        await t.pumpWidget(const SizedBox());
        await t.pump();
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'selector tap, continuous drag, cancel and repeated retarget settle',
    (t) async {
      var selection = 0;
      await t.pumpWidget(
        harness(
          MagneticSelector(
            labels: const ['Stories', 'Comics', 'Favorites'],
            onChanged: (i) => selection = i,
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await t.tap(find.text(i.isEven ? 'Favorites' : 'Stories'));
        await t.pump(const Duration(milliseconds: 20));
      }
      await t.pumpAndSettle();
      expect(selection, 0);
      await t.drag(find.byType(MagneticSelector), const Offset(200, 0));
      await t.pumpAndSettle();
      expect(selection, 2);
      final g = await t.startGesture(
        t.getCenter(find.byType(MagneticSelector)),
      );
      await g.moveBy(const Offset(-50, 0));
      await t.pump();
      await g.cancel();
      await t.pumpAndSettle();
      expect(selection, 2);
      await t.pumpWidget(const SizedBox());
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'all palettes and modes, Kannada Hindi at large text have no overflow',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final palette in AppColorTheme.values) {
        for (final dark in [false, true]) {
          for (final labels in [
            const ['ಕಥೆಗಳು', 'ಕಾಮಿಕ್ಸ್', 'ಮೆಚ್ಚಿನವು'],
            const ['कहानियाँ', 'कॉमिक्स', 'पसंदीदा'],
          ]) {
            await t.pumpWidget(
              harness(
                SingleChildScrollView(
                  child: Column(
                    children: [
                      MagneticSelector(
                        key: UniqueKey(),
                        labels: labels,
                        onChanged: (_) {},
                      ),
                      ExpandingReadingPill(
                        key: UniqueKey(),
                        compactLabel: labels[0],
                        storyLabel: labels[1],
                        comicLabel: labels[2],
                        onAction: (_) {},
                      ),
                    ],
                  ),
                ),
                palette: palette,
                dark: dark,
                scale: 2,
                reduced: true,
              ),
            );
            await t.tap(find.byType(TextButton).last);
            await t.pumpAndSettle();
            expect(
              t.takeException(),
              isNull,
              reason: '${palette.name} $dark $labels',
            );
          }
        }
      }
    },
  );
  testWidgets(
    'spring retarget preserves value and settles with carried velocity',
    (t) async {
      final spring = LabSpring(vsync: t);
      spring.retarget(1, spring: LabSpring.expansion);
      await t.pump();
      await t.pump(const Duration(milliseconds: 70));
      final before = spring.value;
      spring.retarget(0, spring: LabSpring.expansion);
      expect(spring.value, before);
      await t.pumpAndSettle();
      expect(spring.value, closeTo(0, .001));
      spring.dispose();
    },
  );
}
