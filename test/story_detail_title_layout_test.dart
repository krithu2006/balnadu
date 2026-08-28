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
  testWidgets('story detail titles do not overflow in any story or language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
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
    for (final locale in LanguageService.supported) {
      language.currentLocale.value = locale;
      for (final storyId in storyIds) {
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: locale,
            fallbackLocale: LanguageService.english,
            theme: AppTheme.forLocale(locale, AppPalette.light),
            home: BahubaliDetailScreen(storyOverride: storyForId(storyId)),
          ),
        );
        await tester.pumpAndSettle();

        final story = storyForId(storyId);
        final appBarTitleFinder = find.descendant(
          of: find.byType(AppBar),
          matching: find.text(story.title),
        );
        expect(appBarTitleFinder, findsOneWidget);
        final appBarTitle = tester.widget<Text>(appBarTitleFinder);
        expect(appBarTitle.maxLines, 1);
        expect(appBarTitle.overflow, TextOverflow.ellipsis);

        final detailTitles = tester
            .widgetList<Text>(find.text(story.title))
            .where((text) => text.maxLines == 2);
        expect(detailTitles, hasLength(1));
        expect(
          tester.takeException(),
          isNull,
          reason: '$storyId in ${locale.languageCode}',
        );
      }
    }
  });
}
