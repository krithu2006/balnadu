import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/memory_round.dart';

class _Board extends StatefulWidget {
  @override
  State<_Board> createState() => _Round();
}

class _Round extends State<_Board>
    with SingleTickerProviderStateMixin, MemoryRound<_Board> {
  @override
  int get pairs => 3;
  @override
  void completionChanged(bool value) {}
  @override
  Widget build(BuildContext context) =>
      cardGrid(3, 80, 80, 8, (i, k) => Text('$k'));
}

void main() {
  for (final mode in ['motion', 'disable', 'accessible']) {
    testWidgets('Interrupt and repeat memory shuffles ($mode)', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              disableAnimations: mode == 'disable',
              accessibleNavigation: mode == 'accessible',
            ),
            child: _Board(),
          ),
        ),
      );
      final state = tester.state<_Round>(find.byType(_Board));
      final original = state.deck;
      for (final delay in [60, 260, 439]) {
        state.start();
        state.start();
        await tester.pump();
        await tester.pump(Duration(milliseconds: delay));
        expect(state.shuffling, mode == 'motion');
        state.turn(0);
        expect(state.open, mode == 'motion' ? isEmpty : equals([0]));
        state.restart();
        await tester.pump(const Duration(seconds: 1));
        expect(state.preview, isTrue);
        expect(state.open, isEmpty);
        expect(state.deck, original);
      }
      state.start();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 441));
      // Flutter completes the simulation on the first tick strictly after 440 ms.
      expect(state.shuffling, isFalse);
      expect(state.deck, isNot(equals(original)));
      expect(state.deck, unorderedEquals(original));
      state.turn(0);
      state.turn(0);
      expect(state.open, [0]);
      state.turn(state.deck.indexWhere((k) => k != state.deck.first));
      expect(state.open, hasLength(2));
      state.restart();
      state.start();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 441));
      state.turn(0);
      await tester.pump(const Duration(milliseconds: 400));
      expect(state.open, [0]);
    });
  }
}
