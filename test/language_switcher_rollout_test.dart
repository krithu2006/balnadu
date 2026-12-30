import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/language_toggle_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppThemeService> _initialize() async {
  SharedPreferences.setMockInitialValues({'profile_switch_hint_seen_v1': true});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => ParentService().init());
  Get.put(GlossaryService());
  Get.put(SearchTabController());
  return Get.putAsync(() => AppThemeService().init());
}

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  AppThemeService theme,
) async {
  final locale = Get.find<LanguageService>().currentLocale.value;
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      home: home,
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  tearDown(Get.reset);

  testWidgets(
    'shared picker keeps real glass and exact labels in every theme and locale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final theme = await _initialize();
      // LanguageService.init updates Get's locale before the first app frame;
      // let that warm-up frame finish before the widget-test binding pumps.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      final language = Get.find<LanguageService>();

      for (final colorTheme in AppColorTheme.values) {
        theme.setColorTheme(colorTheme);
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            language.currentLocale.value = locale;
            await _pump(
              tester,
              const Scaffold(
                body: Stack(
                  children: [
                    Positioned.fill(child: FlutterLogo()),
                    Align(
                      alignment: Alignment.topRight,
                      child: SafeArea(child: LanguageToggleButton()),
                    ),
                  ],
                ),
              ),
              theme,
            );

            expect(
              find.text(locale.languageCode.toUpperCase()),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byType(LanguageToggleButton),
                matching: find.byType(BackdropFilter),
              ),
              findsWidgets,
            );
            final triggerGlass = tester.widget<GlassSurface>(
              find
                  .descendant(
                    of: find.byType(LanguageToggleButton),
                    matching: find.byType(GlassSurface),
                  )
                  .first,
            );
            final triggerGlow = triggerGlass.boxShadow!.first;
            expect(triggerGlow.color, AppColors.glassShadow.single.color);
            expect(triggerGlow.color.a, lessThanOrEqualTo(.10));
            expect(triggerGlow.spreadRadius, 0);
            final rim = triggerGlass.border! as Border;
            expect(
              rim.top.color.withValues(alpha: 1),
              theme.activePalette.goldText.withValues(alpha: 1),
            );
            await tester.tap(find.byType(LanguageToggleButton));
            await tester.pumpAndSettle();
            expect(find.text('English'), findsOneWidget);
            expect(find.text('हिंदी'), findsOneWidget);
            expect(find.text('ಕನ್ನಡ'), findsOneWidget);
            expect(find.byType(GlassSurface), findsNWidgets(5));
            expect(find.byIcon(Icons.check_rounded), findsOneWidget);
            expect(tester.takeException(), isNull);

            final target = locale.languageCode == 'kn'
                ? LanguageService.english
                : LanguageService.kannada;
            await tester.tap(
              find.text(LanguageService.labels[target.languageCode]!),
            );
            await tester.pumpAndSettle();
            expect(language.currentLocale.value, target);

            await tester.tap(find.byType(LanguageToggleButton));
            await tester.pumpAndSettle();
            await tester.tapAt(const Offset(8, 300));
            await tester.pumpAndSettle();
            expect(find.text('English'), findsNothing);
          }
        }
      }
    },
  );

  testWidgets('every language-switching screen renders the shared UI', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = await _initialize();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    theme.setColorTheme(AppColorTheme.signature);
    theme.setMode(AppThemeMode.light);
    final language = Get.find<LanguageService>();

    // The minimalist Search header only exposes search and filtering.
    await _pump(tester, const Scaffold(body: SearchTab()), theme);
    expect(find.byType(LanguageToggleButton), findsNothing);
    expect(find.byKey(const ValueKey('discover_filter')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final screens = <String, Widget Function()>{
      'Story Detail': () =>
          BahubaliDetailScreen(storyOverride: parshvanathStory()),
      'Story Reader': () => StoryReaderScreen(story: parshvanathStory()),
      'Comic Reader': () => ComicReaderScreen(story: parshvanathStory()),
      'Quiz': () => QuizScreen(storyId: 'parshvanath'),
      'Settings': () => const SettingsScreen(),
    };

    for (final entry in screens.entries) {
      language.currentLocale.value = LanguageService.english;
      await _pump(tester, entry.value(), theme);
      if (entry.key == 'Comic Reader') {
        await tester.tap(find.byKey(const ValueKey('comic_header_more')));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(
        entry.key == 'Comic Reader'
            ? find.byKey(const ValueKey('comic_options_language'))
            : find.byType(LanguageToggleButton),
        findsOneWidget,
        reason: entry.key,
      );

      expect(
        find.descendant(
          of: entry.key == 'Comic Reader'
              ? find.byKey(const ValueKey('comic_more_menu'))
              : find.byType(LanguageToggleButton),
          matching: find.byType(BackdropFilter),
        ),
        findsWidgets,
        reason: entry.key,
      );
      expect(tester.takeException(), isNull, reason: entry.key);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      if (Get.isRegistered<ReaderController>()) {
        await Get.delete<ReaderController>();
      }
      if (Get.isRegistered<ComicController>()) {
        await Get.delete<ComicController>();
      }
      if (Get.isRegistered<QuizController>()) {
        await Get.delete<QuizController>();
      }
    }
  });
}
