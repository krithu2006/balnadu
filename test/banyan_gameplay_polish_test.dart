import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_connection_board.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';

void main() {
  final records = banyanGroveCandidateRecords;

  test('matching varies subset and rows, with no straight matches', () {
    final session = GroveMatchSession(random: Random(45));
    Set<String>? previousSubset;
    for (var attempt = 0; attempt < 12; attempt++) {
      final (left, right, reverse) = session.next(records);
      final ids = left.map((r) => r.id).toSet();
      expect(left, hasLength(3));
      expect(ids, isNot(previousSubset));
      expect(right.map((r) => r.id), unorderedEquals(ids));
      expect(reverse, attempt.isOdd);
      expect(
        List.generate(left.length, (i) => left[i].id == right[i].id),
        everyElement(isFalse),
      );
      previousSubset = ids;
    }
    final two = records.take(2).toList();
    final first = session.next(two);
    final next = session.next(two);
    expect(first.$1, isNot(next.$1));
  });

  test(
    'assessment reentry varies each correct position and keeps taught IDs',
    () {
      final progress = BanyanGroveProgress(
        records: records,
        random: Random(12),
      );
      expect(progress.buildAssessment(), isEmpty);
      for (final record in records) {
        progress.markExplored(record.id);
      }
      final before = progress.buildAssessment();
      final after = progress.buildAssessment();
      expect(after, hasLength(records.length * 2));
      for (final question in after) {
        final previous = before.singleWhere(
          (q) =>
              q.recordId == question.recordId &&
              q.direction == question.direction,
        );
        expect(
          question.choices.indexOf(question.recordId),
          isNot(previous.choices.indexOf(question.recordId)),
        );
        expect(question.choices.every(progress.explored.contains), isTrue);
      }
    },
  );
}
