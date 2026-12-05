import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/phase_03a_reader_review_test.dart' show capture, root;
import 'color_theme_test.dart' show initialize;

const _lineSpacing = 'settings_line_spacing';
Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _mount(
  WidgetTester tester,
  GlobalKey boundary, {
  required Locale locale,
  required double width,
  required double scale,
  bool dark = false,
  bool accessibleNavigation = false,
  bool disableAnimations = false,
}) async {
  final theme = await initialize();
  Get.find<LanguageService>().currentLocale.value = locale;
  theme.setColorTheme(dark ? AppColorTheme.mango : AppColorTheme.signature);
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      locale: locale,
      translations: AppTranslations(),
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          accessibleNavigation: accessibleNavigation,
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: RepaintBoundary(key: boundary, child: const SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

int _lines(WidgetTester tester, Finder choice) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: choice, matching: find.byType(RichText)).first,
  );
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    ),
  );
  return boxes.map((box) => box.top).toSet().length;
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final (locale, width, dark) in [
    (LanguageService.english, 320.0, false),
    (LanguageService.kannada, 360.0, true),
    (LanguageService.hindi, 320.0, false),
  ]) {
    testWidgets(
      'Settings segmented labels at 200 percent ${locale.languageCode} ${width.toInt()} dp',
      (tester) async {
        final boundary = GlobalKey();
        await _mount(
          tester,
          boundary,
          locale: locale,
          width: width,
          scale: 2,
          dark: dark,
          accessibleNavigation: dark,
          disableAnimations: !dark,
        );
        final track = _key('${_lineSpacing}_track');
        final options = List.generate(
          3,
          (index) => _key('${_lineSpacing}_$index'),
        );
        await Scrollable.ensureVisible(tester.element(track), alignment: .35);
        await tester.pumpAndSettle();
        if (root.isNotEmpty) {
          await capture(
            tester,
            boundary,
            'screenshots/${locale.languageCode}-settings-segments-200.png',
          );
        }
        expect(
          [for (final option in options) _lines(tester, option)],
          [1, 1, 1],
          reason:
              'Every translated line-spacing label must remain on one line here',
        );
        for (final option in options) {
          expect(tester.getSize(option).shortestSide, greaterThanOrEqualTo(48));
        }
        final semantics = tester.ensureSemantics();
        try {
          await tester.pump();
          expect(
            tester.getSemantics(options[1]),
            isSemantics(
              isSelected: true,
              isButton: true,
              label: 'line_spacing_normal'.tr,
            ),
          );
        } finally {
          semantics.dispose();
        }
        final activeInk = find.descendant(
          of: options[1],
          matching: find.byType(InkWell),
        );
        tester.widget<InkWell>(activeInk).focusNode!.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(
          Get.find<SettingsService>().lineSpacing.value,
          LineSpacing.relaxed,
        );
        expect(
          tester.getRect(_key('${_lineSpacing}_capsule')),
          tester.getRect(options[2]),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Settings keeps its horizontal segments when text fits', (
    tester,
  ) async {
    await _mount(
      tester,
      GlobalKey(),
      locale: LanguageService.english,
      width: 430,
      scale: 1,
    );
    final first = tester.getTopLeft(_key('${_lineSpacing}_0'));
    final last = tester.getTopLeft(_key('${_lineSpacing}_2'));
    expect(last.dy, first.dy);
    expect(last.dx, greaterThan(first.dx));
  });
}
