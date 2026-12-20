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
const _outDir = r'C:\Users\jaink\.balnadu-review\phase-10c1e-banyan-grove\shots';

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

Future<void> _snap(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  await tester.pump(const Duration(milliseconds: 60));
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 140)));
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

void main() {
  testWidgets('capture real rendered Phase 10C.1E screenshots', (tester) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundaryKey = GlobalKey();
    Widget app(Locale locale, {double textScale = 1.0, String tag = ''}) =>
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            key: ValueKey('${locale.languageCode}_${textScale}_$tag'),
            debugShowCheckedModeBanner: false,
            locale: locale,
            theme: ThemeData(
              fontFamily: 'Nunito',
              fontFamilyFallback: const [
                'NotoSansKannada',
                'NotoSansDevanagari',
              ],
              brightness: Brightness.dark,
            ),
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: TextScaler.linear(textScale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: BanyanGroveScreen(
              profileIdOverride: 'shot_child_10c1e',
              isCurrentOverride: () => true,
              initialLocaleOverride: locale,
            ),
          ),
        );

    // 1. Entrance & Forest Map (fresh landmark mechanisms!)
    await tester.pumpWidget(app(const Locale('en')));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 160)));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '01_en_entrance_portrait');

    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '02_en_forest_map_landmarks');

    // 2. All 4 closed mechanisms AND reveals!
    // Station 1: Bull — copper leaf shutters
    await tester.tap(find.byKey(const ValueKey('grove-station-0')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '03_en_station1_shutters_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.byKey(const ValueKey('grove-look-closer')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '04_en_station1_bull_revealed');

    // Station 2: Elephant — bespoke carved teak wooden slider
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-1')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '05_en_station2_teak_slider_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '06_en_station2_elephant_revealed');

    // Station 3: Horse — amber-ring verdigris copper leaf screen
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-2')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '07_en_station3_copper_screen_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-sambhavanatha')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '08_en_station3_horse_revealed');

    // Station 4: Monkey — bespoke painted banyan foliage curtains
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-3')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '09_en_station4_foliage_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-abhinandana')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '10_en_station4_monkey_revealed');

    // 3. Map with all 4 explored animal portraits + accessible list view
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '11_en_forest_map_all_explored');

    // 4. "Forest Spotter" Guided Practice
    await tester.tap(find.byKey(const ValueKey('grove-dock-practice')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '12_en_forest_spotter_practice');

    // 5. "Weave the Grove" Matching Puzzle with golden silk threads
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-match')));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.byKey(const ValueKey('match-name-adinatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-adinatha')));
    await tester.pump(const Duration(milliseconds: 160));
    await tester.tap(find.byKey(const ValueKey('match-name-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '13_en_weave_match_board');

    // 6. "Walk the Grove Path" Sequence Trail (2/4 guided)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-trail')));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.byKey(const ValueKey('seq-choice-adinatha')));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.byKey(const ValueKey('seq-choice-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '14_en_sequence_trail');

    // 7. Clothbound Discovery Album (Portrait Bull & Elephant)
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '15_en_album_book_bull');
    await tester.tap(find.byKey(const ValueKey('album-tab-1')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '16_en_album_book_elephant');

    // 8. Neutral Assessment
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-assess')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '17_en_assessment_neutral');

    // 9. Landscape: Asymmetric Entrance + Map + Two-page open Discovery Book!
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpWidget(app(const Locale('en'), tag: 'land'));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '18_en_landscape_entrance');
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '19_en_landscape_map_landmarks');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '20_en_landscape_book_spread');

    // 10. Kannada Portrait & Hindi Enlarged Text (1.45x)
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(app(const Locale('kn'), tag: 'kn'));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '21_kn_entrance_portrait');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '22_kn_album_book_portrait');

    await tester.pumpWidget(app(const Locale('hi'), textScale: 1.45, tag: 'hi'));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '23_hi_entrance_large_text');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 220));
    await _snap(tester, boundaryKey, '24_hi_album_large_text');
  }, skip: !(_capture && banyanPrivateReview));
}
