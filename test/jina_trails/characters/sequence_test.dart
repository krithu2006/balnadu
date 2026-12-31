import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

import '../../../tool/jina_trails/review_sequence.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('films end on the last requested chapter at 24, 30 and 60 Hz', () async {
    final library = CharacterLibrary();
    final items = await TrailItems.load();
    addTearDown(library.close);
    addTearDown(items.dispose);

    for (final animal in TrailAnimal.values) {
      for (final hz in [24, 30, 60]) {
        final actor = await TrailCharacter.load(library, animal);
        final sequence = ReviewSequence(actor, items);
        final visited = <TrailMotion>[];
        try {
          final count = sequence.frameCount(hz);
          sequence.start();
          for (var i = 0; i < count; i++) {
            if (sequence.finished) fail('Extra frame $i for $animal at $hz Hz');
            if (visited.length <= sequence.index) visited.add(actor.motion);
            actor.update(1 / hz);
          }
          expect(sequence.finished, isTrue, reason: '$animal at $hz Hz');
          expect(visited, sequence.shots);
          expect(visited.toSet(), actor.motions.keys.toSet());
          expect(actor.attachment, isNull);
          expect(actor.facing, TrailFacing.right);
        } finally {
          sequence.dispose();
        }
      }
    }
    expect(library.residentCount, 0);
  });
}
