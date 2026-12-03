import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const reviewRoot = String.fromEnvironment('BALNADU_REVIEW_ROOT');
const phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');
const readingFontTrack = 'settings_dyslexia_font_switch_track';
const touchFeedback = bool.fromEnvironment('BALNADU_REVIEW_TOUCH_FEEDBACK');

void main() {
  if (reviewRoot.isEmpty || !{'before', 'after'}.contains(phase)) {
    throw StateError('Set BALNADU_REVIEW_ROOT and BALNADU_REVIEW_PHASE.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final (name, dark, locale, scale, reduced) in [
    ('light', false, LanguageService.english, 1.0, false),
    ('dark', true, LanguageService.english, 1.0, false),
    if (phase == 'after' || touchFeedback) ...[
      ('kannada', false, LanguageService.kannada, 1.0, false),
      ('hindi', false, LanguageService.hindi, 1.0, false),
      ('large-text', false, LanguageService.english, 1.6, false),
      ('reduced-motion', false, LanguageService.english, 1.0, true),
    ],
  ]) {
    testWidgets('Settings $phase $name', (tester) async {
      final theme = await initialize();
      if (touchFeedback) {
        Get.put(
          BalnaduHapticService(
            enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
            driver: NoopHapticDriver(),
            platform: TargetPlatform.android,
            isWeb: false,
          ),
        );
      }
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
      if (touchFeedback && (scale > 1 || reduced)) {
        await captureHeaderEvidence(tester, boundary, name);
      }
      final track = find.byKey(
        ValueKey(
          touchFeedback
              ? 'settings_app_touch_feedback_switch_track'
              : readingFontTrack,
        ),
      );
      await Scrollable.ensureVisible(tester.element(track), alignment: .52);
      await tester.pumpAndSettle();
      await capture(tester, boundary, 'screenshots/$phase/$name.png');

      if (name == 'light' || name == 'reduced-motion') {
        final center = tester.getCenter(track);
        final rapid = name == 'light' && (phase == 'after' || touchFeedback);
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
        if (reduced && phase == 'after') {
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

Future<void> captureHeaderEvidence(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
) async {
  final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
  final title = find.byKey(const ValueKey('settings_header_title'));
  List<double> rect(Finder finder) {
    final box = tester.getRect(finder);
    return [
      box.left,
      box.top,
      box.right,
      box.bottom,
    ].map((value) => (value * 100).round() / 100).toList();
  }

  Map<String, Object> geometry() => {
    'scroll_offset_dp': (scroll.position.pixels * 100).round() / 100,
    'header_title_dp': rect(title),
    'appearance_label_dp': rect(find.text('settings_appearance'.tr)),
    'header_back_dp': rect(find.byKey(const ValueKey('settings_back_button'))),
    'reading_font_track_dp': rect(find.byKey(const ValueKey(readingFontTrack))),
  };
  final top = geometry();
  await capture(tester, boundary, 'header/$phase/$name-top.png');
  await Scrollable.ensureVisible(
    tester.element(find.byKey(const ValueKey(readingFontTrack))),
    alignment: .52,
  );
  await tester.pumpAndSettle();
  final scrolled = geometry();
  await capture(tester, boundary, 'header/$phase/$name-scrolled.png');
  final file = File('$reviewRoot/header/$phase/$name.json');
  file.writeAsStringSync(
    const JsonEncoder.withIndent(
      '  ',
    ).convert({'top': top, 'scrolled_to_reading_font': scrolled}),
  );
}
