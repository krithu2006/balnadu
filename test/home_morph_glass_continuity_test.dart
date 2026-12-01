import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';

import 'color_theme_test.dart' show initialize;

final _trigger = find.byKey(const ValueKey('home_utility_menu_button'));
final _glass = find.byKey(const ValueKey('home_utility_menu'));

void _expectRect(Rect actual, Rect expected) {
  for (final pair in [
    (actual.left, expected.left),
    (actual.top, expected.top),
    (actual.width, expected.width),
    (actual.height, expected.height),
  ]) {
    expect(pair.$1, closeTo(pair.$2, .0000001));
  }
}

void main() {
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    testWidgets(
      'coherent ${dark ? "dark" : "light"} material follows the same morph both ways',
      (t) async {
        final theme = await initialize();
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        await t.pumpWidget(
          GetMaterialApp(theme: theme.themeData, home: HomeScreen()),
        );
        await t.pumpAndSettle();
        final trigger = t.getRect(_trigger);
        final compactAlpha = dark ? .18 : .12;
        final expandedAlpha = dark ? .34 : .38;
        await t.tap(_trigger);
        await t.pump();
        final route =
            ModalRoute.of(t.element(_glass))! as HomeUtilityMenuRoute<dynamic>;
        expect(t.widget<GlassSurface>(_glass).fill!.a, compactAlpha);
        expect(t.widget<GlassSurface>(_glass).boxShadow, isEmpty);
        for (var i = 0; i < 120 && route.progress.value < .75; i++) {
          await t.pump(const Duration(milliseconds: 2));
          final p = route.progress.value.clamp(0.0, 1.0);
          final surface = t.widget<GlassSurface>(_glass);
          final tintProgress = const Cubic(.23, 1, .32, 1).transform(p);
          expect(
            surface.fill!.a,
            closeTo(
              compactAlpha + (expandedAlpha - compactAlpha) * tintProgress,
              .00001,
            ),
          );
          expect(_trigger.hitTestable(), findsOneWidget);
          expect(t.getRect(_trigger), trigger);
          expect(surface.fill!.a, lessThanOrEqualTo(dark ? .86 : .88));
          _expectRect(
            t.getRect(_glass),
            Rect.lerp(trigger, route.expandedRect, p)!,
          );
          expect(surface.blurSigma, closeTo(16 - 6 * p, .00001));
        }
        await t.pumpAndSettle();
        expect(t.widget<GlassSurface>(_glass).fill!.a, expandedAlpha);
        final expanded = t.getRect(_glass);
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pump();
        for (var i = 0; i < 200 && route.progress.value > .15; i++) {
          await t.pump(const Duration(milliseconds: 2));
          final p = route.progress.value.clamp(0.0, 1.0);
          final surface = t.widget<GlassSurface>(_glass);
          final tintProgress = const Cubic(.23, 1, .32, 1).transform(p);
          expect(
            surface.fill!.a,
            closeTo(
              compactAlpha + (expandedAlpha - compactAlpha) * tintProgress,
              .00001,
            ),
          );
          expect(_trigger.hitTestable(), findsOneWidget);
          expect(t.getRect(_trigger), trigger);
          _expectRect(t.getRect(_glass), Rect.lerp(trigger, expanded, p)!);
          expect(surface.borderRadius.topLeft.x, closeTo(25 + 3 * p, .00001));
        }
        await t.pumpAndSettle();
        expect(_glass, findsNothing);
        expect(t.getRect(_trigger), trigger);
        expect(t.takeException(), isNull);
      },
    );
  }
}
