import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

void main() {
  testWidgets('story detail header fits every story, locale, and theme', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.testMode = true;
    Get.reset();
    addTearDown(Get.reset);
    final language = Get.put(LanguageService());
    Get.put(ProgressService());
    Get.put(ParentService());

    const storyIds = ['bahubali', 'shravanabelagola', 'parshvanath'];
    const palettes = [AppPalette.light, AppPalette.dark];
    const viewports = [
      Size(320, 640),
      Size(390, 844),
      Size(430, 932),
      Size(600, 960),
      Size(800, 1280),
      Size(768, 1024),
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
            expect(appBarTitle.maxLines, 1);
            expect(appBarTitle.overflow, TextOverflow.ellipsis);

            final heading = tester.widget<Text>(
              find.byKey(const ValueKey('story_detail_heading')),
            );
            expect(heading.data, storyDetailDisplayTitle(story));
            expect(heading.maxLines, isNull);
            expect(heading.overflow, isNull);

            final subtitle = tester.widget<Text>(
              find.byKey(const ValueKey('story_detail_subtitle')),
            );
            expect(subtitle.data, BahubaliTitleParts.fromStory(story).subtitle);
            expect(subtitle.maxLines, isNull);
            expect(subtitle.overflow, isNull);

            if (viewport.width <= 430) {
              final scrollable = tester.state<ScrollableState>(
                find.byType(Scrollable).first,
              );
              expect(
                scrollable.position.maxScrollExtent,
                0,
                reason:
                    'Story Detail should not need scrolling at ${viewport.width}×${viewport.height} in ${locale.languageCode}',
              );
              for (final label in ['read_story'.tr, 'read_comic'.tr]) {
                final action = find.text(label);
                expect(action, findsOneWidget);
                expect(
                  tester.getRect(action).bottom,
                  lessThanOrEqualTo(viewport.height - 76),
                  reason:
                      '$label must be visible without scrolling at ${viewport.width}×${viewport.height} in ${locale.languageCode}',
                );
              }
            }

            if (storyId == 'parshvanath') {
              expect(
                find.byKey(const ValueKey('story_detail_metadata_chapters')),
                findsNothing,
              );
              expect(
                find.byKey(const ValueKey('story_detail_description')),
                findsNothing,
              );
            } else {
              expect(
                find.byKey(const ValueKey('story_detail_metadata_chapters')),
                findsOneWidget,
              );
              expect(
                find.byKey(const ValueKey('story_detail_description')),
                findsOneWidget,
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
}
