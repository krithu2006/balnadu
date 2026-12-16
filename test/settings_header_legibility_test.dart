import 'package:jain_stories_app/services/settings_service.dart';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

final _title = find.byKey(const ValueKey('settings_header_title'));
final _back = find.byKey(const ValueKey('settings_back_button'));
final _scroll = find.byType(Scrollable).first;

Future<void> _mount(
  WidgetTester tester,
  GlobalKey boundary, {
  required Locale locale,
  required double scale,
  required bool dark,
  bool disableAnimations = false,
  bool accessibleNavigation = false,
  double width = 390,
  bool pushRoute = false,
}) async {
  final theme = await initialize();
  Get.find<LanguageService>().currentLocale.value = locale;
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, width < 390 ? 700 : 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final settings = RepaintBoundary(
    key: boundary,
    child: const SettingsScreen(),
  );
  await tester.pumpWidget(
    GetMaterialApp(
      locale: locale,
      translations: AppTranslations(),
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: disableAnimations,
          accessibleNavigation: accessibleNavigation,
        ),
        child: child!,
      ),
      home: pushRoute ? const Scaffold(body: Text('Previous page')) : settings,
    ),
  );
  if (pushRoute) {
    Navigator.of(
      tester.element(find.text('Previous page')),
    ).push<void>(MaterialPageRoute(builder: (_) => settings));
  }
  await tester.pumpAndSettle();
}

Future<Uint8List> _pixels(
  WidgetTester tester,
  GlobalKey key,
  Rect region,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final pixels = BytesBuilder(copy: false);
      for (var y = region.top.ceil(); y < region.bottom.floor(); y++) {
        final start = (y * image.width + region.left.ceil()) * 4;
        final count = (region.right.floor() - region.left.ceil()) * 4;
        pixels.add(data.buffer.asUint8List(data.offsetInBytes + start, count));
      }
      return pixels.takeBytes();
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final (dark, scale, reduced, accessible, offset) in [
    (false, 1.6, false, false, 341.81),
    (true, 1.6, false, false, 341.81),
    (false, 1.0, true, false, 267.88),
    (true, 1.0, false, true, 267.88),
  ]) {
    testWidgets(
      'Settings lens remains stable while sampling scrolling paint ($dark/$scale/$reduced/$accessible)',
      (tester) async {
        final boundary = GlobalKey();
        await _mount(
          tester,
          boundary,
          locale: LanguageService.english,
          scale: scale,
          dark: dark,
          disableAnimations: reduced,
          accessibleNavigation: accessible,
        );
        final scroll = tester.state<ScrollableState>(_scroll).position;
        final topTitle = tester.getRect(_title);
        final fixedBack = tester.getRect(_back);
        scroll.jumpTo(offset);
        await tester.pumpAndSettle();
        final title = tester.getRect(_title);
        final back = tester.getRect(_back);
        expect(back, fixedBack);
        expect(title == topTitle, reduced || accessible);
        expect(title.overlaps(back), isFalse);
        expect(
          tester.renderObject<RenderParagraph>(_title).didExceedMaxLines,
          isFalse,
        );
        final context = tester.element(_title);
        final foreground = tester.widget<Text>(_title).style!.color!;
        final background = Theme.of(context).colorScheme.surface;
        final luminances = [
          foreground.computeLuminance(),
          background.computeLuminance(),
        ]..sort();
        expect(
          (luminances.last + .05) / (luminances.first + .05),
          greaterThanOrEqualTo(4.5),
        );
        final titleCore = title.deflate(8);
        final backCore = Rect.fromCenter(
          center: back.center,
          width: 18,
          height: 18,
        );
        const outsideLenses = Rect.fromLTWH(260, 30, 85, 30);
        final titlePixels = await _pixels(tester, boundary, titleCore);
        final backPixels = await _pixels(tester, boundary, backCore);
        final bodyPixels = await _pixels(tester, boundary, outsideLenses);
        scroll.jumpTo(offset + 32);
        await tester.pumpAndSettle();
        expect(tester.getRect(_title), title);
        expect(tester.getRect(_back), back);
        expect(
          listEquals(titlePixels, await _pixels(tester, boundary, titleCore)),
          isFalse,
        );
        expect(
          listEquals(backPixels, await _pixels(tester, boundary, backCore)),
          isFalse,
        );
        expect(
          listEquals(
            bodyPixels,
            await _pixels(tester, boundary, outsideLenses),
          ),
          isFalse,
        );
      },
    );
  }

  for (final locale in LanguageService.supported) {
    for (final dark in [false, true]) {
      testWidgets(
        '320 dp Settings header fits ${locale.languageCode} at 100/160/200% (dark=$dark)',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 700);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final theme = await initialize();
          Get.find<LanguageService>().currentLocale.value = locale;
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          final scale = ValueNotifier(1.0);
          addTearDown(scale.dispose);
          await tester.pumpWidget(
            GetMaterialApp(
              locale: locale,
              translations: AppTranslations(),
              theme: AppTheme.forLocale(locale, theme.activePalette),
              builder: (context, child) => ValueListenableBuilder(
                valueListenable: scale,
                builder: (context, value, _) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(value)),
                  child: child!,
                ),
              ),
              home: const SettingsScreen(),
            ),
          );
          await tester.pumpAndSettle();
          for (final value in [1.0, 1.6, 2.0]) {
            scale.value = value;
            await tester.pumpAndSettle();
            final position = tester.state<ScrollableState>(_scroll).position;
            final back = tester.getRect(_back);
            expect(back.size, const Size(48, 48));
            for (final offset in [0.0, 54.0, 210.0, 22.0, 341.81, 0.0]) {
              position.jumpTo(offset);
              await tester.pump();
              final title = tester.getRect(_title);
              expect(title.left, greaterThanOrEqualTo(0));
              expect(title.right, lessThanOrEqualTo(320));
              expect(title.overlaps(back), isFalse);
              expect(
                tester.renderObject<RenderParagraph>(_title).didExceedMaxLines,
                isFalse,
              );
              expect(tester.getRect(_back), back);
              expect(tester.takeException(), isNull);
            }
          }
        },
      );
    }
  }

  testWidgets('Settings keyboard reveal and Back keep their native targets', (
    tester,
  ) async {
    await _mount(
      tester,
      GlobalKey(),
      locale: LanguageService.english,
      scale: 2,
      dark: false,
      accessibleNavigation: true,
      width: 320,
      pushRoute: true,
    );
    final appearance = find.byKey(const ValueKey('settings_text_size_2'));
    await tester.scrollUntilVisible(appearance, 110, scrollable: _scroll);
    final ink = find
        .descendant(of: appearance, matching: find.byType(InkWell))
        .first;
    final node = tester.widget<InkWell>(ink).focusNode!;
    ReadingOrderTraversalPolicy().requestFocusCallback(node);
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    expect(
      tester.getRect(ink).top,
      greaterThanOrEqualTo(
        tester.getRect(find.byType(FloatingPageHeader)).bottom,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(Get.find<SettingsService>().textSize.value, ReaderTextSize.large);
    expect(tester.getSize(_back), const Size(48, 48));
    final semantics = tester.getSemantics(_back);
    expect(
      semantics,
      isSemantics(isButton: true, hasTapAction: true, label: 'Back'),
    );
    await tester.tap(_back);
    await tester.pumpAndSettle();
    expect(find.text('Previous page'), findsOneWidget);
  });
}
