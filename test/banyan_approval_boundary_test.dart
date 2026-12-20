import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/learning.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/access.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/catalog.dart';

void main() {
  test('unapproved religious edition cannot be enabled by review flags', () {
    expect(banyanReligiousContentApproved, isFalse);
    expect(banyanReligiousContentApprovedV1, banyanReligiousContentApproved);
    expect(banyanApprovedRecordIds, isEmpty);
    expect(lanchhanaReview, isFalse);
  });

  test('first four catalog records keep decided display names and pending state', () {
    final firstFour = forestCatalog.take(4).toList();
    expect(firstFour.map((r) => r.id), [
      'adinatha',
      'ajitanatha',
      'sambhavanatha',
      'abhinandana',
    ]);
    expect(firstFour.every((r) => r.approval == ForestApproval.ownerReviewPending), isTrue);
    expect(firstFour.map((r) => r.name.$1), [
      'Rishabhanatha (Adinatha)',
      'Ajitanatha',
      'Sambhavanatha',
      'Abhinandananatha',
    ]);
    expect(firstFour.map((r) => r.name.$2), [
      'ಋಷಭನಾಥರು (ಆದಿನಾಥರು)',
      'ಅಜಿತನಾಥರು',
      'ಸಂಭವನಾಥರು',
      'ಅಭಿನಂದನನಾಥರು',
    ]);
    expect(firstFour.map((r) => r.name.$3), [
      'ऋषभनाथ (आदिनाथ)',
      'अजितनाथ',
      'संभवनाथ',
      'अभिनंदननाथ',
    ]);
  });
}
