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

const _root = String.fromEnvironment('BALNADU_REVIEW_ROOT');
const _phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');

void main() {
  if (_root.isEmpty || !{'before', 'after'}.contains(_phase)) {
    throw StateError('Set BALNADU_REVIEW_ROOT and BALNADU_REVIEW_PHASE.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  final en = LanguageService.english;
  for (final (name, locale, dark, scale, reduced, size, offset) in [
    ('light', en, false, 1.0, false, const Size(390, 844), 267.88),
    ('dark', en, true, 1.0, false, const Size(390, 844), 267.88),
    ('text-160', en, false, 1.6, false, const Size(390, 844), 341.81),
    ('dark-text-160', en, true, 1.6, false, const Size(390, 844), 341.81),
    ('reduced-motion', en, false, 1.0, true, const Size(390, 844), 267.88),
    ('small-text-200', en, false, 2.0, false, const Size(320, 700), 341.81),
    if (_phase == 'after') ...[
      (
        'kannada',
        LanguageService.kannada,
        false,
        1.6,
        false,
        const Size(390, 844),
        341.81,
      ),
      (
        'hindi',
        LanguageService.hindi,
        true,
        1.6,
        false,
        const Size(390, 844),
        341.81,
      ),
    ],
  ]) {
    testWidgets('Settings header $_phase $name', (tester) async {
      final theme = await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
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
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      await _capture(tester, boundary, 'screenshots/$_phase/$name-top.png');
      scroll.jumpTo(offset);
      await tester.pumpAndSettle();
      await _capture(
        tester,
        boundary,
        'screenshots/$_phase/$name-scrolled.png',
      );

      if (name == 'light' || reduced) {
        // Timestamped widget frames with a continuous sweep and two reversals.
        final offsets = <double>[
          for (var step = 0; step <= 27; step++) step * 12.0,
          for (var step = 1; step <= 14; step++) 324 - step * 20.0,
          for (var step = 1; step <= 9; step++) 44 + step * 28.0,
          for (var step = 1; step <= 16; step++) 296 - step * 18.5,
        ];
        for (final (index, value) in offsets.indexed) {
          scroll.jumpTo(value);
          await tester.pump(const Duration(milliseconds: 40));
          final frame = index.toString().padLeft(3, '0');
          await _capture(tester, boundary, 'frames/$_phase/$name/$frame.png');
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$_root/$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
