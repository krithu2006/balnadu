import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  testWidgets(
    'Settings and Family scroll under translucent title and back lenses',
    (tester) async {
      final theme = await initialize();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      for (final dark in [false, true]) {
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        for (final palette in AppColorTheme.values) {
          theme.setColorTheme(palette);
          for (final reduced in [false, true]) {
            for (final family in [false, true]) {
              await tester.pumpWidget(
                GetMaterialApp(
                  key: ValueKey((dark, palette, reduced, family)),
                  translations: AppTranslations(),
                  locale: LanguageService.english,
                  theme: AppTheme.forLocale(
                    LanguageService.english,
                    theme.activePalette,
                  ),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      disableAnimations: reduced,
                      accessibleNavigation: reduced,
                    ),
                    child: child!,
                  ),
                  home: family
                      ? const FamilyDashboardScreen()
                      : const SettingsScreen(),
                ),
              );
              await tester.pumpAndSettle();
              await tester.dragFrom(
                const Offset(160, 260),
                const Offset(0, -170),
              );
              await tester.pumpAndSettle();
              final header = find.byType(FloatingPageHeader).first;
              final lenses = tester.widgetList<GlassSurface>(
                find.descendant(
                  of: header,
                  matching: find.byType(GlassSurface),
                ),
              );
              final scene =
                  '${palette.name}/dark=$dark/reduced=$reduced/family=$family';
              expect(lenses, hasLength(2), reason: scene);
              for (final lens in lenses) {
                expect(lens.blurSigma, greaterThan(0), reason: scene);
                expect(lens.fill!.a, inExclusiveRange(0, .5), reason: scene);
              }
              expect(tester.takeException(), isNull, reason: scene);
            }
          }
        }
      }
    },
  );
}
