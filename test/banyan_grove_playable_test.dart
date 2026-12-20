import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_connection_board.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/access.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('public release religious approval stays hard-coded off', () {
    expect(banyanReligiousContentApproved, isFalse);
    expect(banyanApprovedRecordIds, isEmpty);
    expect(lanchhanaReview, isFalse);
    expect(banyanPrivateReviewRecordIds, hasLength(4));
    expect(
      banyanPrivateReviewRecordIds,
      containsAll(['adinatha', 'ajitanatha', 'sambhavanatha', 'abhinandana']),
    );
  });

  test('private review exposes strictly four records, zero in production', () {
    final active = activeBanyanGroveRecords;
    if (banyanPrivateReview) {
      expect(active.map((r) => r.id).toList(), [
        'adinatha',
        'ajitanatha',
        'sambhavanatha',
        'abhinandana',
      ]);
      expect(banyanReligiousContentApproved, isFalse);
    } else {
      expect(active, isEmpty);
    }
  });

  test('progress isolates exploration from recall and respects profile scope', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final progress = BanyanGroveProgress(
      random: Random(7),
      records: banyanGroveCandidateRecords,
    );

    expect(progress.canPractice, isFalse);
    expect(progress.canAssess, isFalse);
    expect(progress.recalledCount, 0);

    // Exploring alone never grants recall.
    progress.markExplored('adinatha');
    expect(progress.canPractice, isFalse);
    progress.markExplored('ajitanatha');
    expect(progress.canPractice, isTrue);
    expect(progress.canAssess, isFalse);
    expect(progress.recalledCount, 0);

    // Complete all 4 explorations and test independent assessment tracking.
    progress.markExplored('sambhavanatha');
    progress.markExplored('abhinandana');
    expect(progress.canAssess, isTrue);
    final items = progress.buildAssessment();
    expect(items, hasLength(8));

    // Assisted answer never counts toward independent recall.
    final first = items.first;
    expect(
      progress.submitAssessmentAnswer(first, first.recordId, usedHint: true),
      isTrue,
    );
    expect(progress.recalledBothWays(first.recordId), isFalse);

    // Save & restore under profile A; verify profile B stays blank.
    final storeA = BanyanGroveStore(prefs, 'child_a', () => true);
    final storeB = BanyanGroveStore(prefs, 'child_b', () => true);
    if (banyanPrivateReview) {
      expect(await storeA.save(progress), isTrue);
      final restoredA = BanyanGroveProgress(
        random: Random(7),
        records: banyanGroveCandidateRecords,
      );
      final restoredB = BanyanGroveProgress(
        random: Random(7),
        records: banyanGroveCandidateRecords,
      );
      await storeA.load(restoredA);
      await storeB.load(restoredB);
      expect(restoredA.explored, hasLength(4));
      expect(restoredB.explored, isEmpty);
    } else {
      // Production builds refuse to write private-review storage.
      expect(await storeA.save(progress), isFalse);
    }
  });

  testWidgets('matching board renders animal art, animates match, and supports undo', (
    tester,
  ) async {
    final attempts = <(String, String, bool)>[];
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xff142c21),
          body: SingleChildScrollView(
            child: GroveIllustrationMatchBoard(
              records: banyanGroveCandidateRecords.take(2).toList(),
              languageCode: 'en',
              onAttempt: (a, b, ok) => attempts.add((a, b, ok)),
              onAllMatched: () => finished = true,
              selectedPrompt: 'Now pick picture',
              matchedPrompt: 'Matched!',
              retryPrompt: 'Try again',
              undoLabel: 'Undo',
              resetLabel: 'Reset',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Wrong match first
    await tester.tap(find.byKey(const ValueKey('match-name-adinatha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-pic-ajitanatha')));
    await tester.pumpAndSettle();
    expect(attempts.last, ('adinatha', 'ajitanatha', false));

    // Correct match
    await tester.tap(find.byKey(const ValueKey('match-pic-adinatha')));
    await tester.pumpAndSettle();
    expect(attempts.last, ('adinatha', 'adinatha', true));
    expect(finished, isFalse);

    // Undo and re-match both
    await tester.tap(find.byKey(const ValueKey('match-undo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-name-adinatha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-pic-adinatha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-name-ajitanatha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-pic-ajitanatha')));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
  });

  testWidgets('full private review journey runs end-to-end without exceptions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: BanyanGroveScreen(
          profileIdOverride: 'review_child',
          isCurrentOverride: () => true,
          initialLocaleOverride: const Locale('en'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    // Entrance -> Map
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('grove-station-0')), findsOneWidget);

    // Visit and reveal all 4 stations using each physical reveal mechanism
    final ids = ['adinatha', 'ajitanatha', 'sambhavanatha', 'abhinandana'];
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(ValueKey('grove-station-$i')));
      await tester.pump(const Duration(milliseconds: 350));
      final reveal = find.byKey(ValueKey('station-mechanic-${ids[i]}'));
      await tester.ensureVisible(reveal);
      await tester.tap(reveal);
      // Step frame-by-frame through the physical spring reveal (~650-850ms).
      for (var tick = 0; tick < 12; tick++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('grove-look-closer')), findsOneWidget);
      final closer = find.byKey(const ValueKey('grove-look-closer'));
      await tester.ensureVisible(closer);
      await tester.pump();
      expect(closer.hitTestable(), findsOneWidget);
      await tester.tap(closer.hitTestable());
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await tester.pump(const Duration(milliseconds: 350));
    }

    // Sequence trail 1 -> 2 -> 3 -> 4
    await tester.tap(find.byKey(const ValueKey('grove-dock-trail')));
    await tester.pump(const Duration(milliseconds: 350));
    for (final id in ['adinatha', 'ajitanatha', 'sambhavanatha', 'abhinandana']) {
      await tester.tap(find.byKey(ValueKey('seq-choice-$id')));
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.byKey(const ValueKey('seq-done-btn')), findsOneWidget);

    // Open Discovery Album from floating Liquid Glass header
    await tester.tap(find.byKey(const ValueKey('grove-header-album')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('album-tab-2')));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('Sambhavanatha'), findsWidgets);

    // Accessible map list toggle works too
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('grove-back')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('grove-map-toggle')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const ValueKey('grove-list-station-0')), findsOneWidget);

    expect(tester.takeException(), isNull);
  }, skip: !banyanPrivateReview);

  for (final locale in [const Locale('en'), const Locale('kn'), const Locale('hi')]) {
    for (final size in [const Size(320, 568), const Size(844, 390)]) {
      testWidgets('responsive layout holds for ${locale.languageCode} $size @1.6x', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.6),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: BanyanGroveScreen(
              profileIdOverride: 'layout_child',
              isCurrentOverride: () => true,
              initialLocaleOverride: locale,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        final enter = find.byKey(const ValueKey('grove-enter'));
        await tester.ensureVisible(enter);
        await tester.tap(enter);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const ValueKey('grove-station-0')));
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      }, skip: !banyanPrivateReview);
    }
  }

  testWidgets('entrance butterfly and continuous forest travel respond cleanly', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: BanyanGroveScreen(
          profileIdOverride: 'companion_child',
          isCurrentOverride: () => true,
          initialLocaleOverride: const Locale('en'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Tapping entrance butterfly stays on entrance and plays with it.
    await tester.tap(find.byKey(const ValueKey('grove-butterfly-companion')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const ValueKey('grove-enter')), findsOneWidget);
    expect(find.textContaining('Explore the grove below'), findsOneWidget);

    // Enter map -> reveal Station 1 -> travel continuously to Station 2.
    await tester.tap(find.byKey(const ValueKey('grove-enter')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('grove-station-0')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('station-mechanic-adinatha')));
    for (var tick = 0; tick < 12; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.byKey(const ValueKey('grove-next-station')));
    await tester.tap(find.byKey(const ValueKey('grove-next-station')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('grove-travel-arrive')), findsOneWidget);

    // Travel 1->2 shows only taught-only arrival guidance (never untaught animals!).
    expect(find.textContaining('sunlit path toward Ajitanatha'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('grove-travel-arrive')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('station-mechanic-ajitanatha')), findsOneWidget);

    // Reveal Station 2 -> Travel 2->3 shows taught-only delayed recall (Bull & Elephant).
    await tester.tap(find.byKey(const ValueKey('station-mechanic-ajitanatha')));
    for (var tick = 0; tick < 12; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.byKey(const ValueKey('grove-next-station')));
    await tester.tap(find.byKey(const ValueKey('grove-next-station')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('travel-recall-ajitanatha')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.textContaining('Yes — Elephant!'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('grove-travel-arrive')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('station-mechanic-sambhavanatha')), findsOneWidget);

    expect(tester.takeException(), isNull);
  }, skip: !banyanPrivateReview);
}
