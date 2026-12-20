import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _capture = bool.fromEnvironment('CAPTURE_BANYAN_SHOTS');
const _outDir = String.fromEnvironment(
  'BANYAN_SHOTS_DIR',
  defaultValue: 'build/banyan_grove_shots',
);

Future<void> _loadAppFonts() async {
  Future<void> loadFamily(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }

  await loadFamily('Lora', [
    'Lora-Regular.ttf',
    'Lora-Medium.ttf',
    'Lora-SemiBold.ttf',
    'Lora-Bold.ttf',
  ]);
  await loadFamily('Nunito', [
    'Nunito-Regular.ttf',
    'Nunito-SemiBold.ttf',
    'Nunito-Bold.ttf',
    'Nunito-ExtraBold.ttf',
  ]);
  await loadFamily('Baloo2', [
    'Baloo2-Regular.ttf',
    'Baloo2-Medium.ttf',
    'Baloo2-SemiBold.ttf',
    'Baloo2-Bold.ttf',
    'Baloo2-ExtraBold.ttf',
  ]);
  await loadFamily('BalooTamma2', [
    'BalooTamma2-Regular.ttf',
    'BalooTamma2-Medium.ttf',
    'BalooTamma2-SemiBold.ttf',
    'BalooTamma2-Bold.ttf',
    'BalooTamma2-ExtraBold.ttf',
  ]);
  await loadFamily('NotoSansKannada', [
    'NotoSansKannada-Regular.ttf',
    'NotoSansKannada-Medium.ttf',
    'NotoSansKannada-SemiBold.ttf',
    'NotoSansKannada-Bold.ttf',
  ]);
  await loadFamily('NotoSansDevanagari', [
    'NotoSansDevanagari-Regular.ttf',
    'NotoSansDevanagari-Medium.ttf',
    'NotoSansDevanagari-SemiBold.ttf',
    'NotoSansDevanagari-Bold.ttf',
  ]);
  final iconFile = File(
    r'C:\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf',
  );
  if (iconFile.existsSync()) {
    final iconBytes = iconFile.readAsBytesSync();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconBytes)));
    await loader.load();
  }
}

Future<void> _snap(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump(const Duration(milliseconds: 60));
  await tester.runAsync(
    () => Future.delayed(const Duration(milliseconds: 140)),
  );
  await tester.pump(const Duration(milliseconds: 60));
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    final dir = Directory(_outDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('$_outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpSettled(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 90));
  }
}

Future<void> _captureMidDrag(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String mechanicId,
  Offset totalDelta,
  String shotName,
) async {
  final finder = find.byKey(ValueKey('station-mechanic-$mechanicId'));
  final start = tester.getCenter(finder);
  final gesture = await tester.startGesture(start);
  const steps = 6;
  final step = totalDelta / steps.toDouble();
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(step);
    await tester.pump(const Duration(milliseconds: 24));
  }
  await _snap(tester, boundaryKey, shotName);
  // Finish swipe cleanly across threshold so the station completes reveal
  for (var i = 0; i < 6; i++) {
    await gesture.moveBy(step * 1.15);
    await tester.pump(const Duration(milliseconds: 24));
  }
  await gesture.up();
  await _pumpSettled(tester);
}

void main() {
  testWidgets('capture real rendered Phase 10C.1H screenshots', (tester) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundaryKey = GlobalKey();
    Widget app(
      Locale locale, {
      double textScale = 1.0,
      String tag = '',
      bool disableAnimations = false,
    }) => RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        key: ValueKey(
          '${locale.languageCode}_${textScale}_${disableAnimations}_$tag',
        ),
        debugShowCheckedModeBanner: false,
        locale: locale,
        theme: ThemeData(
          fontFamily: 'Nunito',
          fontFamilyFallback: const ['NotoSansKannada', 'NotoSansDevanagari'],
          brightness: Brightness.dark,
        ),
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: BanyanGroveScreen(
          profileIdOverride: 'shot_child_10c1f',
          isCurrentOverride: () => true,
          initialLocaleOverride: locale,
        ),
      ),
    );

    // 1. Entrance & Sunlit Portal Forest Map (interactive animations live!)
    await tester.pumpWidget(app(const Locale('en')));
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 160)),
    );
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '01_en_entrance_portrait');

    // Interactive entrance: tapping the butterfly flies it to a flower WITHOUT leaving entrance!
    await tester.tap(find.byKey(const ValueKey('grove-butterfly-companion')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '31_en_entrance_butterfly_responded');

    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '02_en_forest_map_portals');

    // 2. All 4 stations: CLOSED, MID-DRAG PARTIALLY OPEN, and FULLY REVEALED!
    // Station 1: Bull — ancient banyan arch + copper leaf shutters
    await tester.tap(find.byKey(const ValueKey('grove-station-0')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '03_en_station1_bull_closed');
    await _captureMidDrag(
      tester,
      boundaryKey,
      'adinatha',
      const Offset(96, 0),
      '04_en_station1_bull_mid_drag',
    );
    await tester.tap(find.byKey(const ValueKey('grove-look-closer')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '05_en_station1_bull_revealed');

    // Continuous butterfly-guided forest travel: Station 1 (Bull) → Station 2 (Elephant)
    await tester.tap(find.byKey(const ValueKey('grove-next-station')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 140));
    }
    await _snap(tester, boundaryKey, '32_en_travel_bull_to_elephant');
    await tester.tap(find.byKey(const ValueKey('grove-travel-arrive')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '06_en_station2_elephant_closed');
    await _captureMidDrag(
      tester,
      boundaryKey,
      'ajitanatha',
      const Offset(102, 0),
      '07_en_station2_elephant_mid_drag',
    );
    await _snap(tester, boundaryKey, '08_en_station2_elephant_revealed');

    // Continuous travel 2→3 showing taught-only delayed-recall card (Bull & Elephant!)
    await tester.tap(find.byKey(const ValueKey('grove-next-station')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 140));
    }
    await _snap(tester, boundaryKey, '33_en_travel_recall_2_to_3');
    await tester.tap(find.byKey(const ValueKey('grove-travel-arrive')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '09_en_station3_horse_closed');
    await _captureMidDrag(
      tester,
      boundaryKey,
      'sambhavanatha',
      const Offset(-96, 0),
      '10_en_station3_horse_mid_drag',
    );
    await _snap(tester, boundaryKey, '11_en_station3_horse_revealed');

    // Station 4: Monkey — sunlit upper banyan canopy + two-depth foliage curtains
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-station-3')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '12_en_station4_monkey_closed');
    await _captureMidDrag(
      tester,
      boundaryKey,
      'abhinandana',
      const Offset(96, 0),
      '13_en_station4_monkey_mid_drag',
    );
    await _snap(tester, boundaryKey, '14_en_station4_monkey_revealed');

    // 3. Map with all 4 explored animals inside their real habitat portals!
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '15_en_forest_map_all_explored');

    // 4. Forest Spotter Guided Practice
    await tester.tap(find.byKey(const ValueKey('grove-dock-practice')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '16_en_forest_spotter_practice');

    // 5. Weave the Grove Matching Puzzle (emerald-glass plaques + golden silk)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-dock-match')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('match-name-adinatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-adinatha')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('match-name-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-ajitanatha')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '17_en_weave_match_board');

    // 6. Walk the Grove Path Sequence Trail (2/4 guided, shuffled plaques)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-dock-trail')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('seq-choice-adinatha')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('seq-choice-ajitanatha')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '18_en_sequence_trail');

    // 7. Clothbound Discovery Book (portrait Bull + Elephant)
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '19_en_album_book_bull');
    await tester.tap(find.byKey(const ValueKey('album-tab-1')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '20_en_album_book_elephant');

    // 8. Neutral Assessment (forward & reverse over sunlit meadow — ZERO brown cabinet!) + Result + Completion
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-dock-assess')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '21_en_assessment_neutral');

    // Also answer all 8 items to capture the blooming Completion clearing!
    for (var i = 0; i < 8; i++) {
      final choices = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('assess-choice-'),
      );
      await tester.ensureVisible(choices.first);
      await tester.tap(choices.first);
      await tester.pump(const Duration(milliseconds: 60));
      if (i < 7) {
        final next = find.byKey(const ValueKey('assess-next'));
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 60));
      } else {
        final submit = find.byKey(const ValueKey('assess-submit'));
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await _pumpSettled(tester);
      }
    }
    await _snap(tester, boundaryKey, '29_en_recall_summary');
    await tester.tap(find.byKey(const ValueKey('assess-finish-complete')));
    await _pumpSettled(tester);
    await _snap(tester, boundaryKey, '30_en_blooming_completion');

    // 9. Landscape: Asymmetric Entrance + Map + Two-page open Discovery Book!
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpWidget(
      app(const Locale('en'), tag: 'land', disableAnimations: true),
    );
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '22_en_landscape_entrance');
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '23_en_landscape_map_portals');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '24_en_landscape_book_spread');

    // 10. Kannada Portrait & Hindi Enlarged Text (1.45x) — verify ZERO tofu boxes!
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(
      app(const Locale('kn'), tag: 'kn', disableAnimations: true),
    );
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '25_kn_entrance_portrait');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '26_kn_album_book_portrait');

    await tester.pumpWidget(
      app(
        const Locale('hi'),
        textScale: 1.45,
        tag: 'hi',
        disableAnimations: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '27_hi_entrance_large_text');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '28_hi_album_large_text');
  }, skip: !(_capture && banyanPrivateReview));
}
