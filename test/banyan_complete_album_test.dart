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
  test('allTwentyFourAlbumEntries covers all 24 canonical records including Vajra-Danda', () {
    final entries = allTwentyFourAlbumEntries;
    expect(entries, hasLength(24));
    expect(entries.map((e) => e.sequence).toList(), List.generate(24, (i) => i + 1));

    final dharma = entries.singleWhere((e) => e.sequence == 15);
    expect(dharma.id, 'dharmanatha');
    expect(dharma.playable, isTrue);
    expect(dharma.artworkPending, isFalse);
    expect(dharma.record?.assetPath, 'assets/adventure/banyan_grove/emblem_vajra.webp');

    final playable = entries.where((e) => e.playable).toList();
    expect(playable, hasLength(24));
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
              groveRegionIds[3]: (0, 4),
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

    expect(find.textContaining('2 discovered · 24 available · 24 total'), findsOneWidget);
    expect(find.textContaining('Banyan Grove 1/4'), findsOneWidget);
    expect(find.textContaining('Rishabhanatha'), findsWidgets);

    // Quick-check toggle on discovered entry hides and re-reveals emblem badge
    final quickCheck = find.byKey(const ValueKey('album-24-recall-adinatha'));
    await tester.tap(quickCheck);
    await tester.pumpAndSettle();
    expect(find.textContaining('Show emblem'), findsWidgets);
    await tester.tap(quickCheck);
    await tester.pumpAndSettle();
    expect(find.textContaining('Quick check'), findsOneWidget);

    // Unexplored reference entry (#2 Ajitanatha) stays fully readable WITHOUT marking it discovered
    final chip2 = find.byKey(const ValueKey('album-entry-2'));
    await tester.tap(chip2);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ajitanatha is the second Tirthankara'), findsOneWidget);
    expect(find.textContaining('Not explored yet'), findsOneWidget);
    expect(find.textContaining('2 discovered · 24 available · 24 total'), findsOneWidget);

    // Jump to Wisdom Woods (contains #15 Dharmanatha with Vajra-Danda!)
    final regionList = find.byType(Scrollable).first;
    final woodsTab = find.byKey(ValueKey('album-region-${groveRegionIds[3]}'));
    await tester.scrollUntilVisible(
      woodsTab,
      140,
      scrollable: regionList,
    );
    await tester.ensureVisible(woodsTab);
    await tester.pumpAndSettle();
    expect(woodsTab.hitTestable(), findsOneWidget);
    await tester.tap(woodsTab.hitTestable());
    await tester.pumpAndSettle();

    // Tap entry #15 directly from chip strip
    final chipList = find.byType(Scrollable).last;
    final chip15 = find.byKey(const ValueKey('album-entry-15'));
    await tester.scrollUntilVisible(chip15, 100, scrollable: chipList);
    await tester.tap(chip15);
    await tester.pumpAndSettle();
    expect(find.textContaining('Dharmanatha'), findsWidgets);
    expect(find.textContaining('Vajra-Danda'), findsWidgets);

    // Jump to Lotus Wetlands and check #7 Jain Swastika entry
    final lotusTab = find.byKey(ValueKey('album-region-${groveRegionIds[1]}'));
    await tester.scrollUntilVisible(
      lotusTab,
      -140,
      scrollable: regionList,
    );
    await tester.ensureVisible(lotusTab);
    await tester.pumpAndSettle();
    expect(lotusTab.hitTestable(), findsOneWidget);
    await tester.tap(lotusTab.hitTestable());
    await tester.pumpAndSettle();
    final chip7 = find.byKey(const ValueKey('album-entry-7'));
    await tester.scrollUntilVisible(chip7, -100, scrollable: chipList);
    await tester.tap(chip7);
    await tester.pumpAndSettle();
    expect(find.textContaining('Suparshvanatha'), findsWidgets);
    expect(find.textContaining('Jain Swastika'), findsWidgets);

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

      // Region map opens with live progress and natural Discovery Album shortcut
      expect(find.byKey(const ValueKey('grove-region-map')), findsOneWidget);
      expect(find.textContaining('0 / 24 discovered'), findsOneWidget);
      expect(find.byKey(const ValueKey('grove-region-open-album')), findsOneWidget);

      // Opening Discovery Album from Region Map and pressing Back returns to Region Map (not Entrance!)
      await tester.tap(find.byKey(const ValueKey('grove-region-open-album')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('0 discovered · 24 available · 24 total'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('grove-region-map')), findsOneWidget);

      // Enter Banyan Grove and verify Ahimsa interactive value moment works
      await tester.tap(find.byKey(ValueKey('grove-region-${groveRegionIds[0]}')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      await tester.tap(find.byKey(const ValueKey('grove-dock-value')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('value-scene-ahimsa')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('value-action-ahimsa')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Every living being deserves kindness'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('value-continue')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Reveal Station 1 (Bull)
      await tester.tap(find.byKey(const ValueKey('grove-station-0')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Open album directly from station header -> live progress updated to 1 discovered · 24 available!
      await tester.tap(find.byKey(const ValueKey('grove-header-album')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('1 discovered · 24 available · 24 total'), findsOneWidget);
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
      expect(find.textContaining('1 / 24 discovered'), findsOneWidget);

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
