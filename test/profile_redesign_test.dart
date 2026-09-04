import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';

void main() {
  Get.testMode = true;

  Future<void> initializeServices(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'profile_switch_hint_seen_v1': true,
      'progress_current_streak': 5,
      'progress_longest_streak': 12,
      'progress_earned_badges': [
        'first_story',
        'perfect_score',
        'streak_3',
        'streak_7',
      ],
      'progress_words_learned': [for (var i = 0; i < 24; i++) 'term_$i'],
      'progress_reading_seconds_by_story': jsonEncode({
        'bahubali': 900,
        'shravanabelagola': 180,
      }),
      'progress_results': jsonEncode([
        {
          'storyId': 'bahubali',
          'storyTitle': 'Bahubali',
          'score': 80,
          'total': 100,
          'stars': 3,
          'completedAt': '2026-08-01T10:00:00.000',
        },
        {
          'storyId': 'shravanabelagola',
          'storyTitle': 'Shravanabelagola',
          'score': 70,
          'total': 100,
          'stars': 2,
          'completedAt': '2026-08-03T10:00:00.000',
        },
      ]),
    });
    Get.reset();
    await Get.putAsync(() => ProfileService().init());
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        home: const SizedBox.shrink(),
      ),
    );
    await Get.putAsync(() => LanguageService().init());
    await tester.pump();
    await Get.putAsync(() => AppThemeService().init());
    await Get.putAsync(() => ProgressService().init());
    Get.put(GlossaryService());
  }

  Widget profileApp(Locale locale, AppPalette palette) => GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: LanguageService.english,
    theme: AppTheme.forLocale(locale, palette),
    home: Scaffold(
      backgroundColor: AppColors.cream,
      body: ProfileTab(key: UniqueKey()),
    ),
  );

  tearDown(Get.reset);

  testWidgets('profile redesign renders across themes, languages, and widths', (
    tester,
  ) async {
    await initializeServices(tester);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(360, 800), const Size(900, 1100)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      for (final palette in [AppPalette.light, AppPalette.dark]) {
        AppColors.palette = palette;
        for (final locale in LanguageService.supported) {
          await tester.pumpWidget(profileApp(locale, palette));
          await tester.pumpAndSettle();

          expect(find.text('profile_title'.tr), findsOneWidget);
          expect(find.text('profile_favorite_story'.tr), findsOneWidget);
          expect(
            find.text('profile_best_streak'.trParams({'count': '12'})),
            findsOneWidget,
          );
          expect(find.byType(ProfileOverview), findsOneWidget);
          expect(find.byType(WeeklyActivityCard), findsOneWidget);
          expect(find.byType(BadgeShelf), findsOneWidget);
          expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
          expect(find.byIcon(Icons.group_rounded), findsOneWidget);
          expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);
          expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
          expect(find.text('level_story_explorer'.tr), findsOneWidget);
          expect(find.text('profile_journey_title'.tr), findsNothing);
          expect(find.text('profile_next_goal_title'.tr), findsNothing);
          expect(find.text('stat_stories_completed'.tr), findsNothing);
          expect(find.text('profile_badge_shelf_subtitle'.tr), findsNothing);
          expect(find.text('profile_words_subtitle'.tr), findsNothing);
          expect(find.text('profile_history_subtitle'.tr), findsNothing);
          expect(find.text('view_all'.tr), findsNothing);
          expect(find.text('profile_growth_caption_young'.tr), findsNothing);
          expect(find.text('profile_growth_young'.tr), findsNothing);
          final favorite = tester.widget<Text>(
            find.text(storyForId('bahubali').title),
          );
          expect(favorite.maxLines, isNull);
          expect(favorite.overflow, isNull);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName ==
                      storyForId('bahubali').coverImagePath,
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.drag(find.byType(ListView), const Offset(0, -1000));
          await tester.pumpAndSettle();
          expect(find.byType(ProfileFeatureList), findsOneWidget);
          expect(find.text('profile_words_subtitle'.tr), findsNothing);
          expect(find.text('profile_history_subtitle'.tr), findsNothing);
          expect(
            find.descendant(
              of: find.byType(ProfileFeatureList),
              matching: find.text('24'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
