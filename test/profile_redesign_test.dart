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

  test('avatar growth uses existing badge milestones', () {
    expect(AvatarGrowthStage.fromBadgeCount(0), AvatarGrowthStage.budding);
    expect(AvatarGrowthStage.fromBadgeCount(2), AvatarGrowthStage.budding);
    expect(AvatarGrowthStage.fromBadgeCount(3), AvatarGrowthStage.young);
    expect(AvatarGrowthStage.fromBadgeCount(7), AvatarGrowthStage.young);
    expect(AvatarGrowthStage.fromBadgeCount(8), AvatarGrowthStage.mature);
  });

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
          expect(find.byType(GrowthProfileOverview), findsOneWidget);
          expect(find.byType(WeeklyActivityCard), findsOneWidget);
          expect(find.byType(BadgeShelf), findsOneWidget);
          expect(find.text('profile_journey_title'.tr), findsNothing);
          expect(find.text('profile_next_goal_title'.tr), findsNothing);
          expect(find.text('stat_stories_completed'.tr), findsNothing);
          final favorite = tester.widget<Text>(
            find.text(storyForId('bahubali').title),
          );
          expect(favorite.maxLines, isNull);
          expect(favorite.overflow, isNull);
          final caption = tester.widget<Text>(
            find.text('profile_growth_caption_young'.tr),
          );
          expect(caption.maxLines, isNull);
          expect(caption.overflow, isNull);
          expect(tester.takeException(), isNull);

          await tester.drag(find.byType(ListView), const Offset(0, -1000));
          await tester.pumpAndSettle();
          expect(find.byType(ProfileFeatureTile), findsNWidgets(2));
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
