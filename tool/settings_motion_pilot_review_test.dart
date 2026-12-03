import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const reviewRoot = String.fromEnvironment('BALNADU_REVIEW_ROOT');
const phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');
const switchKey = 'settings_dyslexia_font_switch_track';

void main() {
  if (reviewRoot.isEmpty || !{'before', 'after'}.contains(phase)) {
    throw StateError('Set BALNADU_REVIEW_ROOT and BALNADU_REVIEW_PHASE.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final (name, dark, locale, scale, reduced) in [
    ('light', false, LanguageService.english, 1.0, false),
    ('dark', true, LanguageService.english, 1.0, false),
    if (phase == 'after') ...[
      ('kannada', false, LanguageService.kannada, 1.0, false),
      ('hindi', false, LanguageService.hindi, 1.0, false),
      ('large-text', false, LanguageService.english, 1.6, false),
      ('reduced-motion', false, LanguageService.english, 1.0, true),
    ],
  ]) {
    testWidgets('Settings $phase $name', (tester) async {
      final theme = await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: child!,
          ),
          home: RepaintBoundary(key: boundary, child: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final track = find.byKey(const ValueKey(switchKey));
      await Scrollable.ensureVisible(tester.element(track), alignment: .52);
      await tester.pumpAndSettle();
      await capture(tester, boundary, 'screenshots/$phase/$name.png');

      if (name == 'light' || name == 'reduced-motion') {
        final center = tester.getCenter(track);
        final rapid = name == 'light' && phase == 'after';
        TestGesture? pointer;
        for (var frame = 0; frame < 30; frame++) {
          if (frame == 2 || (rapid && (frame == 11 || frame == 15))) {
            pointer = await tester.startGesture(center);
          }
          if (frame == 6 || (rapid && (frame == 13 || frame == 17))) {
            await pointer!.up();
          }
          await tester.pump(
            frame == 0 ? Duration.zero : const Duration(milliseconds: 40),
          );
          final number = frame.toString().padLeft(3, '0');
          await capture(tester, boundary, 'frames/$phase/$name/$number.png');
          if (phase == 'after' && name == 'light' && frame == 5) {
            await capture(tester, boundary, 'screenshots/after/pressed.png');
          }
        }
        if (reduced) {
          await capture(
            tester,
            boundary,
            'screenshots/after/reduced-motion-on.png',
          );
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> capture(WidgetTester tester, GlobalKey key, String path) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$reviewRoot/$path');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
