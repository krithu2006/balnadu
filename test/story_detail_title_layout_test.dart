import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/comic_catalog.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('visible artwork spacing and action clearance on phones', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    addTearDown(Get.reset);
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    Get.put(ProgressService());
    Get.put(ParentService());
    for (final viewport in [
      const Size(320, 740),
      const Size(360, 780),
      const Size(390, 844),
      const Size(430, 932),
    ]) {
      tester.view.physicalSize = viewport;
      for (final story in allStories()) {
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            theme: AppTheme.forLocale(
              LanguageService.english,
              AppPalette.light,
            ),
            home: BahubaliDetailScreen(storyOverride: story),
          ),
        );
        await tester.pumpAndSettle();
        final artwork = tester.getRect(
          find.byKey(const ValueKey('story_detail_hero_image')),
        );
        final title = tester.getRect(
          find.byKey(const ValueKey('story_detail_heading')),
        );
        final scroll = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pumpAndSettle();
        final action = tester.getRect(
          find.byKey(const ValueKey('story_detail_read_story')),
        );
        final comic = tester.getRect(
          find.byKey(const ValueKey('story_detail_read_comic')),
        );
        final nav = tester.getRect(find.byType(GlassNavCluster));
        expect(artwork.height, greaterThan(0), reason: story.id);
        expect(
          title.top - artwork.bottom,
          inInclusiveRange(0, 100),
          reason: '${story.id} at $viewport',
        );
        expect(action.bottom, lessThanOrEqualTo(nav.top), reason: story.id);
        expect(comic.bottom, lessThanOrEqualTo(nav.top), reason: story.id);
        expect(tester.takeException(), isNull, reason: story.id);
      }
    }
  });

  testWidgets('story detail fits every story, locale, and theme', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    addTearDown(Get.reset);
    await Get.putAsync(() => ProfileService().init());
    final language = await Get.putAsync(() => LanguageService().init());
    Get.put(ProgressService());
    Get.put(ParentService());

    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 48);
    tester.view.padding = const FakeViewPadding(top: 28);
    addTearDown(tester.view.resetSystemGestureInsets);
    addTearDown(tester.view.resetPadding);

    final storyIds = allStories().map((story) => story.id);
    const palettes = [AppPalette.light, AppPalette.dark];
    const viewports = [
      Size(320, 560),
      Size(320, 640),
      Size(390, 844),
      Size(430, 932),
      Size(844, 390),
      Size(600, 960),
      Size(800, 1280),
      Size(768, 1024),
      Size(820, 1180),
      Size(834, 1194),
      Size(1024, 768),
    ];
    for (final viewport in viewports) {
      tester.view.physicalSize = viewport;
      for (final palette in palettes) {
        for (final locale in LanguageService.supported) {
          language.currentLocale.value = locale;
          for (final storyId in storyIds) {
            await tester.pumpWidget(
              GetMaterialApp(
                translations: AppTranslations(),
                locale: locale,
                fallbackLocale: LanguageService.english,
                theme: AppTheme.forLocale(locale, palette),
                home: BahubaliDetailScreen(storyOverride: storyForId(storyId)),
              ),
            );
            await tester.pumpAndSettle();

            final story = storyForId(storyId);
            final appBarTitle = tester.widget<Text>(
              find.byKey(const ValueKey('story_detail_appbar_title')),
            );
            expect(appBarTitle.data, storyDetailAppBarTitle(story));
            expect(appBarTitle.maxLines, isNull);
            expect(appBarTitle.overflow, TextOverflow.visible);

            final heading = tester.widget<Text>(
              find.byKey(const ValueKey('story_detail_heading')),
            );
            expect(heading.data, storyDetailDisplayTitle(story));
            expect(heading.maxLines, isNull);
            expect(heading.overflow, isNull);

            final subtitleFinder = find.byKey(
              const ValueKey('story_detail_subtitle'),
            );
            final subtitle = BahubaliTitleParts.fromStory(story).subtitle;
            if (subtitle.isEmpty) {
              expect(subtitleFinder, findsNothing);
            } else {
              final subtitleText = tester.widget<Text>(subtitleFinder);
              expect(subtitleText.data, subtitle);
              expect(subtitleText.maxLines, isNull);
              expect(subtitleText.overflow, isNull);
            }

            final scrollable = find.byType(Scrollable);
            if (scrollable.evaluate().isNotEmpty) {
              final position = tester
                  .state<ScrollableState>(scrollable.first)
                  .position;
              position.jumpTo(position.maxScrollExtent);
              await tester.pumpAndSettle();
            }
            final dock = tester.getRect(
              find.byKey(const ValueKey('nav_home_profile_glass')),
            );
            for (final id in [
              'story_detail_read_story',
              'story_detail_read_comic',
            ]) {
              final action = find.byKey(ValueKey(id));
              expect(action.hitTestable(), findsOneWidget);
              expect(
                tester.getRect(action).bottom,
                lessThanOrEqualTo(dock.top - 8),
              );
            }
            expect(
              tester.takeException(),
              isNull,
              reason:
                  '$storyId at ${viewport.width}dp in ${locale.languageCode}, ${palette.brightness.name}',
            );
          }
        }
      }
    }
  });

  testWidgets('story detail language menu opens, selects, and dismisses', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    addTearDown(Get.reset);
    await Get.putAsync(() => ProfileService().init());
    final language = await Get.putAsync(() => LanguageService().init());
    Get.put(ProgressService());
    Get.put(ParentService());

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        fallbackLocale: LanguageService.english,
        theme: AppTheme.forLocale(LanguageService.english, AppPalette.dark),
        home: BahubaliDetailScreen(storyOverride: storyForId('parshvanath')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('story_detail_language_picker')),
    );
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिंदी'), findsOneWidget);
    expect(find.text('ಕನ್ನಡ'), findsOneWidget);

    await tester.tap(find.text('ಕನ್ನಡ'));
    await tester.pumpAndSettle();
    expect(language.currentLocale.value.languageCode, 'kn');
    expect(find.text('English'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('story_detail_language_picker')),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 220));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsNothing);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.kannada,
        fallbackLocale: LanguageService.english,
        theme: AppTheme.forLocale(LanguageService.kannada, AppPalette.light),
        home: BahubaliDetailScreen(storyOverride: storyForId('parshvanath')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('story_detail_language_picker')),
    );
    await tester.pumpAndSettle();
    expect(find.text('ಕನ್ನಡ'), findsOneWidget);
    await tester.tap(find.text('हिंदी'));
    await tester.pumpAndSettle();
    expect(language.currentLocale.value.languageCode, 'hi');

    await tester.tap(
      find.byKey(const ValueKey('story_detail_language_picker')),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 220));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsNothing);
  });

  test('story details use their supplied hero artwork', () {
    expect(
      storyDetailHeroPath(storyForId('bahubali')),
      'assets/stories/bahubali/hero.png',
    );
    expect(
      storyDetailHeroPath(storyForId('shravanabelagola')),
      'assets/stories/shravanabelagola/hero.jpg',
    );
    expect(
      storyDetailHeroPath(storyForId('parshvanath')),
      'assets/stories/parshvanath/hero.png',
    );
  });

  testWidgets('every story-detail hero resolves from the asset bundle', (
    tester,
  ) async {
    for (final storyId in allStories().map((story) => story.id)) {
      final bytes = await rootBundle.load(
        storyDetailArtworkPath(storyForId(storyId)),
      );
      expect(bytes.lengthInBytes, greaterThan(0), reason: storyId);
    }
  });

  testWidgets(
    'story detail restores progress with both actions clear of the dock',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Get.testMode = true;
      Get.reset();
      addTearDown(Get.reset);
      final language = Get.put(LanguageService());
      final progress = Get.put(ProgressService());
      Get.put(ParentService());

      for (final viewport in const [
        Size(320, 640),
        Size(360, 740),
        Size(390, 844),
      ]) {
        tester.view.physicalSize = viewport;
        for (final palette in [AppPalette.light, AppPalette.dark]) {
          for (final locale in LanguageService.supported) {
            language.currentLocale.value = locale;
            for (final storyId in [
              'bahubali',
              'shravanabelagola',
              'parshvanath',
            ]) {
              final story = storyForId(storyId);
              progress.readerPositions.clear();
              progress.comicPositions.clear();
              await tester.pumpWidget(
                GetMaterialApp(
                  translations: AppTranslations(),
                  locale: locale,
                  fallbackLocale: LanguageService.english,
                  theme: AppTheme.forLocale(locale, palette),
                  home: BahubaliDetailScreen(storyOverride: story),
                ),
              );
              await tester.pumpAndSettle();
              expect(
                find.byKey(const ValueKey('story_detail_resume_progress')),
                findsNothing,
              );
              expect(find.text('read_story'.tr), findsOneWidget);
              expect(find.text('read_comic'.tr), findsOneWidget);

              final storyPosition = story.pages.length > 1 ? 1 : 0;
              final comicPosition = story.comicPageCount > 1 ? 1 : 0;
              progress.readerPositions[story.id] = storyPosition;
              progress.comicPositions[story.id] = comicPosition;
              await tester.pumpAndSettle();

              final storyPercent =
                  (((storyPosition + 1) / story.pages.length) * 100).round();
              final comicPercent =
                  (((comicPosition + 1) / actualComicPageCount(story)) * 100)
                      .round();
              expect(find.text('continue_reading'.tr), findsNWidgets(2));
              // Prose is chapterless, so the story line names the scene
              // reached rather than a chapter that is always 1. The comic
              // line below still uses its own chapter-free page wording.
              expect(
                find.text(
                  '${'resume_at_scene'.trParams({'n': '${storyPosition + 1}', 'total': '${story.pages.length}'})} • $storyPercent%',
                ),
                findsOneWidget,
              );
              expect(
                find.text(
                  'comic_progress_detail'.trParams({
                    'n': '${comicPosition + 1}',
                    'percent': '$comicPercent',
                  }),
                ),
                findsOneWidget,
              );
              expect(
                find.byKey(const ValueKey('story_detail_resume_progress')),
                findsNWidgets(2),
              );
              final scroll = tester
                  .state<ScrollableState>(find.byType(Scrollable))
                  .position;
              scroll.jumpTo(scroll.maxScrollExtent);
              await tester.pumpAndSettle();
              for (final key in const [
                ValueKey('story_detail_read_story'),
                ValueKey('story_detail_read_comic'),
              ]) {
                expect(
                  tester.getRect(find.byKey(key)).bottom,
                  lessThanOrEqualTo(viewport.height - 76),
                );
              }
            }
          }
        }
      }
    },
  );
}
