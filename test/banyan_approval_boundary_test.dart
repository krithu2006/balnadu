import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/access.dart';

void main() {
  test('unapproved religious edition cannot be enabled by review flags', () {
    expect(banyanReligiousContentApproved, isFalse);
    expect(lanchhanaReview, isFalse);
  });
}
