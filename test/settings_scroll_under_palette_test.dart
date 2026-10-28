import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import 'color_theme_test.dart' show initialize;
import '../tool/comic_floating_review_test.dart' show loadFonts;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('Settings scroll edge shields the header in all 16 palettes', (
    tester,
  ) async {
    final theme = await initialize();
    await Get.find<LanguageService>().init();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      Obx(
        () => GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          theme: theme.themeData,
          home: RepaintBoundary(key: boundary, child: const SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scroll = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const ValueKey('settings_main_scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;

    for (final dark in [false, true]) {
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      for (final colorTheme in AppColorTheme.values) {
        theme.setColorTheme(colorTheme);
        await tester.pumpAndSettle();
        scroll.jumpTo(250);
        await tester.pumpAndSettle();
        final background = theme.activePalette.background;
        final pixel = await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final offset = (60 * image.width + 150) * 4;
          final data = bytes!.buffer.asUint8List();
          final sample = Color.fromARGB(
            data[offset + 3],
            data[offset],
            data[offset + 1],
            data[offset + 2],
          );
          image.dispose();
          return sample;
        });
        expect(
          pixel,
          background,
          reason: '${colorTheme.name} ${dark ? 'dark' : 'light'} header',
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
