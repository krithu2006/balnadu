import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';

void main() {
  Get.testMode = true;
  tearDown(Get.reset);

  Future<ProgressService> showProfile(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'profile_switch_hint_seen_v1': true,
      'progress_earned_badges': ['first_story', 'perfect_score'],
      'progress_words_learned': ['Ahimsa'],
      'progress_results': jsonEncode([
        {
          'storyId': 'bahubali',
          'storyTitle': 'Bahubali',
          'score': 8,
          'total': 10,
          'stars': 3,
          'completedAt': '2026-08-01T10:00:00.000',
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
    final progress = await Get.putAsync(() => ProgressService().init());
    Get.put(GlossaryService());
    AppColors.palette = AppPalette.light;
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        theme: AppTheme.forLocale(LanguageService.english, AppPalette.light),
        home: Scaffold(
          backgroundColor: AppColors.cream,
          body: const ProfileTab(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return progress;
  }

  testWidgets('badge glass dialog keeps one pin action and native dismissal', (
    tester,
  ) async {
    final progress = await showProfile(tester);
    await tester.ensureVisible(find.byType(BadgeShelf));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();

    final sheetFinder = find.byKey(const ValueKey('profile-glass-dialog'));
    expect(sheetFinder, findsOneWidget);
    expect(tester.widget<GlassSurface>(sheetFinder).fill!.a, lessThan(1));
    expect(find.byType(DraggableScrollableSheet), findsNothing);

    await tester.tap(find.byKey(const ValueKey('all_badges_tile_first_story')));
    await tester.pumpAndSettle();
    expect(progress.pinnedBadgeIds, ['first_story']);

    await tester.longPress(
      find.byKey(const ValueKey('all_badges_tile_first_story')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('badge_detail_glass')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('badge_detail_glass')), findsNothing);
    expect(progress.pinnedBadgeIds, ['first_story']);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheetFinder, findsNothing);
    expect(progress.pinnedBadgeIds, ['first_story']);
  });

  testWidgets('words and reading history retain their data in glass dialogs', (
    tester,
  ) async {
    final progress = await showProfile(tester);
    final before = progress.all.toList();
    await tester.scrollUntilVisible(
      find.byType(ProfileFeatureList),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byType(ProfileFeatureList));
    await tester.pumpAndSettle();

    await tester.tap(find.text('words_learned_title'.tr).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsOneWidget);
    expect(find.text('Ahimsa'), findsWidgets);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('profile_history_title'.tr).first);
    await tester.pumpAndSettle();
    final sheet = find.byKey(const ValueKey('profile-glass-dialog'));
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text(storyForId('bahubali').title),
      ),
      findsOneWidget,
    );
    expect(progress.all, orderedEquals(before));
  });

  testWidgets('glass name editor keeps cancel, focus and one save action', (
    tester,
  ) async {
    final progress = await showProfile(tester);
    final originalName = progress.childName.value;
    final editAction = find.byKey(const ValueKey('profile-edit-name-action'));

    await tester.tap(editAction);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-edit-name-glass')),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isTrue);
    await tester.enterText(find.byType(TextField), 'Mira');
    await tester.tap(find.text('cancel'.tr));
    await tester.pumpAndSettle();
    expect(progress.childName.value, originalName);

    await tester.tap(editAction);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mira');
    await tester.tap(find.text('save'.tr));
    await tester.pumpAndSettle();
    expect(progress.childName.value, 'Mira');
    expect(find.byKey(const ValueKey('profile-edit-name-glass')), findsNothing);
  });
}
