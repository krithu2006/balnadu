import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/comic_catalog.dart';
import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_discovery.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    await initialize();
    Get.locale = LanguageService.english;
    Get.addTranslations(AppTranslations().keys);
  });
  tearDown(Get.reset);
  test('A later reread has its own position even with a previous finish', () {
    final p = Get.find<ProgressService>();
    final index = DiscoveryIndex(allStories());
    final id = index.entries.first.story.id;
    p.finishStoryReading(id);
    p.saveReaderPosition(id, 1);
    final state = index.snapshot(p)[id]!;
    expect(state.prose.finished, isTrue);
    expect(state.prose.unfinished, isTrue);
    expect(
      state.prose.percent,
      (200 / index.entries.first.story.pages.length).round(),
    );
    expect(state.matches(ReadingStatus.completed), isTrue);
    expect(state.matches(ReadingStatus.reading), isTrue);
    p.finishStoryReading(id);
    expect(index.snapshot(p)[id]!.prose.unfinished, isFalse);
  });
  test(
    'Published stable IDs, Unicode, aliases and normalized relevance work offline',
    () {
      final active = allStories();
      Story fixture(String id) => Story(
        id: id,
        title: 'Ātma  study',
        description: 'New entry',
        coverImagePath: 'art',
        pages: active.first.pages,
      );
      final index = DiscoveryIndex([
        ...active,
        ...active,
        fixture('new'),
        fixture('gajakumara_muni'),
      ]);
      expect(index.entries.length, active.length + 1);
      final states = index.snapshot(null);
      List<String> search(String q) => index
          .find(q, const DiscoveryFilters(), states)
          .map((h) => h.item.story.id)
          .toList();
      expect(search('  A\u0304tma   STUDY ').first, 'new');
      expect(search('ＢＡＡＨＵＢＡＬＩ').first, 'bahubali');
      expect(search('parshwanath'), contains('parshvanath'));
      expect(search('Navkar'), contains('namokara_mantra_mahime'));
      expect(search('manatunga'), contains('bhaktamara_stotra'));
      expect(search('ahimsa'), contains('bahubali'));
      expect(search('xyz-no-hit'), isEmpty);
      expect(search(''), isNot(contains('gajakumara_muni')));
      expect(canonicalQuery('ಕಥೆ'), isNot(canonicalQuery('ಕಥಾ')));
      for (final locale in LanguageService.supported) {
        Get.locale = locale;
        final localized = DiscoveryIndex(allStories());
        for (final item in localized.entries) {
          final exact = localized.find(
            item.story.title,
            const DiscoveryFilters(),
            localized.snapshot(null),
          );
          expect(exact.first.item.story.id, item.story.id);
          expect(item.story.coverImagePath, isNotEmpty);
          expect(item.story.description, isNotEmpty);
        }
      }
    },
  );
  test(
    'Each story has independent first, partial, last and finish states in both modes',
    () {
      final p = Get.find<ProgressService>();
      final index = DiscoveryIndex(allStories());
      for (final item in index.entries) {
        final id = item.story.id;
        ReadingState state() => index.snapshot(p)[id]!;
        expect(state().matches(ReadingStatus.unread), isTrue);
        expect(item.comicLength, actualComicPageCount(item.story));
        expect(item.comicLength, greaterThan(0));
        expect(valueScenes[id], isNotEmpty);
        for (final entry in valueScenes[id]!.entries) {
          expect(searchValues, contains(entry.key));
          expect(entry.value, inInclusiveRange(1, item.story.pages.length));
        }
        p.recordStoryOpened(storyId: id);
        expect(state().prose.current, 1);
        expect(state().prose.percent, inInclusiveRange(1, 99));
        expect(state().comic.started, isFalse);
        expect(state().matches(ReadingStatus.unread), isFalse);
        p.recordStoryOpened(storyId: id, comic: true);
        p.saveReaderPosition(id, 2);
        p.saveComicPosition(id, 1);
        expect(state().prose.percent, (300 / item.story.pages.length).round());
        expect(state().comic.percent, (200 / item.comicLength).round());
        expect(state().prose.unfinished && state().comic.unfinished, isTrue);
        p.saveReaderPosition(id, item.story.pages.length - 1);
        expect(state().matches(ReadingStatus.completed), isFalse);
        expect(state().prose.percent, 99);
        p.finishStoryReading(id);
        expect(state().matches(ReadingStatus.reading), isTrue);
        expect(state().matches(ReadingStatus.completed), isTrue);
        expect(state().prose.unfinished, isFalse);
        expect(state().comic.unfinished, isTrue);
        p.clearComicPosition(id);
        p.recordComicCompleted(storyId: id);
        expect(state().matches(ReadingStatus.reading), isFalse);
        expect(state().prose.finished && state().comic.finished, isTrue);
      }
      final restored = ProgressService();
      expect(
        index.find(
          '',
          const DiscoveryFilters(status: ReadingStatus.completed),
          index.snapshot(p),
        ),
        hasLength(index.entries.length),
      );
      expect(
        index
            .snapshot(restored)
            .values
            .every((s) => s.matches(ReadingStatus.unread)),
        isTrue,
      );
    },
  );
  test(
    'Comic-only completion, legacy time and child ownership remain independent',
    () async {
      final p = Get.find<ProgressService>();
      final profiles = Get.find<ProfileService>();
      final initial = profiles.activeProfileId.value;
      final index = DiscoveryIndex(allStories());
      final id = index.entries.first.story.id;
      p.recordComicCompleted(storyId: id);
      expect(index.snapshot(p)[id]!.comic.finished, isTrue);
      expect(index.snapshot(p)[id]!.prose.started, isFalse);
      final other = index.entries.last.story.id;
      p.storyReadingSecondsByStory[other] = 2;
      expect(index.snapshot(p)[other]!.matches(ReadingStatus.unread), isFalse);
      expect(index.snapshot(p)[other]!.matches(ReadingStatus.reading), isFalse);
      profiles.activeProfileId.value = 'second';
      expect(index.snapshot(p)[id]!.matches(ReadingStatus.unread), isTrue);
      profiles.activeProfileId.value = initial;
      expect(index.snapshot(p)[id]!.comic.finished, isTrue);
    },
  );
  test(
    'AND across query, status and values, OR within values, unique and sorted',
    () {
      final p = Get.find<ProgressService>();
      final index = DiscoveryIndex(allStories());
      p.saveComicPosition('bahubali', 3);
      final states = index.snapshot(p);
      const f = DiscoveryFilters(
        values: {'Ahimsa', 'Forgiveness'},
        alpha: true,
      );
      final hits = index.find('', f, states);
      final names = hits.map((h) => h.item.title).toList();
      expect(names, orderedEquals([...names]..sort()));
      expect(
        hits.map((h) => h.item.story.id).toSet(),
        valueScenes.keys
            .where((id) => valueScenes[id]!.keys.any(f.values.contains))
            .toSet(),
      );
      expect(hits.where((h) => h.item.story.id == 'bahubali'), hasLength(1));
      expect(
        index.find('bahu', f.withStatus(ReadingStatus.reading), states),
        hasLength(1),
      );
      expect(
        index.find('bahu', f.withStatus(ReadingStatus.unread), states),
        isEmpty,
      );
      expect(f.count, 3);
    },
  );
}
