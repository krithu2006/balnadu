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
const _outDir = r'C:\Users\jaink\.balnadu-review\banyan-grove-playable\shots';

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
  // Load real MaterialIcons font straight from Flutter SDK cache so icons render crisply.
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
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 120)));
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
  testWidgets('capture real rendered Banyan Grove screenshots', (tester) async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundaryKey = GlobalKey();
    Widget app(Locale locale, {double textScale = 1.0, String tag = ''}) => RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        key: ValueKey('${locale.languageCode}_${textScale}_$tag'),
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
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: BanyanGroveScreen(
          profileIdOverride: 'shot_child',
          isCurrentOverride: () => true,
          initialLocaleOverride: locale,
        ),
      ),
    );

    // --- English Portrait full journey ---
    await tester.pumpWidget(app(const Locale('en')));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '01_en_entrance_portrait');

    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '02_en_forest_map_portrait');

    // Station 1: Shutters closed -> reveal -> Look closer
    await tester.tap(find.byKey(const ValueKey('grove-station-0')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '03_en_station1_shutters_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('grove-look-closer')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '04_en_station1_bull_revealed');

    // Station 2: Elephant Slider closed -> revealed
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-1')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '05_en_station2_slider_closed');
    await tester.tap(find.byKey(const ValueKey('station-mechanic-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '06_en_station2_elephant_revealed');

    // Station 3 & 4 revealed
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-2')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('station-mechanic-sambhavanatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '07_en_station3_horse_revealed');

    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-station-3')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('station-mechanic-abhinandana')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '08_en_station4_monkey_revealed');

    // Back to map (all 4 explored with animal medallions!)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '09_en_forest_map_all_explored');

    // Practice
    await tester.tap(find.byKey(const ValueKey('grove-dock-practice')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '10_en_guided_practice');

    // Match board with 2 connected golden threads!
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-match')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('match-name-adinatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-adinatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('match-name-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('match-pic-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '11_en_match_board_connected');

    // Sequence trail (progress 2/4 with butterfly!)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-trail')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('seq-choice-adinatha')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('seq-choice-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '12_en_sequence_trail');

    // Discovery Album
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '13_en_album_bull');
    await tester.tap(find.byKey(const ValueKey('album-tab-1')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '14_en_album_elephant');

    // Assessment (neutral-until-submit)
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey('grove-dock-assess')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '15_en_assessment_neutral');

    // --- Landscape EN ---
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpWidget(app(const Locale('en'), tag: 'land'));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '16_en_landscape_entrance');
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '17_en_landscape_map');

    // --- Kannada & Hindi portrait ---
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(app(const Locale('kn'), tag: 'kn'));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '18_kn_entrance_portrait');
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '19_kn_album_portrait');

    await tester.pumpWidget(app(const Locale('hi'), textScale: 1.35, tag: 'hi'));
    await tester.pump(const Duration(milliseconds: 200));
    await _snap(tester, boundaryKey, '20_hi_album_large_text');
  }, skip: !(_capture && banyanPrivateReview));
}
