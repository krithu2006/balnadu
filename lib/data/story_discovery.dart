import 'package:get/get.dart';
import 'package:unorm_dart/unorm_dart.dart' as unicode;
import '../models/story.dart';
import '../services/progress_service.dart';
import 'comic_catalog.dart';
import 'discovery_text.dart';
import 'retired_story_history.dart';
import 'search_taxonomy.dart';

// Keep Indic vowel signs and viramas. Fold Latin transliteration accents only.
final _accents = RegExp(r'[\u0300-\u036f\u200b-\u200d]');
final _breaks = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
String canonicalQuery(String input) => unicode
    .nfd(unicode.nfkc(input).toLowerCase())
    .replaceAll(_accents, '')
    .replaceAll(_breaks, ' ')
    .trim();

enum ReadingStatus {
  any(DiscoveryText.any),
  unread(DiscoveryText.unread),
  reading(DiscoveryText.reading),
  completed(DiscoveryText.completed);

  const ReadingStatus(this.text);
  final DiscoveryText text;
}

class DiscoveryFilters {
  const DiscoveryFilters({
    this.status = ReadingStatus.any,
    this.values = const {},
    this.alpha = false,
    this.descending = false,
  });
  final ReadingStatus status;
  final Set<String> values;
  final bool alpha, descending;
  int get count =>
      (status == ReadingStatus.any ? 0 : 1) + values.length + (alpha ? 1 : 0);
  DiscoveryFilters withStatus(ReadingStatus next) => DiscoveryFilters(
    status: next,
    values: values,
    descending: descending,
    alpha: alpha,
  );
  DiscoveryFilters withSort(bool next, {bool reverse = false}) =>
      DiscoveryFilters(
        status: status,
        values: values,
        alpha: next,
        descending: next && reverse,
      );
  DiscoveryFilters toggle(String id) {
    final next = {...values};
    if (!next.remove(id)) next.add(id);
    return DiscoveryFilters(
      status: status,
      values: Set.unmodifiable(next),
      descending: descending,
      alpha: alpha,
    );
  }
}

class ModeReading {
  const ModeReading(
    this.length, {
    this.position,
    this.opened = false,
    this.finished = false,
  });
  final int length;
  final int? position;
  final bool opened, finished;
  bool get started => finished || opened || position != null;
  bool get unfinished =>
      length > 0 && started && (!finished || position != null);
  // A saved index denotes the current page. Finish is a separate reader event.
  int get current => length <= 0 ? 0 : ((position ?? 0) + 1).clamp(1, length);
  int get percent => finished && !unfinished
      ? 100
      : unfinished
      ? (100 * current / length).round().clamp(1, 99)
      : 0;
}

class ReadingState {
  const ReadingState(this.prose, this.comic, {this.legacy = false});
  final ModeReading prose, comic;
  final bool legacy;
  bool matches(ReadingStatus status) => switch (status) {
    ReadingStatus.any => true,
    ReadingStatus.unread => !legacy && !prose.started && !comic.started,
    ReadingStatus.reading => prose.unfinished || comic.unfinished,
    ReadingStatus.completed => prose.finished || comic.finished,
  };
}

const _spellings = <String, List<String>>{
  'bahubali': ['baahubali', 'bahubali', 'gomateshwara', 'gommateshvara'],
  'shravanabelagola': [
    'shravana belagola',
    'sravanabelagola',
    'shravanabelagola',
  ],
  'parshvanath': ['parshvanatha', 'parshwanath', 'parsvanatha', 'parshvanath'],
  'chanakya_muni': ['chanakya muni', 'chaanakya', 'chanakya'],
  'vidyucchora': ['vidyuchora', 'vidyucchora'],
  'padmavathi_hombucha': ['padmavati', 'padmavathi', 'hombuja', 'hombucha'],
};

class IndexedStory {
  IndexedStory(this.story, this.order)
    : comicLength = actualComicPageCount(story);
  final Story story;
  final int order, comicLength;
  Set<String> get values =>
      (valueScenes[story.id]?.keys ?? const <String>[]).toSet();
  late final String title = canonicalQuery(story.title);
  late final String short = canonicalQuery(story.displayTitle);
  late final List<String> names = [
    ...?_spellings[story.id],
    ...?storySearchAliases[story.id],
    ...story.characters,
    for (final tag in characterTags)
      if (story.characters.contains(tag.id)) tag.labelKey.tr,
  ].map(canonicalQuery).toList();
  late final String metadata = canonicalQuery(
    [
      story.description,
      story.subtitle,
      story.cardDescription,
      story.location,
      for (final id in values) ...[
        id,
        searchValues[id]!.label,
        searchValues[id]!.explanation,
        searchValues[id]!.name.$1,
        searchValues[id]!.meaning.$1,
      ],
      ...story.virtues,
      for (final tag in virtueTags)
        if (story.virtues.contains(tag.id)) tag.labelKey.tr,
    ].join(' '),
  );
  late final String combined = [title, short, ...names, metadata].join(' ');
  int? rank(String q) {
    if (q.isEmpty || q == title || q == short) return 0;
    if (title.startsWith(q) || short.startsWith(q)) return 1;
    if (title.contains(q) || short.contains(q) || names.contains(q)) return 2;
    if (names.any((n) => n.contains(q))) return 3;
    if (metadata.contains(q)) return 4;
    return q.contains(' ') && q.split(' ').every(combined.contains) ? 5 : null;
  }
}

typedef SearchHit = ({IndexedStory item, ReadingState reading, int rank});

/// One localized catalogue per language. Progress is read separately so saved
/// reader changes take effect immediately without rebuilding text indexes.
class DiscoveryIndex {
  DiscoveryIndex(Iterable<Story> active) {
    final seen = <String>{};
    for (final s in active) {
      if (s.id.isEmpty ||
          isRetiredStory(s.id) ||
          s.title.trim().isEmpty ||
          !seen.add(s.id)) {
        continue;
      }
      final item = IndexedStory(s, entries.length);
      if (s.pages.isNotEmpty || item.comicLength > 0) entries.add(item);
    }
  }
  final entries = <IndexedStory>[];
  Map<String, ReadingState> snapshot(ProgressService? p) {
    final marks = p?.readingEvidence ?? const <String>{};
    final legacy = p?.all.map((e) => e.storyId).toSet() ?? const <String>{};
    final result = <String, ReadingState>{};
    for (final e in entries) {
      final id = e.story.id;
      result[id] = ReadingState(
        ModeReading(
          e.story.pages.length,
          position: p?.readerPositions[id],
          opened: marks.contains('s:$id'),
          finished: marks.contains('done:s:$id'),
        ),
        ModeReading(
          e.comicLength,
          position: p?.comicPositions[id],
          opened: marks.contains('c:$id'),
          finished: marks.contains('done:c:$id'),
        ),
        // A time total without a position could be a legacy finish. It
        // excludes unread, but supplies neither a page nor a completion.
        legacy:
            legacy.contains(id) ||
            (p?.readingSecondsFor(id) ?? 0) > 0 ||
            (p?.storyReadingSecondsFor(id) ?? 0) > 0 ||
            (p?.comicReadingSecondsFor(id) ?? 0) > 0,
      );
    }
    return result;
  }

  List<SearchHit> find(
    String query,
    DiscoveryFilters filters,
    Map<String, ReadingState> states, {
    Set<String> tags = const {},
  }) {
    final q = canonicalQuery(query);
    final hits = <SearchHit>[];
    for (final item in entries) {
      final story = item.story;
      final state = states[story.id]!;
      if (!state.matches(filters.status)) continue;
      if (filters.values.isNotEmpty &&
          !item.values.any(filters.values.contains)) {
        continue;
      }
      if (tags.isNotEmpty &&
          ![...story.characters, ...story.virtues].any(tags.contains)) {
        continue;
      }
      final rank = item.rank(q);
      if (rank != null) hits.add((item: item, reading: state, rank: rank));
    }
    hits.sort((a, b) {
      final order = filters.alpha
          ? (filters.descending ? -1 : 1) * a.item.title.compareTo(b.item.title)
          : a.rank.compareTo(b.rank);
      return order != 0 ? order : a.item.order.compareTo(b.item.order);
    });
    return hits;
  }
}
