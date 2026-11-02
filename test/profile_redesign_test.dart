import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/medal_badge.dart';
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
        'parshvanath': 60,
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
        {
          'storyId': 'parshvanath',
          'storyTitle': 'The Story of Bhagawan Parshvanath',
          'score': 60,
          'total': 100,
          'stars': 2,
          'completedAt': '2026-08-05T10:00:00.000',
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

  testWidgets('Profile hero banner follows built-in and custom selection', (
    tester,
  ) async {
    await initializeServices(tester);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    AppColors.palette = AppPalette.light;
    await tester.pumpWidget(
      profileApp(const Locale('en', 'US'), AppPalette.light),
    );
    await tester.pumpAndSettle();

    String bannerPath() {
      final image = tester.widget<Image>(
        find.byKey(const ValueKey('profile-avatar-banner')),
      );
      return ((image.image as ResizeImage).imageProvider as AssetImage)
          .assetName;
    }

    final progress = Get.find<ProgressService>();
    expect(
      bannerPath(),
      AvatarResolver.bannerAsset(AvatarFamily.cat, AvatarMode.family),
    );
    expect(progress.setAvatar('lotus'), isTrue);
    await tester.pumpAndSettle();
    expect(
      bannerPath(),
      AvatarResolver.bannerAsset(AvatarFamily.lotus, AvatarMode.family),
    );
    expect(find.text(progress.displayName), findsWidgets);

    // Photo storage is covered by service tests; this checks hero reactivity.
    progress.avatarPhotoPath.value = 'assets/images/avatars/cat_level_1.png';
    await tester.pumpAndSettle();
    expect(
      bannerPath(),
      AvatarResolver.bannerAsset(AvatarFamily.lotus, AvatarMode.custom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile redesign renders across themes, languages, and widths', (
    tester,
  ) async {
    await initializeServices(tester);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final progress = Get.find<ProgressService>();
    const shortTitleKeys = {
      'bahubali': 'home_bahubali_name',
      'shravanabelagola': 'home_shravanabelagola_name',
      'parshvanath': 'home_parshvanath_name',
    };

    for (final size in [
      const Size(320, 800),
      const Size(360, 800),
      const Size(390, 844),
      const Size(900, 1100),
    ]) {
      tester.view.physicalSize = size;
      await tester.pump();
      for (final palette in [AppPalette.light, AppPalette.dark]) {
        AppColors.palette = palette;
        for (final locale in LanguageService.supported) {
          for (final storyId in shortTitleKeys.keys) {
            for (final id in shortTitleKeys.keys) {
              progress.readingSecondsByStory[id] = id == storyId ? 999 : 1;
            }
            await tester.pumpWidget(profileApp(locale, palette));
            await tester.pumpAndSettle();

            expect(find.text('profile_title'.tr), findsOneWidget);
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is ProfileWordBoundaryText &&
                    widget.data == 'profile_favorite_story'.tr,
              ),
              findsOneWidget,
            );
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is ProfileWordBoundaryText &&
                    widget.data ==
                        'profile_best_streak'.trParams({'count': '12'}),
              ),
              findsOneWidget,
            );
            expect(find.byType(ProfileOverview), findsOneWidget);
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is ProfileWordBoundaryText &&
                    widget.data == shortTitleKeys[storyId]!.tr,
              ),
              findsOneWidget,
            );
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Image &&
                    widget.image is AssetImage &&
                    (widget.image as AssetImage).assetName ==
                        storyForId(storyId).coverImagePath,
              ),
              findsWidgets,
            );

            final wordTexts = find
                .descendant(
                  of: find.byType(ProfileWordBoundaryText),
                  matching: find.byType(Text),
                )
                .evaluate()
                .map((element) => element.widget as Text);
            expect(wordTexts, isNotEmpty);
            for (final word in wordTexts) {
              expect(word.data, isNot(contains(RegExp(r'\s'))));
              expect(word.maxLines, 1);
              expect(word.softWrap, isFalse);
              expect(word.overflow, TextOverflow.visible);
            }
            expect(tester.takeException(), isNull);

            if (storyId == 'bahubali') {
              expect(find.byType(WeeklyActivityCard), findsOneWidget);
              expect(find.byType(BadgeShelf), findsOneWidget);
              expect(find.byType(MedalBadge), findsNWidgets(3));
              await tester.drag(
                find.byKey(const ValueKey('profile_main_scroll')),
                const Offset(0, -1000),
              );
              await tester.pumpAndSettle();
              expect(find.byType(ProfileFeatureList), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        }
      }
    }
  });
}
