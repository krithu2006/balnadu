import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_complete_album.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_connection_board.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_expansion.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_value_moment.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _capture = bool.fromEnvironment('CAPTURE_ACCEPTANCE');
const _outDir = String.fromEnvironment(
  'ACCEPTANCE_SHOTS_DIR',
  defaultValue: 'build/acceptance_shots',
);

bool _alwaysTrue() => true;

Future<void> _loadFonts() async {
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
    final bytes = iconFile.readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}

Future<void> _snap(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 140)));
  await tester.pump(const Duration(milliseconds: 40));
  await tester.runAsync(() async {
    final obj = key.currentContext?.findRenderObject();
    if (obj is! RenderRepaintBoundary) return;
    final img = await obj.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    final dir = Directory(_outDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _wait(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 90));
  }
}

Future<void> _seedAll(SharedPreferences prefs, String profile, Iterable<String> ids) async {
  for (final rId in groveRegionIds) {
    final recs = activeBanyanGroveRecords.where((r) => r.regionId == rId).toList();
    final p = BanyanGroveProgress(records: recs);
    for (final rec in recs) {
      if (ids.contains(rec.id)) p.markExplored(rec.id);
    }
    await BanyanGroveStore(prefs, profile, () => true, regionId: rId).save(p);
  }
}

Widget _wrap(GlobalKey key, Widget home, {Locale locale = const Locale('en'), String tag = ''}) =>
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        key: ValueKey('${locale.languageCode}_$tag'),
        debugShowCheckedModeBanner: false,
        locale: locale,
        theme: ThemeData(
          fontFamily: 'Nunito',
          fontFamilyFallback: const ['NotoSansKannada', 'NotoSansDevanagari'],
          brightness: Brightness.dark,
        ),
        home: home,
      ),
    );

void main() {
  testWidgets(
    'capture final acceptance showcase screenshots (labeled Flutter renders)',
    (tester) async {
      await _loadFonts();
      final key = GlobalKey();
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await _seedAll(prefs, 'acc', [
        'adinatha',
        'ajitanatha',
        'suparshvanatha',
        'dharmanatha',
        'mahavira',
      ]);

      // 1. Wisdom Woods Map (now 4/4 complete stations incl. #15 Dharmanatha!)
      await tester.pumpWidget(
        _wrap(
          key,
          BanyanGroveScreen(
            regionId: groveRegionIds[3],
            startAtMap: true,
            profileIdOverride: 'acc',
            isCurrentOverride: _alwaysTrue,
            initialLocaleOverride: const Locale('en'),
          ),
          tag: 'wisdom',
        ),
      );
      await _wait(tester);
      await _snap(tester, key, '01_wisdom_woods_map_4_stations');

      // 2. #15 Dharmanatha Vajra-Danda revealed station (NEW!)
      await tester.tap(find.byKey(const ValueKey('grove-station-2')));
      await _wait(tester, 12);
      await _snap(tester, key, '02_dharmanatha_vajra_station_revealed');

      // 3. Compassion value moment (Wisdom Woods)
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _wait(tester, 8);
      await tester.tap(find.byKey(const ValueKey('grove-dock-value')));
      await _wait(tester, 8);
      await _snap(tester, key, '03_compassion_value_open');
      await tester.tap(find.byKey(const ValueKey('value-action-compassion')));
      await _wait(tester, 8);
      await _snap(tester, key, '04_compassion_value_done');
      await tester.tap(find.byKey(const ValueKey('value-continue')));
      await _wait(tester, 6);

      // 4. Lotus Wetlands #7 Suparshvanatha (natural prose + Jain Swastika!) + Patience value moment
      await tester.pumpWidget(
        _wrap(
          key,
          BanyanGroveScreen(
            regionId: groveRegionIds[1],
            startAtMap: true,
            profileIdOverride: 'acc',
            isCurrentOverride: _alwaysTrue,
            initialLocaleOverride: const Locale('en'),
          ),
          tag: 'lotus',
        ),
      );
      await _wait(tester);
      await tester.tap(find.byKey(const ValueKey('grove-station-2')));
      await _wait(tester, 12);
      await _snap(tester, key, '05_lotus_swastika_natural_wording');

      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await _wait(tester, 8);
      await tester.tap(find.byKey(const ValueKey('grove-dock-value')));
      await _wait(tester, 8);
      await _snap(tester, key, '06_patience_value_open');
      await tester.tap(find.byKey(const ValueKey('value-action-patience')));
      await _wait(tester, 8);
      await _snap(tester, key, '07_patience_value_done');

      // 5. Fixed 24-entry Discovery Album pill (ZERO clipping!) + #15 Vajra-Danda page
      await tester.pumpWidget(
        _wrap(
          key,
          Scaffold(
            backgroundColor: const Color(0xff11281b),
            body: SafeArea(
              child: CompleteForestAlbumBook(
                entries: allTwentyFourAlbumEntries,
                languageCode: 'en',
                exploredIds: {
                  'adinatha',
                  'ajitanatha',
                  'suparshvanatha',
                  'dharmanatha',
                  'mahavira',
                },
                recalledIds: {'adinatha'},
                regionCounts: {
                  groveRegionIds[0]: (2, 4),
                  groveRegionIds[1]: (1, 4),
                  groveRegionIds[2]: (0, 4),
                  groveRegionIds[3]: (1, 4),
                  groveRegionIds[4]: (0, 4),
                  groveRegionIds[5]: (1, 4),
                },
                initialRegionId: groveRegionIds[3],
                wide: false,
                reducedMotion: true,
                headingBuilder: (text, {size = 24, color = Colors.white}) =>
                    groveDisplayHeading(
                      key.currentContext!,
                      text,
                      size: size,
                      color: color,
                    ),
                onVisitEntry: (_) {},
              ),
            ),
          ),
          tag: 'album_en_15',
        ),
      );
      await _wait(tester, 8);
      final chipList = find.byType(Scrollable).last;
      final chip15 = find.byKey(const ValueKey('album-entry-15'));
      await tester.scrollUntilVisible(chip15, 100, scrollable: chipList);
      await tester.ensureVisible(chip15);
      await tester.tap(chip15);
      await _wait(tester, 8);
      await _snap(tester, key, '08_album_en_15_vajra_no_clip');

      // 6. Kannada & Hindi Discovery Album + #15 Vajra-Danda (natural grammar & honorifics!)
      for (final lang in ['kn', 'hi']) {
        await tester.pumpWidget(
          _wrap(
            key,
            Scaffold(
              backgroundColor: const Color(0xff11281b),
              body: SafeArea(
                child: CompleteForestAlbumBook(
                  entries: allTwentyFourAlbumEntries,
                  languageCode: lang,
                  exploredIds: {'adinatha', 'suparshvanatha', 'dharmanatha'},
                  recalledIds: {'adinatha'},
                  regionCounts: {
                    groveRegionIds[0]: (1, 4),
                    groveRegionIds[1]: (1, 4),
                    groveRegionIds[2]: (0, 4),
                    groveRegionIds[3]: (1, 4),
                    groveRegionIds[4]: (0, 4),
                    groveRegionIds[5]: (0, 4),
                  },
                  initialRegionId: groveRegionIds[3],
                  wide: false,
                  reducedMotion: true,
                  headingBuilder: (text, {size = 24, color = Colors.white}) =>
                      groveDisplayHeading(
                        key.currentContext!,
                        text,
                        size: size,
                        color: color,
                        languageCode: lang,
                      ),
                  onVisitEntry: (_) {},
                ),
              ),
            ),
            locale: Locale(lang),
            tag: 'album_$lang',
          ),
        );
        await _wait(tester, 8);
        final cl = find.byType(Scrollable).last;
        final c15 = find.byKey(const ValueKey('album-entry-15'));
        await tester.scrollUntilVisible(c15, 100, scrollable: cl);
        await tester.ensureVisible(c15);
        await tester.tap(c15);
        await _wait(tester, 8);
        await _snap(tester, key, '09_album_${lang}_15_vajra');
      }

      // 7. Match round showing #15 Dharmanatha Vajra-Danda inside Wisdom Woods!
      final wisdomRecs = activeBanyanGroveRecords
          .where((r) => r.regionId == groveRegionIds[3])
          .toList();
      await tester.pumpWidget(
        _wrap(
          key,
          Scaffold(
            backgroundColor: const Color(0xff132d1f),
            body: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/adventure/banyan_grove/${groveRegionBackdrop(groveRegionIds[3])}',
                  fit: BoxFit.cover,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0x990c2015), Color(0xc80a1911)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: GroveIllustrationMatchBoard(
                        records: wisdomRecs,
                        languageCode: 'en',
                        session: GroveMatchSession(random: Random(15)),
                        onAttempt: (_, _, _) {},
                        onAllMatched: () {},
                        selectedPrompt: 'Now choose its matching partner.',
                        matchedPrompt: 'Thread woven!',
                        retryPrompt: 'Good try! Look closely:',
                        undoLabel: 'Undo',
                        resetLabel: 'New round',
                        rowBudget: 420,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          tag: 'match_wisdom',
        ),
      );
      await _wait(tester, 8);
      await _snap(tester, key, '10_wisdom_woods_match_vajra');

      // 8. Check valueMomentForRegion coverage
      expect(valueMomentForRegion(groveRegionIds[0]), GroveValueMomentKind.ahimsa);
      expect(valueMomentForRegion(groveRegionIds[1]), GroveValueMomentKind.patience);
      expect(valueMomentForRegion(groveRegionIds[3]), GroveValueMomentKind.compassion);
      expect(tester.takeException(), isNull);
    },
    skip: !_capture || !banyanExpansionReview,
  );
}
