import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/learning.dart';

void main() {
  test(
    'teaching gates choices and recall, with revision in both directions',
    () {
      final learning = BanyanLearning(random: Random(7));
      expect(banyanReligiousContentApprovedV1, isFalse);
      expect(learning.recap(), isEmpty);
      learning.teach('fixture_a');
      expect(learning.recalledBothWays('fixture_a'), isFalse);
      expect(learning.question('fixture_b', RecallDirection.forward), isNull);
      expect(learning.question('fixture_a', RecallDirection.forward), isNull);
      for (final record in banyanFixtureRecords) {
        learning.teach(record.id);
      }
      expect(learning.recap(), hasLength(8));
      final forward = learning.question('fixture_a', RecallDirection.forward)!;
      expect(
        learning.question('fixture_a', RecallDirection.forward, choiceCount: 1),
        isNull,
      );
      expect(
        learning.answer(forward, 'fixture_a', assistedAttempt: true),
        isTrue,
      );
      expect(learning.forwardCorrect, isEmpty);
      expect(learning.assisted, contains('fixture_a.forward'));
      expect(learning.answer(forward, 'fixture_b'), isFalse);
      expect(learning.revision, contains('fixture_a'));
      expect(learning.answer(forward, 'fixture_a'), isTrue);
      expect(learning.revision, contains('fixture_a'));
      final reverse = learning.question('fixture_a', RecallDirection.reverse)!;
      expect(learning.answer(reverse, 'fixture_a'), isTrue);
      expect(learning.recalledBothWays('fixture_a'), isTrue);
      expect(learning.revision, isEmpty);
      expect(learning.nextInSequence('fixture_a'), 'fixture_b');
    },
  );

  test('profile checkpoint restores only valid taught data', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var current = true;
    final store = BanyanLearningStore(prefs, 'child', () => current);
    final learning = BanyanLearning()
      ..teach('fixture_a')
      ..teach('fixture_b');
    learning.answer(
      learning.question('fixture_a', RecallDirection.forward)!,
      'fixture_a',
      assistedAttempt: true,
    );
    expect(await store.save(learning), isTrue);
    final restored = BanyanLearning();
    await store.load(restored);
    expect(restored.taught, {'fixture_a', 'fixture_b'});
    expect(restored.attempted, {'fixture_a.forward'});
    expect(restored.assisted, {'fixture_a.forward'});
    restored.restore({
      'version': 1,
      'taught': ['fixture_a', 'unknown'],
      'forward': ['fixture_b'],
      'reverse': [],
      'revision': [],
    });
    expect(restored.taught, {'fixture_a'});
    expect(restored.forwardCorrect, isEmpty);
    current = false;
    expect(await store.save(restored), isFalse);
  });

  test(
    'checkpoints do not cross profile or account space boundaries',
    () async {
      SharedPreferences.setMockInitialValues({
        'cloud_sync_active_space_v1': 'one',
      });
      final prefs = await SharedPreferences.getInstance();
      final first = BanyanLearningStore(prefs, 'child-a', () => true);
      expect(await first.save(BanyanLearning()..teach('fixture_a')), isTrue);
      final otherProfile = BanyanLearning();
      await BanyanLearningStore(
        prefs,
        'child-b',
        () => true,
      ).load(otherProfile);
      expect(otherProfile.taught, isEmpty);
      await prefs.setString('cloud_sync_active_space_v1', 'two');
      expect(await first.save(BanyanLearning()..teach('fixture_b')), isFalse);
      final otherSpace = BanyanLearning();
      await BanyanLearningStore(prefs, 'child-a', () => true).load(otherSpace);
      expect(otherSpace.taught, isEmpty);
    },
  );
}
