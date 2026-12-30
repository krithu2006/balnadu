import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_discovery.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

Finder keyed(String key) => find.byKey(ValueKey(key));
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  tearDown(Get.reset);
  for (final locale in LanguageService.supported) {
    testWidgets(
      'safe portrait extent and saved positions ${locale.languageCode}',
      (tester) async {
        await initialize();
        final p = Get.find<ProgressService>();
        Get.find<LanguageService>().currentLocale.value = locale;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
        for (final story in allStories()) {
          p.saveReaderPosition(story.id, 2);
          p.saveComicPosition(story.id, 2);
          for (final color in AppColorTheme.values) {
            for (final dark in [false, true]) {
              await tester.pumpWidget(const SizedBox());
              final palette = color.palette(dark);
              AppColors.palette = palette;
              tester.view.physicalSize = const Size(360, 740);
              await tester.pumpWidget(
                GetMaterialApp(
                  key: UniqueKey(),
                  locale: locale,
                  translations: AppTranslations(),
                  theme: AppTheme.forLocale(locale, palette),
                  home: BahubaliDetailScreen(storyOverride: story),
                ),
              );
              await tester.pumpAndSettle();
              final scroll = keyed('story_detail_scroll');
              final pos = tester
                  .state<ScrollableState>(
                    find
                        .descendant(
                          of: scroll,
                          matching: find.byType(Scrollable),
                        )
                        .first,
                  )
                  .position;
              final reason = '${story.id} ${color.name} dark=$dark';
              expect(pos.maxScrollExtent, closeTo(0, .01), reason: reason);
              for (final part in [
                'read_story',
                'read_comic',
                'heading',
                'hero_image',
              ]) {
                final rect = tester.getRect(keyed('story_detail_$part'));
                expect(
                  rect.bottom,
                  lessThanOrEqualTo(tester.getRect(scroll).bottom + .01),
                  reason: reason,
                );
                expect(
                  rect.top,
                  greaterThanOrEqualTo(tester.getRect(scroll).top - .01),
                  reason: reason,
                );
              }
              if (color == AppColorTheme.values.first) {
                await tester.drag(scroll, const Offset(0, -260));
                await tester.pumpAndSettle();
                expect(pos.pixels, 0);
                for (final size in const [
                  Size(390, 844),
                  Size(430, 932),
                  Size(820, 1180),
                  Size(320, 560),
                  Size(844, 390),
                ]) {
                  tester.view.physicalSize = size;
                  await tester.pumpAndSettle();
                  if (size.height >= 740) {
                    expect(
                      pos.maxScrollExtent,
                      closeTo(0, .01),
                      reason: '$reason $size',
                    );
                  } else {
                    pos.jumpTo(pos.maxScrollExtent);
                    await tester.pumpAndSettle();
                    expect(
                      tester.getRect(keyed('story_detail_read_comic')).bottom,
                      lessThanOrEqualTo(tester.getRect(scroll).bottom + .01),
                    );
                  }
                }
              }
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
    testWidgets('fixed back control and scoped results ${locale.languageCode}', (
      tester,
    ) async {
      await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          locale: locale,
          translations: AppTranslations(),
          theme: AppTheme.forLocale(
            locale,
            AppColorTheme.values.first.palette(false),
          ),
          home: const Scaffold(body: SearchTab()),
        ),
      );
      await tester.pumpAndSettle();
      final c = Get.find<SearchTabController>();
      final section = keyed('discover_section');
      expect(section, findsNothing);

      for (final f in [
        for (final status in ReadingStatus.values)
          DiscoveryFilters(status: status),
        DiscoveryFilters(values: {searchValues.keys.first}),
      ]) {
        c.library.value = f.count == 0;
        c.filters.value = f;
        await tester.pumpAndSettle();
        final index = DiscoveryIndex(allStories());
        final hits = index.find(
          '',
          f,
          index.snapshot(Get.find<ProgressService>()),
        );
        expect(keyed('discover_count'), findsNothing);
        expect(keyed('discover_search_field'), findsNothing);
        expect(keyed('discover_filter'), findsNothing);
        expect(keyed('discover_wordmark'), findsNothing);
        final rect = tester.getRect(section);
        final list = keyed('discover_scroll_view');
        tester
            .state<ScrollableState>(
              find
                  .descendant(of: list, matching: find.byType(Scrollable))
                  .first,
            )
            .position
            .jumpTo(0);
        // The translated filter chips animate into view when rebuilt offscreen.
        await tester.pumpAndSettle();
        expect(tester.getRect(list).top, lessThan(rect.top));
        if (hits.isNotEmpty) {
          final card = keyed('discover_story_${hits.first.item.story.id}');
          expect(tester.getRect(card).top, greaterThanOrEqualTo(rect.bottom));
          if (hits.length >= 8) {
            // Exercise real scrolling through the chip row, which may wrap.
            final drag = await tester.startGesture(tester.getCenter(list));
            var crossed = false;
            for (int step = 0; step < 13; step++) {
              await drag.moveBy(const Offset(0, -20));
              await tester.pump(const Duration(milliseconds: 40));
              expect(tester.getRect(section), rect);
              if (tester.getRect(card).contains(rect.center)) {
                crossed = true;
                break;
              }
            }
            await drag.up();
            await tester.pumpAndSettle();
            expect(
              crossed,
              isTrue,
              reason: '${f.status} must move behind the capsule',
            );
          }
        }
        await tester.fling(list, const Offset(0, -320), 1700);
        await tester.pumpAndSettle();
        expect(tester.getRect(section), rect);
      }
      c.filters.value = const DiscoveryFilters();
      for (final q in ['hombucha', 'zzzzzz']) {
        c.query.value = q;
        await tester.pumpAndSettle();
        expect(keyed('discover_search_field'), findsOneWidget);
        expect(
          c
              .index(locale.languageCode)
              .find(
                q,
                c.filters.value,
                c
                    .index(locale.languageCode)
                    .snapshot(Get.find<ProgressService>()),
              )
              .length,
          q == 'hombucha' ? 1 : 0,
        );
        expect(find.byKey(const ValueKey('discover_filter')), findsNothing);
      }
      await tester.tap(find.byTooltip(DiscoveryText.back.label));
      await tester.pumpAndSettle();
      expect(section, findsNothing);
    });
  }
}
