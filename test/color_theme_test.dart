import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

Future<AppThemeService> initialize([
  Map<String, Object> stored = const {},
]) async {
  SharedPreferences.setMockInitialValues({
    'profile_switch_hint_seen_v1': true,
    ...stored,
  });
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  Get.put(LanguageService());
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  // UI fixtures must not open time-of-day achievement dialogs when run at
  // night or before 9 a.m.; badge behavior is covered by progress tests.
  Get.find<ProgressService>().earlyBirdAchieved.value = true;
  Get.find<ProgressService>().nightOwlAchieved.value = true;
  Get.find<ProgressService>().earnedBadgeIds.addAll({
    'early_bird',
    'night_owl',
  });
  await Get.putAsync(() => ParentService().init());
  Get.put(GlossaryService());
  Get.put(SearchTabController());
  return Get.putAsync(() => AppThemeService().init());
}

void main() {
  tearDown(Get.reset);

  test('exposes the final eight distinct theme identities', () {
    expect(AppColorTheme.values, hasLength(8));
    expect(AppColorTheme.values.map((theme) => theme.label), [
      'Balnadu Signature',
      'Peacock',
      'Forest',
      'Lotus',
      'Mango',
      'Ruby',
      'Amethyst',
      'Ocean',
    ]);
    expect(
      AppColorTheme.values.map((theme) => theme.label),
      isNot(contains(anyOf('Aurora', 'Monsoon', 'Marigold', 'Sandalwood'))),
    );
    for (final dark in [false, true]) {
      final swatchSets = AppColorTheme.values.map((theme) {
        final palette = theme.palette(dark);
        return [
          palette.background,
          palette.surfaceVariant,
          palette.primaryAccent,
          palette.secondaryAccent,
        ].map((color) => color.toARGB32()).join('/');
      }).toSet();
      expect(swatchSets, hasLength(8));
    }
  });

  test(
    'primary identities stay distinct across authored light and dark palettes',
    () {
      const hues = {
        AppColorTheme.signature: [35.0, 50.0],
        AppColorTheme.peacock: [165.0, 185.0],
        AppColorTheme.forest: [110.0, 145.0],
        AppColorTheme.lotus: [325.0, 345.0],
        AppColorTheme.mango: [20.0, 35.0],
        AppColorTheme.ruby: [345.0, 360.0],
        AppColorTheme.amethyst: [255.0, 280.0],
        AppColorTheme.ocean: [210.0, 230.0],
      };
      for (final dark in [false, true]) {
        expect(
          AppColorTheme.values
              .map((t) => t.palette(dark).primaryAccent)
              .toSet(),
          hasLength(8),
        );
        for (final theme in AppColorTheme.values) {
          final p = theme.palette(dark);
          for (final role in [p.primaryAccent, p.buttonFill]) {
            final hsv = HSVColor.fromColor(role);
            expect(
              hsv.hue,
              inInclusiveRange(hues[theme]![0], hues[theme]![1]),
              reason: '${theme.name}/$dark: $role',
            );
            expect(
              hsv.saturation,
              greaterThan(dark && role == p.primaryAccent ? .35 : .45),
            );
          }
          expect(p.primaryAccent, isNot(theme.palette(!dark).primaryAccent));
          expect(p.surfaceVariant, isNot(p.surface));
          // Existing storybook aliases feed navigation, controls and icons.
          expect(p.maroon, p.primaryAccent);
          expect(p.saffronDeep, p.primaryAccent);
          expect(p.saffron, p.highlight);
        }
      }
      for (final dark in [false, true]) {
        final forest = AppColorTheme.forest.palette(dark);
        for (final color in [forest.highlight, forest.secondaryAccent]) {
          expect(HSVColor.fromColor(color).hue, inInclusiveRange(100.0, 170.0));
        }
      }
    },
  );

  test(
    'text roles meet AA across all sixteen palette and appearance combinations',
    () {
      expect(AppColorTheme.values, hasLength(8));
      for (final theme in AppColorTheme.values) {
        for (final dark in [false, true]) {
          final p = theme.palette(dark);
          for (final background in [
            p.cream,
            p.creamCard,
            p.creamWarm,
            p.goldTintSoft,
            p.goldTint,
            p.softGreenTint,
            p.violetTint,
            p.creamTint,
            p.parchment,
            p.parchmentDeep,
          ]) {
            for (final text in [
              p.ink,
              p.inkSoft,
              p.inkFaint,
              p.goldText,
              p.saffronText,
            ]) {
              expect(
                contrast(text, background),
                greaterThanOrEqualTo(4.5),
                reason: '${theme.name}/$dark: $text on $background',
              );
            }
          }
          expect(
            contrast(p.onButton, p.buttonFill),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.name}/$dark: button label',
          );
          expect(
            contrast(p.onHighlight, p.highlight),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.name}/$dark: highlight label',
          );
          expect(
            contrast(p.secondaryAccent, p.softGreenTint),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.name}/$dark: supporting accent text and icons',
          );
          expect(
            contrast(p.violet, p.violetTint),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.name}/$dark: reward label',
          );
        }
      }
    },
  );

  test(
    'dark palettes have distinct tinted surface levels and quiet elevation',
    () {
      final previous = AppColors.palette;
      try {
        for (final theme in AppColorTheme.values) {
          final p = theme.palette(true);
          expect(
            p.background.computeLuminance(),
            lessThan(p.surface.computeLuminance()),
            reason: '${theme.name}: background/surface',
          );
          expect(
            p.surface.computeLuminance(),
            lessThan(p.surfaceVariant.computeLuminance()),
            reason: '${theme.name}: surface/elevated',
          );
          AppColors.palette = p;
          expect(AppColors.glassFill.a, greaterThan(.7));
          expect(AppColors.glassFillStrong.a, lessThan(1));
          expect(AppColors.glassShadow.single.color.a, lessThanOrEqualTo(.16));
          expect(
            AppColors.glassShadowLifted.single.color.a,
            lessThanOrEqualTo(.25),
          );
          expect(
            AppColors.glassShadow.single.blurRadius,
            lessThan(AppColors.glassShadowLifted.single.blurRadius),
          );
          expect(p.primaryAccent, isNot(p.surfaceVariant));
        }
      } finally {
        AppColors.palette = previous;
      }
    },
  );

  testWidgets(
    'ordinary dark glass uses a tinted fill and neutral card shadow',
    (tester) async {
      final previous = AppColors.palette;
      addTearDown(() => AppColors.palette = previous);
      AppColors.palette = AppColorTheme.peacock.palette(true);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: GlassSurface(child: SizedBox(width: 100, height: 80)),
          ),
        ),
      );
      final decorations = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(GlassSurface),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((widget) => widget.decoration)
          .whereType<BoxDecoration>()
          .toList();
      expect(
        decorations.any(
          (decoration) =>
              decoration.boxShadow?.single.color ==
              AppColors.glassShadow.single.color,
        ),
        isTrue,
      );
      expect(
        decorations.any(
          (decoration) => decoration.color?.a == AppColors.glassFill.a,
        ),
        isTrue,
      );
    },
  );

  for (final entry in {
    'signature': AppColorTheme.signature,
    'emerald': AppColorTheme.forest,
    'royal': AppColorTheme.peacock,
    'lotus': AppColorTheme.lotus,
    'peacock': AppColorTheme.peacock,
    'forest': AppColorTheme.forest,
    'ruby': AppColorTheme.ruby,
    'amethyst': AppColorTheme.amethyst,
    'aurora': AppColorTheme.mango,
    'monsoon': AppColorTheme.ocean,
  }.entries) {
    testWidgets('migrates saved ${entry.key} without changing appearance', (
      tester,
    ) async {
      final key = ProfileService.scopedKeyFor(
        'profile_1',
        'settings_color_theme',
      );
      final modeKey = ProfileService.scopedKeyFor(
        'profile_1',
        'settings_theme_mode',
      );
      var service = await initialize({key: entry.key, modeKey: 'dark'});
      final profiles = Get.find<ProfileService>();
      final first = profiles.activeProfileId.value;
      final prefs = await SharedPreferences.getInstance();
      expect(service.colorTheme.value, entry.value);
      expect(service.mode.value, AppThemeMode.light);
      expect(prefs.getString(modeKey), "light");
      expect(prefs.getString(key), entry.value.name);
      final second = await profiles.createProfile(
        name: 'Second',
        avatarId: 'lion',
      );
      final secondKey = ProfileService.scopedKeyFor(
        second!.id,
        'settings_color_theme',
      );
      await prefs.setString(secondKey, 'lotus');
      await profiles.switchProfile(first);
      expect(service.colorTheme.value, entry.value);
      expect(prefs.getString(secondKey), 'lotus');
      await Get.delete<AppThemeService>(force: true);
      service = await Get.putAsync(() => AppThemeService().init());
      expect(service.colorTheme.value, entry.value);
      expect(service.mode.value, AppThemeMode.light);
      await profiles.switchProfile(second.id);
      expect(service.colorTheme.value, AppColorTheme.lotus);
    });
  }

  testWidgets('migrates a legacy single-profile color preference', (
    tester,
  ) async {
    final service = await initialize({'settings_color_theme': 'royal'});
    expect(service.colorTheme.value, AppColorTheme.peacock);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(
        Get.find<ProfileService>().scopedKey('settings_color_theme'),
      ),
      'peacock',
    );
  });

  for (final entry in {
    'aurora': AppColorTheme.mango,
    'Aurora': AppColorTheme.mango,
    'monsoon': AppColorTheme.ocean,
    'Monsoon': AppColorTheme.ocean,
    'marigold': AppColorTheme.ruby,
    'Marigold': AppColorTheme.ruby,
    'sandalwood': AppColorTheme.mango,
    'Sandalwood': AppColorTheme.mango,
  }.entries) {
    testWidgets('migrates stored ${entry.key} to ${entry.value.label}', (
      tester,
    ) async {
      final key = ProfileService.scopedKeyFor(
        'profile_1',
        'settings_color_theme',
      );
      final service = await initialize({key: entry.key});
      final prefs = await SharedPreferences.getInstance();
      expect(service.colorTheme.value, entry.value);
      expect(prefs.getString(key), entry.value.name);
    });
  }

  test(
    'legacy mappings stay fixed while every current theme restores itself',
    () {
      expect(AppColorTheme.fromStored(null), AppColorTheme.signature);
      expect(AppColorTheme.fromStored('unknown'), AppColorTheme.signature);
      expect(
        AppColorTheme.fromStored('Balnadu Signature'),
        AppColorTheme.signature,
      );
      expect(AppColorTheme.fromStored('Emerald + Gold'), AppColorTheme.forest);
      expect(
        AppColorTheme.fromStored('Royal Blue + Gold'),
        AppColorTheme.peacock,
      );
      expect(
        AppColorTheme.fromStored('Lotus + Deep Green'),
        AppColorTheme.lotus,
      );
      expect(AppColorTheme.fromStored('marigold'), AppColorTheme.ruby);
      expect(AppColorTheme.fromStored('Marigold'), AppColorTheme.ruby);
      expect(AppColorTheme.fromStored('sandalwood'), AppColorTheme.mango);
      expect(AppColorTheme.fromStored('Sandalwood'), AppColorTheme.mango);
      for (final theme in AppColorTheme.values) {
        expect(AppColorTheme.fromStored(theme.name), theme);
        expect(AppColorTheme.fromStored(theme.label), theme);
      }
    },
  );

  testWidgets('light palettes survive restart and profile changes', (
    tester,
  ) async {
    var theme = await initialize();
    final profiles = Get.find<ProfileService>();
    final first = profiles.activeProfileId.value;
    expect(theme.colorTheme.value, AppColorTheme.signature);
    theme.setColorTheme(AppColorTheme.peacock);
    theme.setMode(AppThemeMode.dark);
    final second = await profiles.createProfile(
      name: 'Second',
      avatarId: 'lion',
    );
    expect(theme.colorTheme.value, AppColorTheme.signature);
    theme.setColorTheme(AppColorTheme.lotus);
    theme.setMode(AppThemeMode.light);
    await profiles.switchProfile(first);
    expect(theme.colorTheme.value, AppColorTheme.peacock);
    expect(theme.mode.value, AppThemeMode.light);
    await Get.delete<AppThemeService>(force: true);
    theme = await Get.putAsync(() => AppThemeService().init());
    expect(theme.colorTheme.value, AppColorTheme.peacock);
    expect(theme.isDark.value, isFalse);
    await profiles.switchProfile(second!.id);
    expect(theme.colorTheme.value, AppColorTheme.lotus);
    expect(theme.isDark.value, isFalse);
    theme.setMode(AppThemeMode.system);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    expect(theme.isDark.value, isFalse);
    expect(theme.colorTheme.value, AppColorTheme.lotus);
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });

  testWidgets(
    'eight major screens render in eight themes, two modes, three languages',
    (tester) async {
      final theme = await initialize();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final screens = <String, Widget Function()>{
        'Home': () => HomeScreen(),
        'Search': () => const Scaffold(body: SearchTab()),
        'Story Detail': () =>
            BahubaliDetailScreen(storyOverride: parshvanathStory()),
        'Story Reader': () => StoryReaderScreen(story: parshvanathStory()),
        'Comic Reader': () => ComicReaderScreen(story: parshvanathStory()),
        'Profile': () => const Scaffold(body: ProfileTab()),
        'Settings': () => const SettingsScreen(),
        'Parent Zone': () => const FamilyDashboardScreen(),
      };
      for (final color in AppColorTheme.values) {
        theme.setColorTheme(color);
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            Get.find<LanguageService>().currentLocale.value = locale;
            Get.locale = locale;
            for (final entry in screens.entries) {
              await tester.pumpWidget(
                GetMaterialApp(
                  translations: AppTranslations(),
                  locale: locale,
                  theme: theme.themeData,
                  home: Builder(builder: (_) => entry.value()),
                ),
              );
              final scheme = Theme.of(
                tester.element(find.byType(Scaffold).first),
              ).colorScheme;
              expect(
                contrast(scheme.onPrimary, scheme.primary),
                greaterThanOrEqualTo(4.5),
              );
              // Reader controls can have ongoing animations. Advance two
              // real frame intervals rather than waiting for them to settle;
              // long simulated delays multiplied across all 384 combinations
              // can exceed the test harness's ten-minute timeout.
              await tester.pump(const Duration(milliseconds: 16));
              await tester.pump(const Duration(milliseconds: 16));
              expect(
                tester.takeException(),
                isNull,
                reason:
                    '${entry.key} ${color.name} ${mode.name} ${locale.languageCode}',
              );
              expect(
                Theme.of(
                  tester.element(find.byType(Scaffold).first),
                ).colorScheme.surface,
                theme.activePalette.creamCard,
              );
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpAndSettle();
              if (Get.isRegistered<ReaderController>()) {
                await Get.delete<ReaderController>();
              }
              if (Get.isRegistered<ComicController>()) {
                await Get.delete<ComicController>();
              }
            }
          }
        }
      }
    },
  );

  testWidgets(
    'Settings picker updates the mounted app only on Apply and preserves the route',
    (tester) async {
      final theme = await initialize();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        Obx(
          () => GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            theme: theme.themeData,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final option in AppColorTheme.values) {
        final original = theme.colorTheme.value;
        await tester.tap(find.byKey(const ValueKey('settings_color_theme')));
        await tester.pumpAndSettle();
        final tile = find.byKey(ValueKey('color_theme_${option.name}'));
        await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(theme.colorTheme.value, original);
        await tester.tap(find.byKey(const ValueKey('theme_picker_done')));
        await tester.pumpAndSettle();
        expect(theme.colorTheme.value, option);
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
          option.palette(theme.isDark.value).cream,
        );
        expect(find.byType(SettingsScreen), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('settings_color_theme')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('color_theme_lotus')), findsNothing);
    },
  );

  testWidgets(
    'mounted page backgrounds update when only the color choice changes',
    (tester) async {
      final theme = await initialize();
      theme.setMode(AppThemeMode.dark);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final page in <Widget>[
        const FamilyDashboardScreen(),
        BahubaliDetailScreen(storyOverride: parshvanathStory()),
      ]) {
        await tester.pumpWidget(
          Obx(
            () => GetMaterialApp(
              locale: LanguageService.english,
              translations: AppTranslations(),
              theme: theme.themeData,
              // Reuse the same widget: switching palettes must not require callers
              // to recreate a route or lose its local/controller state.
              home: page,
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final color in AppColorTheme.values) {
          theme.setColorTheme(color);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<Scaffold>(find.byType(Scaffold).first)
                .backgroundColor,
            color.palette(false).cream,
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
  );
}
