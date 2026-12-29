import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_discovery.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/optical_glass.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);
  test(
    'Offline filter cross product preserves profile, modes, counts and order',
    () async {
      await initialize();
      final profiles = Get.find<ProfileService>(),
          p = Get.find<ProgressService>();
      p.saveComicPosition('bahubali', 3);
      p.finishStoryReading('bahubali');
      final ids = [profiles.activeProfileId.value, 'empty-profile'];
      final keys = searchValues.keys.toList();
      var combinations = 0;
      for (final locale in LanguageService.supported) {
        Get.locale = locale;
        final index = DiscoveryIndex(allStories());
        for (final id in ids) {
          profiles.activeProfileId.value = id;
          final states = index.snapshot(p);
          for (final q in ['', 'bahu', 'zzzzzz']) {
            final base = index.find(q, const DiscoveryFilters(), states);
            for (final status in ReadingStatus.values) {
              for (int mask = 0; mask < (1 << keys.length); mask++) {
                final selected = {
                  for (int i = 0; i < keys.length; i++)
                    if ((mask & (1 << i)) != 0) keys[i],
                };
                final filter = DiscoveryFilters(
                  status: status,
                  values: selected,
                );
                final expected = base
                    .where(
                      (h) =>
                          states[h.item.story.id]!.matches(status) &&
                          (selected.isEmpty ||
                              selected.any(h.item.values.contains)),
                    )
                    .toList();
                for (final f in [
                  filter,
                  filter.withSort(true),
                  filter.withSort(true, reverse: true),
                ]) {
                  final hits = index.find(q, f, states);
                  if (f.alpha) {
                    expected.sort((a, b) {
                      final c = a.item.title.compareTo(b.item.title);
                      return c == 0
                          ? a.item.order.compareTo(b.item.order)
                          : f.descending
                          ? -c
                          : c;
                    });
                  }
                  if (hits.length != expected.length ||
                      !List.generate(
                        hits.length,
                        (i) =>
                            hits[i].item.story.id == expected[i].item.story.id,
                      ).every((e) => e)) {
                    fail('$id $locale $q $mask $status');
                  }
                  combinations++;
                }
              }
            }
          }
        }
      }
      profiles.activeProfileId.value = ids.first;
      debugPrint('$combinations query/profile/locale/status/value/sort cases');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  testWidgets('Floating story controls stay fixed for every story and theme', (
    tester,
  ) async {
    await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 600);
    addTearDown(tester.view.reset);
    for (final palette in AppColorTheme.values) {
      for (final story in allStories()) {
        await tester.pumpWidget(
          GetMaterialApp(
            key: ValueKey('${palette.name}-${story.id}'),
            locale: LanguageService.english,
            translations: AppTranslations(),
            theme: AppTheme.forLocale(
              LanguageService.english,
              palette.palette(false),
            ),
            home: BahubaliDetailScreen(storyOverride: story),
          ),
        );
        await tester.pumpAndSettle();
        final header = find.byType(ArtworkNavigation);
        final glass = find.descendant(
          of: header,
          matching: find.byType(OpticalGlass),
        );
        expect(glass, findsNWidgets(3));
        final start = tester.getRect(header);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.getRect(header), start);
        expect(tester.takeException(), isNull);
        debugPrint('Header ${palette.name} ${story.id}');
      }
    }
  });
}
