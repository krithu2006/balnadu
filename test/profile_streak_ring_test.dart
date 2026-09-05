import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';

void main() {
  Get.testMode = true;

  Widget ringApp({
    required int streak,
    required int bestStreak,
    required String profileId,
    Locale locale = const Locale('en', 'US'),
    AppPalette palette = AppPalette.light,
    VoidCallback? onAvatarTap,
  }) => GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: LanguageService.english,
    theme: AppTheme.forLocale(locale, palette),
    home: Builder(
      builder: (_) => Scaffold(
        body: ProfileOverview(
          key: ValueKey('profile-$profileId'),
          avatarId: 'lion',
          avatarPhotoPath: '',
          profileId: profileId,
          name: 'Young Learner',
          rankKey: 'level_beginner_seeker',
          streak: streak,
          bestStreak: bestStreak,
          totalPoints: 120,
          favoriteStory: 'Bahubali',
          favoriteThumbnail: '',
          onAvatarTap: onAvatarTap ?? () {},
          onEditAvatar: () {},
          onAvatarDoubleTap: () {},
          onAvatarLongPress: () {},
          onEditName: () {},
        ),
      ),
    ),
  );

  tearDown(Get.reset);

  test('maps each real streak count to its next reward interval', () {
    final cases = <int, ({int target, int previous, double fill})>{
      0: (target: 3, previous: 0, fill: 0),
      1: (target: 3, previous: 0, fill: 1 / 3),
      2: (target: 3, previous: 0, fill: 2 / 3),
      3: (target: 3, previous: 0, fill: 1),
      5: (target: 7, previous: 3, fill: .5),
      7: (target: 7, previous: 3, fill: 1),
      10: (target: 14, previous: 7, fill: 3 / 7),
      30: (target: 30, previous: 14, fill: 1),
      45: (target: 30, previous: 14, fill: 1),
    };

    for (final entry in cases.entries) {
      final result = StreakRingProgress.fromStreak(entry.key);
      expect(result.targetMilestone, entry.value.target);
      expect(result.previousMilestone, entry.value.previous);
      expect(result.fill, closeTo(entry.value.fill, .0001));
    }
  });

  testWidgets('updates live, celebrates a milestone once, and opens details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ringApp(streak: 2, bestStreak: 12, profileId: 'a'));
    await tester.pumpAndSettle();
    expect(find.text('2/3 days to next reward'), findsOneWidget);

    await tester.pumpWidget(ringApp(streak: 3, bestStreak: 12, profileId: 'a'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('streak-ring-celebration')),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('streak-ring-celebration')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(ringApp(streak: 3, bestStreak: 12, profileId: 'a'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('streak-ring-celebration')), findsNothing);

    var tapCount = 0;
    await tester.pumpWidget(
      ringApp(
        streak: 3,
        bestStreak: 12,
        profileId: 'a',
        onAvatarTap: () => tapCount++,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('streak-ring-tap-target')));
    // The retained double-tap profile-switch gesture resolves after Flutter's
    // double-tap deadline before it dispatches a single tap.
    await tester.pump(const Duration(milliseconds: 400));
    expect(tapCount, 1);
    showStreakDetailsSheet(
      tester.element(find.byType(ProfileOverview)),
      currentStreak: 3,
      bestStreak: 12,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('streak-details-sheet')), findsOneWidget);
  });

  testWidgets('each reward milestone celebrates only once per profile', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    for (final milestone in StreakRingProgress.milestones) {
      final profileId = 'milestone-$milestone';
      await tester.pumpWidget(
        ringApp(streak: milestone, bestStreak: milestone, profileId: profileId),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('streak-ring-celebration')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        ringApp(streak: milestone, bestStreak: milestone, profileId: profileId),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('streak-ring-celebration')),
        findsNothing,
      );
    }
  });

  testWidgets('labels and detail sheet wrap in all supported languages', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final palette in [AppPalette.light, AppPalette.dark]) {
      AppColors.palette = palette;
      for (final locale in LanguageService.supported) {
        await tester.pumpWidget(
          ringApp(
            streak: 10,
            bestStreak: 12,
            profileId: 'locale-${locale.languageCode}',
            locale: locale,
            palette: palette,
          ),
        );
        await tester.pumpAndSettle();
        showStreakDetailsSheet(
          tester.element(find.byType(ProfileOverview)),
          currentStreak: 10,
          bestStreak: 12,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('streak-details-sheet')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(12, 12));
        await tester.pumpAndSettle();
      }
    }
  });
}
