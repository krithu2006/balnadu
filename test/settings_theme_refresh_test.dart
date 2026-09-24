import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  testWidgets(
    'Settings chrome and controls refresh in place across appearance and color changes',
    (tester) async {
      final theme = await initialize();
      theme.setColorTheme(AppColorTheme.ocean);
      theme.setMode(AppThemeMode.dark);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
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
      final mountedRoute = tester.state(find.byType(SettingsScreen));

      void expectCurrentPalette() {
        final palette = theme.activePalette;
        expect(tester.state(find.byType(SettingsScreen)), same(mountedRoute));
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
          palette.background,
        );
        expect(
          tester.widget<Text>(find.text('settings_title'.tr)).style!.color,
          palette.primaryText,
        );
        final back = find.ancestor(
          of: find.byKey(const ValueKey('settings_back_button')),
          matching: find.byType(RoundGlassBackButton),
        );
        expect(back, findsOneWidget);
        final backIcon = tester.widget<Icon>(
          find.descendant(
            of: back,
            matching: find.byIcon(Icons.arrow_back_rounded),
          ),
        );
        expect(backIcon.color, palette.primaryAccent);
        final chrome = tester.widget<GlassSurface>(
          find.descendant(of: back, matching: find.byType(GlassSurface)).first,
        );
        expect(chrome.fill, palette.surface.withValues(alpha: .54));
        final group = find
            .byWidgetPredicate(
              (widget) =>
                  widget is GlassSurface &&
                  widget.blurSigma == 0 &&
                  widget.borderRadius == BorderRadius.circular(20),
            )
            .first;
        final fills = tester
            .widgetList<DecoratedBox>(
              find.descendant(of: group, matching: find.byType(DecoratedBox)),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .map((box) => box.color)
            .toList();
        final baseFill = AppColors.glassFill;
        final expectedGlass = palette.brightness == Brightness.dark
            ? baseFill.withValues(alpha: baseFill.a * .75)
            : baseFill;
        expect(fills, contains(expectedGlass));
        final appearanceIcon = tester.widget<Icon>(
          find.byIcon(Icons.light_mode_outlined),
        );
        expect(appearanceIcon.color, palette.primaryAccent);
        expect(
          tester
              .widget<Text>(
                find.text(
                  theme.mode.value == AppThemeMode.light
                      ? 'Light'
                      : theme.mode.value == AppThemeMode.dark
                      ? 'Dark'
                      : 'System',
                ),
              )
              .style!
              .color,
          palette.primaryAccent,
        );
      }

      expectCurrentPalette();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(theme.mode.value, AppThemeMode.light);
      expectCurrentPalette();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(theme.mode.value, AppThemeMode.dark);
      expectCurrentPalette();
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(theme.mode.value, AppThemeMode.system);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(theme.isDark.value, isFalse);
      expectCurrentPalette();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(theme.isDark.value, isTrue);
      expectCurrentPalette();
      theme.setColorTheme(AppColorTheme.lotus);
      await tester.pumpAndSettle();
      expectCurrentPalette();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
      expect(tester.takeException(), isNull);
    },
  );
}
