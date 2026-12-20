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
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _capture = bool.fromEnvironment('CAPTURE_FINAL_EVIDENCE');
const _outRoot = String.fromEnvironment(
  'FINAL_EVIDENCE_DIR',
  defaultValue: 'build/final_evidence',
);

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

bool _alwaysTrue() => true;

class _FrameRecorder {
  _FrameRecorder(this.folder, this.key);
  final String folder;
  final GlobalKey key;
  int _idx = 0;

  Future<void> snap(
    WidgetTester tester, {
    int repeat = 1,
    double ratio = 1.5,
    String? copyToShot,
  }) async {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 45)));
    await tester.pump(const Duration(milliseconds: 16));
    Uint8List? png;
    await tester.runAsync(() async {
      final obj = key.currentContext?.findRenderObject();
      if (obj is! RenderRepaintBoundary) return;
      final img = await obj.toImage(pixelRatio: ratio);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      png = data?.buffer.asUint8List();
      if (png == null) return;
      final dir = Directory('$_outRoot/frames/$folder');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      for (var r = 0; r < repeat; r++) {
        final name = _idx.toString().padLeft(4, '0');
        File('${dir.path}/$name.png').writeAsBytesSync(png!);
        _idx++;
      }
      if (copyToShot != null) {
        final sDir = Directory('$_outRoot/shots');
        if (!sDir.existsSync()) sDir.createSync(recursive: true);
        File('${sDir.path}/$copyToShot.png').writeAsBytesSync(png!);
      }
    });
  }

  Future<void> pumpAndCapture(
    WidgetTester tester, {
    int steps = 6,
    int stepMs = 80,
    double ratio = 1.5,
  }) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(Duration(milliseconds: stepMs));
      await snap(tester, ratio: ratio);
    }
  }
}

Widget _appShell(
  GlobalKey key,
  Widget home, {
  Locale locale = const Locale('en'),
  double textScale = 1.0,
  bool disableAnimations = false,
  String tag = '',
}) => RepaintBoundary(
  key: key,
  child: MaterialApp(
    key: ValueKey('${locale.languageCode}_${textScale}_${disableAnimations}_$tag'),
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
    home: home,
  ),
);

Future<void> _pumpWait(WidgetTester tester, int count, [int ms = 100]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

Future<void> _seedRegion(
  SharedPreferences prefs,
  String profile,
  String regionId,
  Iterable<String> exploredIds, {
  Iterable<String> recalledIds = const [],
}) async {
  final records = activeBanyanGroveRecords
      .where((r) => r.regionId == regionId)
      .toList();
  final progress = BanyanGroveProgress(records: records);
  for (final id in exploredIds) {
    progress.markExplored(id);
  }
  if (recalledIds.isNotEmpty) {
    final qs = progress.buildAssessment();
    for (final q in qs) {
      if (recalledIds.contains(q.recordId)) {
        progress.submitAssessmentAnswer(q, q.recordId);
      }
    }
  }
  final store = BanyanGroveStore(prefs, profile, () => true, regionId: regionId);
  await store.save(progress);
}

void main() {
  testWidgets(
    'capture final screenshots and 5 video frame sequences',
    (tester) async {
      await _loadFonts();
      final key = GlobalKey();
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Warm up image decoding briefly across frames.
      Future<void> settleAndHold(
        _FrameRecorder rec, {
        int hold = 4,
        String? shot,
      }) async {
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 220)),
        );
        await tester.pump(const Duration(milliseconds: 80));
        await rec.snap(tester, repeat: hold, copyToShot: shot);
      }

      // ======================================================================
      // VIDEO 1: Complete Gameplay Walkthrough
      // ======================================================================
      {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await _seedRegion(
          prefs,
          'walkthrough',
          groveRegionIds[0],
          ['adinatha', 'ajitanatha'],
          recalledIds: ['adinatha'],
        );
        final rec = _FrameRecorder('01_walkthrough', key);

        await tester.pumpWidget(
          _appShell(
            key,
            const BanyanGroveScreen(
              profileIdOverride: 'walkthrough',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: Locale('en'),
            ),
            tag: 'v1',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 7, shot: '01_entrance');

        // Enter -> Region Selector (live counts + 24-Entry Album shortcut!)
        await tester.tap(find.byKey(const ValueKey('grove-enter')));
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 75);
        await settleAndHold(rec, hold: 9, shot: '02_region_map_live');

        // Open Banyan Grove map
        await tester.tap(find.byKey(ValueKey('grove-region-${groveRegionIds[0]}')));
        await rec.pumpAndCapture(tester, steps: 8, stepMs: 90);
        await settleAndHold(rec, hold: 8, shot: '03_banyan_map');

        // Open Station 3 (Horse - unrevealed!) and reveal via physical tap/motion
        await tester.tap(find.byKey(const ValueKey('grove-station-2')));
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 85);
        await settleAndHold(rec, hold: 6, shot: '04_station_horse_closed');

        await tester.tap(find.byKey(const ValueKey('station-mechanic-sambhavanatha')));
        await rec.pumpAndCapture(tester, steps: 10, stepMs: 85);
        await settleAndHold(rec, hold: 8, shot: '05_station_horse_revealed');

        // Travel card between stations (checks real region header!)
        final nextBtn = find.byKey(const ValueKey('grove-next-station'));
        if (nextBtn.evaluate().isNotEmpty) {
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await rec.pumpAndCapture(tester, steps: 8, stepMs: 85);
          await settleAndHold(rec, hold: 8, shot: '06_travel_banyan_header');
        }

        // Jump straight to Lotus Wetlands (#7 Suparshvanatha clean Swastika + own backdrop!)
        await tester.pumpWidget(
          _appShell(
            key,
            BanyanGroveScreen(
              regionId: groveRegionIds[1],
              startAtMap: true,
              profileIdOverride: 'walkthrough',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: const Locale('en'),
            ),
            tag: 'v1_lotus',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 8, shot: '07_lotus_wetlands_map');

        // Open #7 Suparshvanatha (station index 2 in Lotus Wetlands: 5,6,7,8)
        await tester.tap(find.byKey(const ValueKey('grove-station-2')));
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 85);
        await tester.tap(find.byKey(const ValueKey('station-mechanic-suparshvanatha')));
        await rec.pumpAndCapture(tester, steps: 10, stepMs: 85);
        await settleAndHold(rec, hold: 10, shot: '08_lotus_swastika_clean');

        // Travel card from Lotus Wetlands (verify header shows Lotus Wetlands, NOT Banyan Grove!)
        final nextLotus = find.byKey(const ValueKey('grove-next-station'));
        if (nextLotus.evaluate().isNotEmpty) {
          await tester.ensureVisible(nextLotus);
          await tester.tap(nextLotus);
          await rec.pumpAndCapture(tester, steps: 7, stepMs: 85);
          await settleAndHold(rec, hold: 9, shot: '09_travel_lotus_header');
        }

        // Starlight Ridge (#24 Mahavira compact map pill + own backdrop!)
        await tester.pumpWidget(
          _appShell(
            key,
            BanyanGroveScreen(
              regionId: groveRegionIds[5],
              startAtMap: true,
              profileIdOverride: 'walkthrough',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: const Locale('en'),
            ),
            tag: 'v1_starlight',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 9, shot: '10_starlight_mahavira_map');

        // Return to Region Selector showing updated live count (3+ explored!)
        await tester.pumpWidget(
          _appShell(
            key,
            const BanyanGroveScreen(
              profileIdOverride: 'walkthrough',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: Locale('en'),
            ),
            tag: 'v1_return',
          ),
        );
        await _pumpWait(tester, 6);
        await tester.tap(find.byKey(const ValueKey('grove-enter')));
        await rec.pumpAndCapture(tester, steps: 5, stepMs: 80);
        await settleAndHold(rec, hold: 9, shot: '11_region_map_updated');
      }

      // ======================================================================
      // VIDEO 2: Butterfly Interactions (greeting, perch, tap, travel, clue)
      // ======================================================================
      {
        SharedPreferences.setMockInitialValues({});
        final rec = _FrameRecorder('02_butterfly', key);
        await tester.pumpWidget(
          _appShell(
            key,
            const BanyanGroveScreen(
              profileIdOverride: 'bf_child',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: Locale('en'),
            ),
            tag: 'v2',
          ),
        );
        await _pumpWait(tester, 6);
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 110);
        await settleAndHold(rec, hold: 5, shot: '12_butterfly_greeting');

        // Tap butterfly on entrance -> flapping curved flight & perch shift
        final bf = find.byKey(const ValueKey('grove-butterfly-companion'));
        if (bf.evaluate().isNotEmpty) {
          await tester.tap(bf);
          await rec.pumpAndCapture(tester, steps: 12, stepMs: 85);
          await settleAndHold(rec, hold: 6, shot: '13_butterfly_after_tap');
          await tester.tap(bf);
          await rec.pumpAndCapture(tester, steps: 10, stepMs: 85);
        }

        // Open Banyan Grove map and tap butterfly flight animation
        await tester.tap(find.byKey(const ValueKey('grove-enter')));
        await _pumpWait(tester, 6);
        await tester.tap(find.byKey(ValueKey('grove-region-${groveRegionIds[0]}')));
        await _pumpWait(tester, 10);
        await rec.pumpAndCapture(tester, steps: 10, stepMs: 95);
        await settleAndHold(rec, hold: 5, shot: '14_butterfly_map_guide');

        // Open Bull station, reveal, tap look-closer anatomy clue
        await tester.tap(find.byKey(const ValueKey('grove-station-0')));
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 85);
        await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
        await rec.pumpAndCapture(tester, steps: 10, stepMs: 85);
        final look = find.byKey(const ValueKey('grove-look-closer'));
        if (look.evaluate().isNotEmpty) {
          await tester.ensureVisible(look);
          await tester.tap(look);
          await rec.pumpAndCapture(tester, steps: 5, stepMs: 90);
          await settleAndHold(rec, hold: 8, shot: '15_bull_look_closer_clue');
        }

        // Travel card flight with butterfly
        final next = find.byKey(const ValueKey('grove-next-station'));
        if (next.evaluate().isNotEmpty) {
          await tester.ensureVisible(next);
          await tester.tap(next);
          await rec.pumpAndCapture(tester, steps: 12, stepMs: 90);
        }
      }

      // ======================================================================
      // VIDEO 3: Complete 24-Entry Discovery Album + Live Sync
      // ======================================================================
      {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await _seedRegion(
          prefs,
          'album_child',
          groveRegionIds[0],
          ['adinatha', 'ajitanatha', 'sambhavanatha'],
          recalledIds: ['adinatha'],
        );
        await _seedRegion(
          prefs,
          'album_child',
          groveRegionIds[1],
          ['suparshvanatha'],
        );
        await _seedRegion(
          prefs,
          'album_child',
          groveRegionIds[5],
          ['mahavira'],
        );
        final rec = _FrameRecorder('03_album_24', key);

        await tester.pumpWidget(
          _appShell(
            key,
            BanyanGroveScreen(
              regionId: groveRegionIds[0],
              startAtMap: true,
              startAtAlbum: true,
              profileIdOverride: 'album_child',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: const Locale('en'),
            ),
            tag: 'v3',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 9, shot: '16_album_24_entry_01_bull');

        // Turn page to #2 -> #3 -> #4 (undiscovered veil!)
        for (var p = 0; p < 3; p++) {
          final nxt = find.byKey(const ValueKey('album-24-next'));
          if (nxt.evaluate().isNotEmpty) {
            await tester.tap(nxt);
            await rec.pumpAndCapture(tester, steps: 6, stepMs: 75);
          }
        }
        await settleAndHold(rec, hold: 8, shot: '17_album_24_undiscovered_04');

        // Jump to Lotus Wetlands (#7 Swastika discovered!)
        final regionList = find.byType(Scrollable).first;
        final lotusTab = find.byKey(ValueKey('album-region-${groveRegionIds[1]}'));
        await tester.scrollUntilVisible(lotusTab, 140, scrollable: regionList);
        await tester.tap(lotusTab);
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 80);
        final chipList = find.byType(Scrollable).last;
        final chip7 = find.byKey(const ValueKey('album-entry-7'));
        await tester.scrollUntilVisible(chip7, 100, scrollable: chipList);
        await tester.tap(chip7);
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 80);
        await settleAndHold(rec, hold: 9, shot: '18_album_24_entry_07_swastika');

        // Jump to Sandstone Glade (#15 Dharmanatha Artwork Pending Review!)
        final sandTab = find.byKey(ValueKey('album-region-${groveRegionIds[3]}'));
        await tester.scrollUntilVisible(sandTab, 140, scrollable: regionList);
        await tester.tap(sandTab);
        await rec.pumpAndCapture(tester, steps: 5, stepMs: 80);
        final chip15 = find.byKey(const ValueKey('album-entry-15'));
        await tester.scrollUntilVisible(chip15, 100, scrollable: chipList);
        await tester.tap(chip15);
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 80);
        await settleAndHold(rec, hold: 10, shot: '19_album_24_entry_15_pending');

        // Jump to Starlight Ridge (#24 Mahavira discovered!)
        final starTab = find.byKey(ValueKey('album-region-${groveRegionIds[5]}'));
        await tester.scrollUntilVisible(starTab, 140, scrollable: regionList);
        await tester.tap(starTab);
        await rec.pumpAndCapture(tester, steps: 5, stepMs: 80);
        final chip24 = find.byKey(const ValueKey('album-entry-24'));
        await tester.scrollUntilVisible(chip24, 160, scrollable: chipList);
        await tester.ensureVisible(chip24);
        await tester.tap(chip24);
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 80);
        await settleAndHold(rec, hold: 9, shot: '20_album_24_entry_24_mahavira');

        // Close album -> discover #4 Monkey -> reopen album -> verify live 6/23 sync!
        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await _pumpWait(tester, 6);
        await tester.tap(find.byKey(const ValueKey('grove-station-3')));
        await _pumpWait(tester, 6);
        await tester.tap(find.byKey(const ValueKey('station-mechanic-abhinandana')));
        await _pumpWait(tester, 12);
        await tester.tap(find.byKey(const ValueKey('grove-header-album')));
        await rec.pumpAndCapture(tester, steps: 6, stepMs: 80);
        await settleAndHold(rec, hold: 10, shot: '21_album_24_live_sync');
      }

      // ======================================================================
      // VIDEO 4: Replayability — 5 Consecutive Distinct Matching Rounds!
      // ======================================================================
      {
        final session = GroveMatchSession(random: Random(2026));
        final pool = activeBanyanGroveRecords;
        final rec = _FrameRecorder('04_replay_match', key);
        var roundTag = 0;

        for (var round = 0; round < 5; round++) {
          roundTag++;
          final boardKey = ValueKey('match-round-$roundTag');
          final matchSeed = round == 1
              ? pool.where((r) => r.regionId == groveRegionIds[1]).toList()
              : round == 2
              ? pool.where((r) => r.regionId == groveRegionIds[2]).toList()
              : round == 3
              ? pool.where((r) => r.regionId == groveRegionIds[4]).toList()
              : round == 4
              ? pool.where((r) => r.regionId == groveRegionIds[5]).toList()
              : pool.where((r) => r.regionId == groveRegionIds[0]).toList();

          await tester.pumpWidget(
            _appShell(
              key,
              Scaffold(
                backgroundColor: const Color(0xff132d1f),
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/adventure/banyan_grove/${groveRegionBackdrop(matchSeed.first.regionId)}',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xcc102b1d),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0x99f2c97d),
                                ),
                              ),
                              child: Text(
                                'Round ${round + 1} / 5 · ${round.isOdd ? 'Emblem to Name' : 'Name to Emblem'}',
                                style: const TextStyle(
                                  color: Color(0xfff5d48a),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  child: GroveIllustrationMatchBoard(
                                    key: boardKey,
                                    records: matchSeed,
                                    languageCode: 'en',
                                    session: session,
                                    onAttempt: (_, _, _) {},
                                    onAllMatched: () {},
                                    selectedPrompt: 'Now choose its matching partner.',
                                    matchedPrompt: 'Lovely match!',
                                    retryPrompt: 'Good try! Look closely:',
                                    undoLabel: 'Undo',
                                    resetLabel: 'New round',
                                    rowBudget: 410,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              tag: 'v4_r$round',
            ),
          );
          await _pumpWait(tester, 5);
          await settleAndHold(
            rec,
            hold: 6,
            shot: round == 1 ? '22_match_lotus_reverse' : null,
          );

          // Match pairs live (note: tap left tile then matching right tile)
          final leftIds = matchSeed.map((r) => r.id).toList();
          for (final id in leftIds) {
            final nameFinder = find.byKey(ValueKey('match-name-$id'));
            final picFinder = find.byKey(ValueKey('match-pic-$id'));
            if (nameFinder.evaluate().isEmpty || picFinder.evaluate().isEmpty) {
              continue;
            }
            if (round.isOdd) {
              await tester.tap(picFinder);
              await rec.pumpAndCapture(tester, steps: 2, stepMs: 70);
              await tester.tap(nameFinder);
            } else {
              await tester.tap(nameFinder);
              await rec.pumpAndCapture(tester, steps: 2, stepMs: 70);
              await tester.tap(picFinder);
            }
            await rec.pumpAndCapture(tester, steps: 4, stepMs: 80);
          }
          await settleAndHold(
            rec,
            hold: 6,
            shot: round == 0 ? '23_match_round1_complete' : null,
          );
        }
      }

      // ======================================================================
      // VIDEO 5: QA — Kannada, Hindi, Landscape Spread, Narrow @1.6x, Persist
      // ======================================================================
      {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await _seedRegion(
          prefs,
          'qa_multi',
          groveRegionIds[0],
          ['adinatha', 'ajitanatha'],
          recalledIds: ['adinatha'],
        );
        await _seedRegion(
          prefs,
          'qa_multi',
          groveRegionIds[1],
          ['suparshvanatha'],
        );
        final rec = _FrameRecorder('05_qa_locales_responsive', key);

        // Kannada entrance + region map + 24-entry album
        await tester.pumpWidget(
          _appShell(
            key,
            const BanyanGroveScreen(
              profileIdOverride: 'qa_multi',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: Locale('kn'),
            ),
            locale: const Locale('kn'),
            tag: 'v5_kn',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 8, shot: '24_kn_entrance');
        await tester.tap(find.byKey(const ValueKey('grove-enter')));
        await rec.pumpAndCapture(tester, steps: 5, stepMs: 80);
        await settleAndHold(rec, hold: 8, shot: '25_kn_region_map');

        await tester.pumpWidget(
          _appShell(
            key,
            Scaffold(
              backgroundColor: const Color(0xff11281b),
              body: SafeArea(
                child: CompleteForestAlbumBook(
                  entries: allTwentyFourAlbumEntries,
                  languageCode: 'kn',
                  exploredIds: {'adinatha', 'ajitanatha', 'suparshvanatha'},
                  recalledIds: {'adinatha'},
                  regionCounts: {
                    groveRegionIds[0]: (2, 4),
                    groveRegionIds[1]: (1, 4),
                    groveRegionIds[2]: (0, 4),
                    groveRegionIds[3]: (0, 3),
                    groveRegionIds[4]: (0, 4),
                    groveRegionIds[5]: (0, 4),
                  },
                  initialRegionId: groveRegionIds[0],
                  wide: false,
                  reducedMotion: true,
                  headingBuilder: (text, {size = 24, color = Colors.white}) =>
                      groveDisplayHeading(
                        key.currentContext!,
                        text,
                        size: size,
                        color: color,
                        languageCode: 'kn',
                      ),
                  onVisitEntry: (_) {},
                ),
              ),
            ),
            locale: const Locale('kn'),
            tag: 'v5_kn_album',
          ),
        );
        await _pumpWait(tester, 5);
        await settleAndHold(rec, hold: 9, shot: '26_kn_album_24');

        // Hindi entrance + Lotus Wetlands Swastika
        await tester.pumpWidget(
          _appShell(
            key,
            const BanyanGroveScreen(
              profileIdOverride: 'qa_multi',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: Locale('hi'),
            ),
            locale: const Locale('hi'),
            tag: 'v5_hi',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 8, shot: '27_hi_entrance');

        await tester.pumpWidget(
          _appShell(
            key,
            BanyanGroveScreen(
              regionId: groveRegionIds[1],
              startAtMap: true,
              profileIdOverride: 'qa_multi',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: const Locale('hi'),
            ),
            locale: const Locale('hi'),
            tag: 'v5_hi_lotus',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 8, shot: '28_hi_lotus_map');

        // Landscape 844x390 spread (album + region map)
        tester.view.physicalSize = const Size(844, 390);
        await tester.pumpWidget(
          _appShell(
            key,
            BanyanGroveScreen(
              regionId: groveRegionIds[0],
              startAtMap: true,
              startAtAlbum: true,
              profileIdOverride: 'qa_multi',
              isCurrentOverride: _alwaysTrue,
              initialLocaleOverride: const Locale('en'),
            ),
            tag: 'v5_land_album',
          ),
        );
        await _pumpWait(tester, 8);
        await settleAndHold(rec, hold: 9, shot: '29_landscape_album_spread');

        await tester.tap(find.byKey(const ValueKey('grove-back')));
        await rec.pumpAndCapture(tester, steps: 5, stepMs: 80);
        await settleAndHold(rec, hold: 9, shot: '30_landscape_banyan_map');
      }

      expect(tester.takeException(), isNull);
    },
    skip: !_capture || !banyanExpansionReview,
  );
}
