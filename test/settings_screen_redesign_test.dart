import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

void main() {
  Get.testMode = true;

  Future<void> initializeServices(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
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
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
  }

  Widget appFor(Locale locale, AppThemeService theme) {
    return GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      home: SettingsScreen(
        key: ValueKey('${locale.languageCode}-${theme.mode.value.name}'),
      ),
    );
  }

  tearDown(Get.reset);

  testWidgets('advanced narration expands and About opens its new page', (
    tester,
  ) async {
    await initializeServices(tester);
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final theme = Get.find<AppThemeService>()..setMode(AppThemeMode.light);
    await tester.pumpWidget(appFor(LanguageService.english, theme));
    await tester.pumpAndSettle();

    expect(find.text('Voice preference'), findsNothing);
    await tester.ensureVisible(find.text('Advanced narration settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced narration settings'));
    await tester.pumpAndSettle();
    expect(find.text('Voice preference'), findsOneWidget);

    expect(find.text('Help & FAQ'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('About'),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('About'), findsOneWidget);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.text('Akarsha B. Jain'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'all supported languages render without overflow in both themes',
    (tester) async {
      await initializeServices(tester);
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final language = Get.find<LanguageService>();
      final theme = Get.find<AppThemeService>();
      for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
        theme.setMode(mode);
        for (final locale in LanguageService.supported) {
          language.setLanguage(locale);
          await tester.pumpWidget(appFor(locale, theme));
          await tester.pumpAndSettle();
          expect(find.text('settings_title'.tr), findsOneWidget);
          expect(
            find.text('settings_reading_section'.tr.toUpperCase()),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('settings_daily_reminder'.tr),
            350,
            scrollable: find.byType(Scrollable).at(0),
          );
          for (final labelKey in [
            'settings_daily_reminder',
            'settings_streak_risk_warning',
            'settings_badge_notifications',
            'settings_new_story_notifications',
          ]) {
            final label = find.text(labelKey.tr);
            expect(label, findsOneWidget);
            final text = tester.widget<Text>(label);
            expect(text.maxLines, isNull);
            expect(text.overflow, isNull);
          }
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('settings_about')),
            500,
            scrollable: find.byType(Scrollable).at(0),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
