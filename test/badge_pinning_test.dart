import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';

void main() {
  Get.testMode = true;

  tearDown(Get.reset);

  test(
    'earned badges can be pinned in order up to three and persist',
    () async {
      SharedPreferences.setMockInitialValues({
        'progress_earned_badges': [
          'first_story',
          'perfect_score',
          'streak_3',
          'streak_7',
        ],
      });
      await Get.putAsync(() => ProfileService().init());
      final progress = await ProgressService().init();

      expect(progress.togglePinnedBadge('first_story'), isTrue);
      expect(progress.togglePinnedBadge('perfect_score'), isTrue);
      expect(progress.togglePinnedBadge('streak_3'), isTrue);
      expect(progress.pinnedBadgeIds, [
        'first_story',
        'perfect_score',
        'streak_3',
      ]);

      expect(progress.togglePinnedBadge('streak_7'), isFalse);
      expect(progress.togglePinnedBadge('night_owl'), isFalse);

      expect(progress.togglePinnedBadge('perfect_score'), isTrue);
      expect(progress.togglePinnedBadge('streak_7'), isTrue);
      expect(progress.pinnedBadgeIds, ['first_story', 'streak_3', 'streak_7']);

      final restored = await ProgressService().init();
      expect(restored.pinnedBadgeIds, progress.pinnedBadgeIds);
    },
  );

  test(
    'featured badges are isolated by child profile and reset with progress',
    () async {
      SharedPreferences.setMockInitialValues({
        'progress_earned_badges': ['first_story'],
      });
      final profiles = await Get.putAsync(() => ProfileService().init());
      final originalProfileId = profiles.activeProfileId.value;
      final progress = await Get.putAsync(() => ProgressService().init());

      expect(progress.togglePinnedBadge('first_story'), isTrue);
      expect(progress.pinnedBadgeIds, ['first_story']);

      final second = await profiles.createProfile(
        name: 'Mira',
        avatarId: 'lion',
      );
      expect(second, isNotNull);
      expect(progress.pinnedBadgeIds, isEmpty);

      await profiles.switchProfile(originalProfileId);
      expect(progress.pinnedBadgeIds, ['first_story']);

      await progress.resetProgress();
      expect(progress.pinnedBadgeIds, isEmpty);
      expect((await ProgressService().init()).pinnedBadgeIds, isEmpty);
    },
  );

  testWidgets('All Badges taps edit the featured shelf and enforce the cap', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile_switch_hint_seen_v1': true,
      'progress_earned_badges': [
        'first_story',
        'perfect_score',
        'streak_3',
        'streak_7',
      ],
    });
    await Get.putAsync(() => ProfileService().init());
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        home: const SizedBox.shrink(),
      ),
    );
    await Get.putAsync(() => LanguageService().init());
    await tester.pump();
    final progress = await Get.putAsync(() => ProgressService().init());
    AppColors.palette = AppPalette.light;

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        theme: AppTheme.forLocale(LanguageService.english, AppPalette.light),
        home: const Scaffold(body: ProfileTab()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(BadgeShelf));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();

    Future<void> tapBadge(String id) async {
      await tester.tap(find.byKey(ValueKey('all_badges_tile_$id')));
      await tester.pumpAndSettle();
    }

    await tapBadge('first_story');
    await tapBadge('perfect_score');
    await tapBadge('streak_3');
    expect(progress.pinnedBadgeIds, [
      'first_story',
      'perfect_score',
      'streak_3',
    ]);

    await tapBadge('streak_7');
    expect(progress.pinnedBadgeIds, hasLength(3));
    expect(find.text('profile_badge_pin_limit'.tr), findsOneWidget);

    await tapBadge('first_story');
    expect(progress.pinnedBadgeIds, ['perfect_score', 'streak_3']);

    await tester.longPress(
      find.byKey(const ValueKey('all_badges_tile_perfect_score')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('badge_detail_glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('badge_detail_unpin')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('badge_detail_unpin')));
    await tester.pumpAndSettle();
    expect(progress.pinnedBadgeIds, ['streak_3']);
    expect(find.byKey(const ValueKey('badge_detail_pin')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('badge_detail_pin')));
    await tester.pumpAndSettle();
    expect(progress.pinnedBadgeIds, ['streak_3', 'perfect_score']);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
