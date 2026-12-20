import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_config.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('review flags expose only their eligible record sets', () async {
    expect(banyanReligiousContentApproved, isFalse);
    expect(banyanApprovedRecordIds, isEmpty);
    final records = activeBanyanGroveRecords;
    if (!banyanPrivateReview) {
      expect(records, isEmpty);
      return;
    }
    expect(records.take(4).map((r) => r.id), banyanPrivateReviewRecordIds);
    if (!banyanExpansionReview) {
      expect(records, hasLength(4));
      return;
    }
    expect(records.map((r) => r.sequence), [
      for (var n = 1; n <= 24; n++)
        if (n != 15) n,
    ]);
    expect(records.map((r) => r.regionId).toSet(), groveRegionIds.toSet());
    for (final record in records) {
      final config = groveStationConfigFor(record);
      expect(config.recordId, record.id);
      await rootBundle.load(record.assetPath);
      await rootBundle.load(config.backgroundAsset);
    }
    expect(
      groveStationConfigFor(
        records.singleWhere((r) => r.sequence == 7),
      ).category,
      LanchhanaCategory.traditional,
    );
  });
}
