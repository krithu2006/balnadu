import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'grove_content.dart';

/// Slots 2–6 are reserved for future approved content and artwork.
const groveRegionIds = [
  banyanFirstRegionId,
  'forest-region-02',
  'forest-region-03',
  'forest-region-04',
  'forest-region-05',
  'forest-region-06',
];

class GroveRegion {
  GroveRegion({
    required this.id,
    required Iterable<BanyanGroveRecord> availableRecords,
  }) : records = List.unmodifiable(
         availableRecords.where((record) => record.regionId == id).toList()
           ..sort((a, b) => a.sequence.compareTo(b.sequence)),
       ) {
    final seed = id.codeUnits.fold(
      17,
      (value, unit) => (value * 31 + unit) & 0x7fffffff,
    );
    trailChoices = List.unmodifiable([...records]..shuffle(math.Random(seed)));
  }

  final String id;
  final List<BanyanGroveRecord> records;
  late final List<BanyanGroveRecord> trailChoices;

  Offset anchor(
    BanyanGroveRecord record, {
    required bool wide,
    required bool compact,
    bool trail = false,
  }) {
    if (!wide && !compact) {
      return trail ? record.trailAnchor : record.stationAnchor;
    }
    final index = records.indexOf(record);
    if (index < 0) throw ArgumentError.value(record.id, 'record');
    if (wide) {
      final x = 0.02 + (index + 0.5) * 0.96 / records.length;
      final y = index.isEven ? (trail ? 0.56 : 0.44) : (trail ? 0.32 : 0.25);
      return Offset(x, y);
    }
    final rows = (records.length / 2).ceil();
    final y = rows == 1 ? 0.49 : 0.74 - 0.50 * (index ~/ 2) / (rows - 1);
    return Offset(index.isEven ? 0.25 : 0.75, y);
  }
}
