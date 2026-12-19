import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jain_stories_app/features/adventure/butterfly_trail/screen.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/adventure/butterfly_trail_test.dart'
    show
        advance,
        press,
        prototypeExpected,
        revealMapControl,
        revealShared,
        target;
import '../test/color_theme_test.dart' show initialize;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  testWidgets('the real Play destination supports both routes and replay', (
    tester,
  ) async {
    final frames = <FrameTiming>[];
    final binding = WidgetsBinding.instance;
    binding.addTimingsCallback(frames.addAll);
    addTearDown(() => binding.removeTimingsCallback(frames.addAll));
    // The local profile fixture bypasses account startup. The production Home
    // route, artwork, gestures and rendering run on the test device.
    final theme = await initialize();
    const locale = Locale('en');
    Get.locale = locale;
    await tester.pumpWidget(
      GetMaterialApp(
        home: HomeScreen(),
        locale: locale,
        translations: AppTranslations(),
        theme: AppTheme.forLocale(locale, theme.activePalette),
      ),
    );
    await advance(tester);

    await press(tester, 'mode_play');
    await revealMapControl(tester, 'label_symbols');
    await press(tester, 'label_symbols');
    expect(find.byType(ButterflyTrailScreen), findsOneWidget);
    expect(find.byType(LanchhanaForestScreen), findsNothing);
    await press(tester, 'trail-follow');
    await revealShared(tester);
    await press(tester, 'trail-root');
    expect(target('trail-latch'), findsNothing);
    await press(tester, 'trail-screen');
    await press(tester, 'trail-latch');
    expect(find.text('Squirrel'), findsWidgets);
    await press(tester, 'trail-next');
    await press(tester, 'trail-skip');
    expect(find.text('Trail complete'), findsWidgets);
    expect(find.textContaining('Stream bend'), findsWidgets);

    if (banyanFixtureReview) {
      await press(tester, 'trail-fixture-grove');
      for (var i = 0; i < 4; i++) {
        await press(tester, 'grove-station-$i');
        await press(tester, 'grove-reveal');
        await press(tester, 'grove-return');
      }
      await press(tester, 'grove-match');
      await press(tester, 'grove-name-fixture_a');
      await press(tester, 'grove-picture-fixture_b');
      expect(find.text('Try again'), findsOneWidget);
      await press(tester, 'grove-picture-fixture_a');
      expect(find.text('Connected'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await advance(tester);
      await press(tester, 'grove-sequence');
      for (var i = 1; i < 4; i++) {
        await press(tester, 'grove-next-$i');
      }
      expect(find.text('Path complete'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await advance(tester);
      await press(tester, 'grove-assessment');
      for (var i = 0; i < 8; i++) {
        await press(tester, 'grove-choice-fixture_a');
        expect(find.text('Correct'), findsNothing);
        expect(find.text('Review this station'), findsNothing);
        await press(tester, 'grove-submit');
        await press(tester, 'grove-next-question');
      }
      expect(find.text('Review complete'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await advance(tester);
      await press(tester, 'grove-album');
      await press(tester, 'grove-album-0');
      expect(find.text('Fixture A'), findsOneWidget);
      await press(tester, 'grove-return');
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await advance(tester);
    }

    await press(tester, 'trail-replay');
    await revealShared(tester);
    await press(tester, 'trail-stream');
    await press(tester, 'trail-slider');
    expect(find.text('River pebbles'), findsWidgets);
    await press(tester, 'trail-next');
    await press(tester, 'trail-rabbit');
    await press(tester, 'trail-skip');
    expect(find.text('Trail complete'), findsWidgets);
    await press(tester, 'trail-album');
    expect(find.text('Discovery Album'), findsWidgets);
    await press(tester, 'trail-back');
    expect(find.text('Trail complete'), findsWidgets);
    await press(tester, 'trail-exit');
    expect(target('label_symbols').hitTestable(), findsOneWidget);
    await press(tester, 'mode_read');
    expect(find.byType(ButterflyTrailScreen), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    if (frames.isNotEmpty) {
      String percentiles(Iterable<Duration> timings) {
        final sorted = timings.map((time) => time.inMicroseconds).toList()
          ..sort();
        return [0.50, 0.90, 0.99]
            .map(
              (p) => (sorted[((sorted.length - 1) * p).round()] / 1000)
                  .toStringAsFixed(2),
            )
            .join('/');
      }

      final slow = frames
          .where(
            (frame) =>
                frame.buildDuration.inMicroseconds > 16667 ||
                frame.rasterDuration.inMicroseconds > 16667,
          )
          .length;
      debugPrint(
        'Butterfly Trail device test: ${frames.length} frames, '
        'p50/p90/p99 ms UI ${percentiles(frames.map((f) => f.buildDuration))}, '
        'raster ${percentiles(frames.map((f) => f.rasterDuration))}, '
        '$slow over 16.67 ms on UI or raster',
      );
    }
  }, skip: !prototypeExpected);
}
