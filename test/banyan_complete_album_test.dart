import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_complete_album.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_connection_board.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_expansion.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('allTwentyFourAlbumEntries stays authoritative and keeps #15 pending', () {
    final entries = allTwentyFourAlbumEntries;
    expect(entries, hasLength(24));
    expect(entries.map((e) => e.sequence).toList(), List.generate(24, (i) => i + 1));

    final pending = entries.where((e) => e.artworkPending).toList();
    expect(pending, hasLength(1));
    expect(pending.single.sequence, 15);
    expect(pending.single.id, 'dharmanatha');
    expect(pending.single.playable, isFalse);
    expect(pending.single.record, isNull);

    final playable = entries.where((e) => e.playable).toList();
    expect(playable, hasLength(23));
    expect(
      playable.every((e) => e.record != null && e.record!.assetPath.isNotEmpty),
      isTrue,
    );
    expect(banyanReligiousContentApproved, isFalse);
  });

  test('matching session generates 5+ consecutive distinct alternating rounds', () {
    final session = GroveMatchSession(random: Random(2026));
    final records = banyanGroveCandidateRecords;
    String? prevSignature;
    for (var round = 0; round < 6; round++) {
      final (left, right, reverse) = session.next(records);
      final sig =
          '${left.map((r) => r.id).join(',')}|${right.map((r) => r.id).join(',')}|$reverse';
      expect(sig, isNot(prevSignature));
      expect(reverse, round.isOdd);
      expect(left, hasLength(3));
      expect(right.map((r) => r.id), unorderedEquals(left.map((r) => r.id)));
      for (var i = 0; i < left.length; i++) {
        expect(left[i].id, isNot(right[i].id));
      }
      prevSignature = sig;
    }
  });

  testWidgets('CompleteForestAlbumBook renders 24 entries, states, and region tabs', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final visited = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xff11281b),
          body: CompleteForestAlbumBook(
            entries: allTwentyFourAlbumEntries,
            languageCode: 'en',
            exploredIds: {'adinatha', 'suparshvanatha'},
            recalledIds: {'adinatha'},
            regionCounts: {
              groveRegionIds[0]: (1, 4),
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
                Text(text, style: TextStyle(fontSize: size, color: color)),
            onVisitEntry: (entry) => visited.add(entry.id),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('2 / 23 discovered'), findsOneWidget);
    expect(find.textContaining('Banyan Grove 1/4'), findsOneWidget);
    expect(find.textContaining('Rishabhanatha'), findsWidgets);

    // Jump to Sandstone Glade (contains #15 Dharmanatha pending review)
    final regionList = find.byType(Scrollable).first;
    final sandstoneTab = find.byKey(ValueKey('album-region-${groveRegionIds[3]}'));
    await tester.scrollUntilVisible(
      sandstoneTab,
      140,
      scrollable: regionList,
    );
    await tester.tap(sandstoneTab);
    await tester.pumpAndSettle();

    // Tap entry #15 directly from chip strip
    final chipList = find.byType(Scrollable).last;
    final chip15 = find.byKey(const ValueKey('album-entry-15'));
    await tester.scrollUntilVisible(chip15, 100, scrollable: chipList);
    await tester.tap(chip15);
    await tester.pumpAndSettle();
    expect(find.textContaining('Dharmanatha'), findsWidgets);
    expect(find.textContaining('Artwork under review'), findsOneWidget);

    // Jump to Lotus Wetlands and check #7 Swastika entry
    final lotusTab = find.byKey(ValueKey('album-region-${groveRegionIds[1]}'));
    await tester.scrollUntilVisible(
      lotusTab,
      -140,
      scrollable: regionList,
    );
    await tester.tap(lotusTab);
    await tester.pumpAndSettle();
    final chip7 = find.byKey(const ValueKey('album-entry-7'));
    await tester.scrollUntilVisible(chip7, -100, scrollable: chipList);
    await tester.tap(chip7);
    await tester.pumpAndSettle();
    expect(find.textContaining('Suparshvanatha'), findsWidgets);
    expect(find.textContaining('Traditional Jain swastika'), findsWidgets);

    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow 320x568 @1.6x CompleteForestAlbumBook stays clean in EN/KN/HI', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final lang in ['en', 'kn', 'hi']) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(
              textScaler: const TextScaler.linear(1.6),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            backgroundColor: const Color(0xff11281b),
            body: CompleteForestAlbumBook(
              key: ValueKey('album-$lang'),
              entries: allTwentyFourAlbumEntries,
              languageCode: lang,
              exploredIds: {'adinatha'},
              recalledIds: const {},
              regionCounts: {for (final id in groveRegionIds) id: (0, 4)},
              initialRegionId: groveRegionIds[0],
              wide: false,
              reducedMotion: true,
              headingBuilder: (text, {size = 24, color = Colors.white}) =>
                  Text(text, style: TextStyle(fontSize: size, color: color)),
              onVisitEntry: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed for $lang');
    }
  });

  testWidgets(
    'expansion screen syncs cross-region album progress and persists offline',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Widget screen(String key) => MaterialApp(
        key: ValueKey(key),
        home: const BanyanGroveScreen(
          profileIdOverride: 'qa_child',
          isCurrentOverride: _alwaysTrue,
          initialLocaleOverride: Locale('en'),
        ),
      );

      await tester.pumpWidget(screen('run1'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const ValueKey('grove-enter')));
      await tester.pump(const Duration(milliseconds: 450));

      // Region map opens with live progress and 24-entry album shortcut
      expect(find.byKey(const ValueKey('grove-region-map')), findsOneWidget);
      expect(find.textContaining('0 / 23 discovered'), findsOneWidget);
      expect(find.byKey(const ValueKey('grove-region-open-album')), findsOneWidget);

      // Enter Banyan Grove and reveal Station 1 (Bull)
      await tester.tap(find.byKey(ValueKey('grove-region-${groveRegionIds[0]}')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      await tester.tap(find.byKey(const ValueKey('grove-station-0')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Open album directly from station header -> live progress updated to 1 / 23!
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('1 / 23 discovered'), findsOneWidget);
      expect(find.textContaining('Banyan Grove 1/4'), findsOneWidget);

      // Simulate offline app restart by mounting a fresh screen against same prefs
      await tester.pumpWidget(screen('run2'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const ValueKey('grove-enter')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('1 / 23 discovered'), findsOneWidget);

      // Verify loadAllRegions agrees
      final prefs = await SharedPreferences.getInstance();
      final snap = await BanyanGroveStore.loadAllRegions(
        prefs,
        'qa_child',
        () => true,
        activeBanyanGroveRecords,
      );
      expect(snap.explored, contains('adinatha'));
      expect(snap.regionCounts[groveRegionIds[0]], (1, 4));
      expect(tester.takeException(), isNull);
    },
    skip: !banyanExpansionReview,
  );
}

bool _alwaysTrue() => true;
