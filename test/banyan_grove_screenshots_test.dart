import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_complete_album.dart';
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
    final shownIds = banyanGroveCandidateRecords
        .where((r) => find.byKey(ValueKey('match-name-${r.id}')).evaluate().isNotEmpty)
        .take(2)
        .map((r) => r.id)
        .toList();
    for (final id in shownIds) {
      await tester.tap(find.byKey(ValueKey('match-name-$id')));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(ValueKey('match-pic-$id')));
      await _pumpSettled(tester);
    }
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
  }, skip: !(_capture && banyanPrivateReview && !banyanExpansionReview) || const bool.fromEnvironment('CAPTURE_POLISH'));

  testWidgets('capture every playable region and station in expanded review', (
    tester,
  ) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Nunito'),
          home: BanyanGroveScreen(
            profileIdOverride: 'expanded-review',
            isCurrentOverride: () => true,
            initialLocaleOverride: const Locale('en'),
          ),
        ),
      ),
    );
    await _pumpSettled(tester);
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await _pumpSettled(tester);
    expect(find.byKey(const ValueKey('grove-region-map')), findsOneWidget);
    await _snap(tester, boundary, 'en_region_selector');
    for (final (regionIndex, id) in groveRegionIds.indexed) {
      final records = activeBanyanGroveRecords
          .where((r) => r.regionId == id)
          .toList();
      expect(records, isNotEmpty, reason: id);
      await tester.tap(find.byKey(ValueKey('grove-region-$id')));
      await _pumpSettled(tester);
      await _snap(tester, boundary, 'en_region_${regionIndex + 1}');
      for (final (index, record) in records.indexed) {
        final marker = find.byKey(ValueKey('grove-station-$index'));
        await tester.ensureVisible(marker);
        await tester.tap(marker);
        await _pumpSettled(tester);
        final cover = find.byKey(ValueKey('station-mechanic-${record.id}'));
        expect(cover, findsOneWidget, reason: record.id);
        expect(find.byKey(const ValueKey('grove-look-closer')), findsNothing);
        final demonstrateDrag =
            record.mechanic.usesFlowerCover &&
            const [6, 8, 10, 11, 16, 17].contains(record.sequence);
        if (demonstrateDrag) {
          await _snap(tester, boundary, 'en_${record.sequence}_closed');
          final vertical = record.mechanic.verticalDrag;
          await _captureMidDrag(
            tester,
            boundary,
            record.id,
            Offset(vertical ? 0 : 79, vertical ? 70 : 0),
            'en_${record.sequence}_parted',
          );
          if (cover.evaluate().isNotEmpty) {
            // A short drag can spring closed before trying the tap alternative.
            await tester.tap(cover);
            await _pumpSettled(tester);
          }
        } else {
          await tester.tap(cover);
          await _pumpSettled(tester);
        }
        final lens = find.byKey(const ValueKey('grove-look-closer'));
        expect(lens, findsOneWidget, reason: record.id);
        await _snap(tester, boundary, 'en_${record.sequence}_revealed');
        await tester.ensureVisible(lens);
        await tester.tap(lens);
        await tester.pump(const Duration(milliseconds: 260));
        expect(find.text('Hide clue'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpSettled(tester);
        expect(tester.takeException(), isNull, reason: record.id);
      }
      if (records.length > 1 && regionIndex == 1) {
        await tester.tap(find.byKey(const ValueKey('grove-dock-match')));
        await _pumpSettled(tester);
        await _snap(tester, boundary, 'en_wetlands_matching');
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpSettled(tester);
        await tester.tap(find.byKey(const ValueKey('grove-dock-trail')));
        await _pumpSettled(tester);
        await _snap(tester, boundary, 'en_wetlands_sequence');
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpSettled(tester);
      }
      if (regionIndex == 5) {
        await tester.tap(find.byKey(const ValueKey('grove-header-album')));
        await _pumpSettled(tester);
        await _snap(tester, boundary, 'en_sunrise_album');
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpSettled(tester);
      }
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      expect(find.byKey(const ValueKey('grove-region-map')), findsOneWidget);
    }
  }, skip: !(_capture && banyanExpansionReview));

  testWidgets('expanded flora scales in Kannada portrait and Hindi landscape', (
    tester,
  ) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    for (final (locale, size) in [
      (const Locale('kn'), const Size(350, 700)),
      (const Locale('hi'), const Size(844, 390)),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            key: ValueKey(locale.languageCode),
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: 'Nunito',
              fontFamilyFallback: const [
                'NotoSansKannada',
                'NotoSansDevanagari',
              ],
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.35),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: BanyanGroveScreen(
              regionId: groveRegionIds[1],
              startAtMap: true,
              profileIdOverride: 'expanded-${locale.languageCode}',
              isCurrentOverride: () => true,
              initialLocaleOverride: locale,
            ),
          ),
        ),
      );
      await _pumpSettled(tester);
      final marker = find.byKey(const ValueKey('grove-station-1'));
      await tester.ensureVisible(marker);
      await tester.tap(marker);
      await _pumpSettled(tester);
      final cover = find.byKey(const ValueKey('station-mechanic-padmaprabha'));
      await _snap(tester, boundary, '${locale.languageCode}_lotus_closed');
      await tester.tap(cover);
      await _pumpSettled(tester);
      expect(find.byKey(const ValueKey('grove-look-closer')), findsOneWidget);
      await _snap(tester, boundary, '${locale.languageCode}_lotus_revealed');
      expect(tester.takeException(), isNull);
    }
  }, skip: !(_capture && banyanExpansionReview));
  testWidgets(
    'polish capture keeps rows stable and records three distinct rounds',
    (tester) async {
      await _loadAppFonts();
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      Widget app() => RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Nunito'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: false),
            child: child!,
          ),
          home: BanyanGroveScreen(
            regionId: groveRegionIds[1],
            startAtMap: true,
            profileIdOverride: 'polish-review',
            isCurrentOverride: () => true,
            initialLocaleOverride: const Locale('en'),
          ),
        ),
      );
      await tester.pumpWidget(app());
      await _pumpSettled(tester);
      final records = activeBanyanGroveRecords
          .where((record) => record.regionId == groveRegionIds[1])
          .toList();
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      await _pumpSettled(tester);
      expect(
        find.byKey(ValueKey('album-progress-${records.first.id}')),
        findsOneWidget,
      );
      expect(find.text('Ready to explore'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      for (final (index, record) in records.indexed) {
        final station = find.byKey(ValueKey('grove-station-$index'));
        await tester.ensureVisible(station);
        await tester.tap(station);
        await _pumpSettled(tester);
        final reveal = find.byKey(ValueKey('station-mechanic-${record.id}'));
        await tester.tap(reveal);
        await _pumpSettled(tester);
        if (record.id == 'suparshvanatha') {
          await _snap(tester, boundary, 'swastika_station');
        }
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpSettled(tester);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app());
      await _pumpSettled(tester);
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      await _pumpSettled(tester);
      expect(find.text('Discovered'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('album-tab-2')));
      await _pumpSettled(tester);
      await _snap(tester, boundary, 'swastika_album');
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      await tester.tap(find.byKey(const ValueKey('grove-dock-match')));
      await _pumpSettled(tester);
      var frameNumber = 0;
      Future<void> frames(int count) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 80));
          await tester.runAsync(() async {
            final render = boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
            final image = await render.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            image.dispose();
            final dir = Directory('$_outDir/frames')..createSync(recursive: true);
            final index = (frameNumber++).toString().padLeft(4, '0');
            File('${dir.path}/frame-$index.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
          });
        }
      }
      final orders = <String>{};
      for (var i = 0; i < 3; i++) {
        final tiles = [
          for (final record in records)
            for (final kind in ['name', 'pic'])
              if (find
                  .byKey(ValueKey('match-$kind-${record.id}'))
                  .evaluate()
                  .isNotEmpty)
                find.byKey(ValueKey('match-$kind-${record.id}')),
        ];
        final positions = {
          for (final tile in tiles) tile: tester.getCenter(tile),
        };
        final order = tiles
            .map((tile) => '$tile:${positions[tile]}')
            .join();
        expect(orders.add(order), isTrue);
        await frames(9);
        await _snap(tester, boundary, 'match_attempt_${i + 1}');
        final kind = i.isEven ? 'name' : 'pic';
        final source = records.firstWhere(
          (r) =>
              find.byKey(ValueKey('match-$kind-${r.id}')).evaluate().isNotEmpty,
        );
        final left = find.byKey(ValueKey('match-$kind-${source.id}'));
        final right = find.byKey(
          ValueKey('match-${i.isEven ? 'pic' : 'name'}-${source.id}'),
        );
        expect(tester.getCenter(left).dx, lessThan(tester.getCenter(right).dx));
        await tester.tap(left);
        await tester.pump();
        await tester.tap(right);
        await frames(16);
        expect(find.text('Thread woven!'), findsOneWidget);
        for (final tile in tiles) {
          expect(tester.getCenter(tile), positions[tile]);
        }
        await _snap(tester, boundary, 'match_connected_${i + 1}');
        if (i < 2) {
          final next = find.byKey(const ValueKey('match-reset'));
          await tester.ensureVisible(next);
          await tester.tap(next);
          await _pumpSettled(tester);
        }
      }
      expect(tester.takeException(), isNull);
    },
    skip:
        !(const bool.fromEnvironment('CAPTURE_POLISH') &&
            banyanExpansionReview),
  );

  testWidgets('responsive matrix checks board, book and station at eight viewports', (tester) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final regionId = groveRegionIds[1];
    final records = activeBanyanGroveRecords.where((r) => r.regionId == regionId).toList();
    final progress = BanyanGroveProgress(records: records);
    for (final record in records) {
      progress.markExplored(record.id);
    }
    final store = BanyanGroveStore(prefs, 'layout-matrix', () => true, regionId: regionId);
    expect(await store.save(progress), isTrue);

    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    for (final (width, height, language, scale) in <(double, double, String, double)>[
      (320, 568, 'en', 1),
      (360, 640, 'kn', 1),
      (390, 844, 'en', 1),
      (412, 915, 'hi', 1),
      (430, 932, 'kn', 1),
      (768, 1024, 'hi', 1),
      (1024, 768, 'en', 1),
      (844, 390, 'kn', 1),
      (320, 568, 'hi', 1.6),
    ]) {
      tester.view.physicalSize = Size(width, height);
      final name = '${width.toInt()}x${height.toInt()}_${language}_${scale.toString().replaceAll('.', '')}';
      await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          key: ValueKey(name),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Nunito', fontFamilyFallback: const [
            'NotoSansKannada', 'NotoSansDevanagari',
          ]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: BanyanGroveScreen(
            regionId: regionId,
            startAtMap: true,
            profileIdOverride: 'layout-matrix',
            isCurrentOverride: () => true,
            initialLocaleOverride: Locale(language),
          ),
        ),
      ));
      await _pumpSettled(tester);
      final match = find.byKey(const ValueKey('grove-dock-match'));
      await tester.ensureVisible(match);
      await tester.tap(match);
      await _pumpSettled(tester);
      final reset = find.byKey(const ValueKey('match-reset'));
      expect(reset, findsOneWidget, reason: name);
      await _snap(tester, boundary, 'matrix_${name}_match');
      await tester.ensureVisible(reset);
      expect(reset.hitTestable(), findsOneWidget, reason: name);
      expect(tester.takeException(), isNull, reason: '$name matching');
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      await _pumpSettled(tester);
      await tester.tap(find.byKey(const ValueKey('album-tab-2')));
      await _pumpSettled(tester);
      expect(find.byKey(const ValueKey('album-progress-suparshvanatha')), findsOneWidget);
      await _snap(tester, boundary, 'matrix_${name}_album');
      expect(tester.takeException(), isNull, reason: '$name album');
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      final station = find.byKey(const ValueKey('grove-station-2'));
      await tester.ensureVisible(station);
      await tester.tap(station);
      await _pumpSettled(tester);
      expect(find.byKey(const ValueKey('station-butterfly-suparshvanatha')), findsOneWidget);
      if (width == 390 || width == 844 || scale > 1) {
        await _snap(tester, boundary, 'matrix_${name}_station');
      }
      expect(tester.takeException(), isNull, reason: '$name station');
    }
  }, skip: !(const bool.fromEnvironment('CAPTURE_LAYOUT_MATRIX') && banyanExpansionReview));

  testWidgets('station album opens the exact reference without recording discovery', (tester) async {
    final capture = const bool.fromEnvironment('CAPTURE_FINAL_HANDOVER');
    if (capture) await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    var frame = 0;
    Future<void> recordFrames(int count) async {
      if (!capture) return;
      final folder = Directory('$_outDir/station-frames')..createSync(recursive: true);
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        await tester.runAsync(() async {
          final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await render.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final number = (frame++).toString().padLeft(3, '0');
          File('${folder.path}/frame-$number.png').writeAsBytesSync(data!.buffer.asUint8List());
        });
      }
    }
    for (final language in ['en', 'kn', 'hi']) {
      await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          key: ValueKey(language),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'Nunito',
            fontFamilyFallback: const ['NotoSansKannada', 'NotoSansDevanagari'],
          ),
          home: BanyanGroveScreen(
            regionId: groveRegionIds[3],
            startAtMap: true,
            profileIdOverride: 'handover-$language',
            isCurrentOverride: () => true,
            initialLocaleOverride: Locale(language),
          ),
        ),
      ));
      await _pumpSettled(tester);
      final station = find.byKey(const ValueKey('grove-station-2'));
      await tester.ensureVisible(station);
      await tester.tap(station.hitTestable());
      await _pumpSettled(tester);
      final cover = find.byKey(const ValueKey('station-mechanic-dharmanatha'));
      expect(cover, findsOneWidget);
      if (capture && language == 'en') {
        await _snap(tester, boundary, 'after_closed_flowering_arch');
        await recordFrames(12);
      }
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      if (language == 'en') await recordFrames(16);
      await _pumpSettled(tester);
      final book = find.byType(CompleteForestAlbumBook);
      expect(tester.widget<CompleteForestAlbumBook>(book).exploredIds, isEmpty);
      expect(find.byKey(const ValueKey('album-24-visit-dharmanatha')).hitTestable(), findsOneWidget);
      if (capture) await _snap(tester, boundary, 'after_dharmanatha_album_$language');
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _pumpSettled(tester);
      expect(cover, findsOneWidget);
      expect(tester.takeException(), isNull);
      if (language == 'en') await recordFrames(10);
    }
  }, skip: !banyanExpansionReview);
}
