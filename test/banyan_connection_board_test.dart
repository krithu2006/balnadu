import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/connection_board.dart';

void main() {
  testWidgets('tap matching preserves wrong attempts and supports undo', (
    tester,
  ) async {
    final attempts = <String>[];
    const pairs = [
      GrovePair(id: 'a', name: 'First', picture: 'Shape A'),
      GrovePair(id: 'b', name: 'Second', picture: 'Shape B'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GroveConnectionBoard(
            pairs: pairs,
            onAttempt: (a, b, correct) => attempts.add('$a-$b-$correct'),
            selectedMessage: 'Selected',
            correctMessage: 'Connected',
            retryMessage: 'Try again',
            undoLabel: 'Undo',
            matchedDescription: (name, picture) =>
                '$name connected to $picture',
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('grove-name-a')));
    await tester.tap(find.byKey(const ValueKey('grove-picture-b')));
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('grove-picture-a')));
    await tester.pump();
    expect(find.text('Connected'), findsOneWidget);
    expect(
      find.bySemanticsLabel('First connected to Shape A'),
      findsNWidgets(2),
    );
    expect(attempts, ['a-b-false', 'a-a-true']);
    await tester.tap(find.byKey(const ValueKey('grove-undo')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('grove-name-a')));
    await tester.tap(find.byKey(const ValueKey('grove-picture-a')));
    await tester.pump();
    expect(attempts.last, 'a-a-true');
  });
}
