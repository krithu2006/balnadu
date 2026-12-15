import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/learning_games.dart';
import 'package:jain_stories_app/screens/learning_game_screen.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/quiz_journey.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/interactive_quiz_test.dart' show tapVisible;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_09c_quiz_review_test.dart' show key, mount, snap, decodeArtwork;

String semantics(WidgetTester tester, Finder tile) => tester
    .widget<Semantics>(
      find.descendant(of: tile, matching: find.byType(Semantics)).first,
    )
    .properties
    .label!;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final (locale, width, scale, activity, storyId) in [
    ('kn', 320, 2.3, LearningActivity.memory, 'bhaktamara_stotra'),
    ('en', 360, 1.0, LearningActivity.memory, 'bhaktamara_stotra'),
    ('en', 390, 1.0, LearningActivity.puzzle, 'padmavathi_hombucha'),
    ('hi', 430, 2.0, LearningActivity.puzzle, 'padmavathi_hombucha'),
  ]) {
    testWidgets(
      '$locale large text game instructions and controls remain reachable',
      (tester) async {
        await initialize();
        final boundary = GlobalKey();
        await mount(
          tester,
          boundary,
          LearningGameScreen(storyId: storyId, activity: activity),
          language: locale,
          width: width,
          scale: scale,
          reduced: true,
        );
        expect(find.text(gameTitle(activity)), findsOneWidget);
        await waitAssets(tester);
        await snap(tester, boundary, 'games/$locale-activity');
        final action = activity == LearningActivity.memory
            ? key('memory_shuffle')
            : key('puzzle_reference');
        await tapVisible(tester, action);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'memory cards reveal, shuffle, resolve mistakes and complete offline',
    (tester) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        const LearningGameScreen(
          storyId: 'bhaktamara_stotra',
          activity: LearningActivity.memory,
        ),
      );
      await decodeArtwork(tester);
      final cards = List.generate(6, (i) => key('memory_card_$i'));
      List<String> labels() =>
          cards.map((card) => semantics(tester, card)).toList();
      final original = labels();
      expect(find.byType(QuizArtwork), findsNWidgets(6));
      await snap(tester, boundary, 'games/memory/00-preview');
      await tapVisible(tester, key('memory_shuffle'));
      expect(find.byType(QuizArtwork), findsNothing);
      expect(labels(), List.generate(6, (i) => 'Card ${i + 1}'));
      await snap(tester, boundary, 'games/memory/01-shuffled');
      await tapVisible(tester, find.text('Play with picture clues'));
      final shuffled = labels();
      expect(shuffled, isNot(original));
      String scene(int i) => shuffled[i].split('. ').last;
      final wrong = List.generate(
        6,
        (i) => i,
      ).firstWhere((i) => scene(i) != scene(0));
      await tester.tap(cards[0]);
      await tester.pump(const Duration(milliseconds: 135));
      await tester.tap(cards[wrong]);
      await tester.pump(const Duration(milliseconds: 270));
      expect(find.byType(QuizArtwork), findsNWidgets(2));
      final blocked = List.generate(
        6,
        (i) => i,
      ).firstWhere((i) => i != 0 && i != wrong);
      await tester.tap(cards[blocked], warnIfMissed: false);
      await tester.pump();
      expect(find.byType(QuizArtwork), findsNWidgets(2));
      await tester.pumpAndSettle(const Duration(milliseconds: 900));
      expect(find.byType(QuizArtwork), findsNothing);
      for (final name in List.generate(6, scene).toSet()) {
        for (var i = 0; i < 6; i++) {
          if (scene(i) == name) await tapVisible(tester, cards[i]);
        }
        if (find.byType(QuizArtwork).evaluate().length == 2) {
          await snap(tester, boundary, 'games/memory/02-pair-found');
        }
      }
      expect(key('learning_game_complete'), findsOneWidget);
      expect(Get.find<ProgressService>().all, isEmpty);
      await snap(tester, boundary, 'games/memory/03-complete');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('puzzle swaps by drag and tap, with reference and completion', (
    tester,
  ) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const LearningGameScreen(
        storyId: 'padmavathi_hombucha',
        activity: LearningActivity.puzzle,
        puzzleInitialOrder: [2, 0, 3, 1],
      ),
      width: 430,
      dark: true,
      peacock: true,
      accessibleNavigation: true,
    );
    await decodeArtwork(tester);
    final tiles = List.generate(4, (i) => key('puzzle_slot_$i'));
    List<String> pieces() => tiles
        .map((tile) => semantics(tester, tile).split(' slot, ').last)
        .toList();
    final before = pieces();
    expect(
      before,
      isNot([
        'top left piece',
        'top right piece',
        'bottom left piece',
        'bottom right piece',
      ]),
    );
    await snap(tester, boundary, 'games/puzzle/00-start');
    final drag = await tester.startGesture(tester.getCenter(tiles.first));
    await tester.pump(const Duration(milliseconds: 650));
    await drag.moveTo(tester.getCenter(tiles[1]));
    await tester.pump();
    await snap(tester, boundary, 'games/puzzle/01-moving');
    await drag.up();
    await tester.pumpAndSettle();
    expect(pieces().take(2), [before[1], before[0]]);
    final destination = [
      'top left piece',
      'top right piece',
      'bottom left piece',
      'bottom right piece',
    ];
    await tapVisible(tester, key('puzzle_reference'));
    await decodeArtwork(tester);
    expect(key('puzzle_reference_image'), findsOneWidget);
    for (var i = 0; i < tiles.length; i++) {
      if (key('learning_game_complete').evaluate().isNotEmpty) break;
      final from = pieces().indexOf(destination[i]);
      if (from != i) {
        await tapVisible(tester, tiles[from]);
        await tapVisible(tester, tiles[i]);
      }
    }
    expect(key('learning_game_complete'), findsOneWidget);
    expect(key('puzzle_completed_picture'), findsOneWidget);
    await decodeArtwork(tester);
    expect(
      find.descendant(
        of: key('puzzle_completed_picture'),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    expect(Get.find<ProgressService>().totalPoints, 0);
    await snap(tester, boundary, 'games/puzzle/02-complete');
    expect(tester.takeException(), isNull);
  });

  testWidgets('puzzle completes on one valid swap', (tester) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const LearningGameScreen(
        storyId: 'padmavathi_hombucha',
        activity: LearningActivity.puzzle,
        puzzleInitialOrder: [1, 0, 2, 3],
        integrated: true,
      ),
    );
    await tapVisible(tester, key('puzzle_slot_0'));
    await tapVisible(tester, key('puzzle_slot_1'));
    expect(key('learning_game_complete'), findsOneWidget);
    expect(key('puzzle_completed_picture'), findsOneWidget);
    expect(key('puzzle_slot_0'), findsNothing);
    expect(find.text('Continue Quiz'), findsOneWidget);
    expect(Get.find<ProgressService>().totalPoints, 0);
  });
}
