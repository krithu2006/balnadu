import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_content.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_learning.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';

void main() {
  test('24 synthetic records form six independently navigable regions', () {
    final template = banyanGroveCandidateRecords.first;
    final records = List.generate(
      24,
      (index) => BanyanGroveRecord(
        id: 'fixture-$index',
        regionId: groveRegionIds[index ~/ 4],
        sequence: index + 1,
        name: ('Fixture $index', 'Fixture $index', 'Fixture $index'),
        shortName: template.shortName,
        lanchhana: template.lanchhana,
        sentence: template.sentence,
        featureHint: template.featureHint,
        featureLabel: template.featureLabel,
        assetPath: template.assetPath,
        mechanic: template.mechanic,
        mechanicPrompt: template.mechanicPrompt,
        mechanicHint: template.mechanicHint,
        spotlight: template.spotlight,
        stationAnchor: Offset(0.2 + (index % 4) * 0.2, 0.5),
        trailAnchor: Offset(0.2 + (index % 4) * 0.2, 0.7),
        aspectRatio: template.aspectRatio,
      ),
    );

    for (final id in groveRegionIds) {
      final region = GroveRegion(id: id, availableRecords: records.reversed);
      expect(region.records, hasLength(4));
      expect(region.trailChoices, unorderedEquals(region.records));
      expect(
        region.trailChoices,
        GroveRegion(id: id, availableRecords: records).trailChoices,
      );
      expect(
        region.records
            .map((record) => region.anchor(record, wide: true, compact: false))
            .toSet(),
        hasLength(4),
      );
      expect(
        region.records
            .map(
              (record) => region.anchor(
                record,
                wide: false,
                compact: true,
                trail: true,
              ),
            )
            .toSet(),
        hasLength(4),
      );
      final progress = BanyanGroveProgress(records: region.records);
      expect(progress.buildAssessment(), isEmpty);
      for (final record in region.records) {
        progress.markExplored(record.id);
      }
      expect(progress.buildAssessment(), hasLength(8));
    }
  });

  test('ordinals cover late regions and Hindi oblique agreement', () {
    expect(banyanOrdinal(11).$1, '11th');
    expect(banyanOrdinal(23).$1, '23rd');
    expect(banyanOrdinal(24).$2, '24ನೇ');
    expect(banyanOrdinal(24).$3, 'चौबीसवाँ');
    expect(banyanHindiOrdinalOblique(4), 'चौथे');
    expect(banyanHindiOrdinalOblique(24), 'चौबीसवें');
  });
}
