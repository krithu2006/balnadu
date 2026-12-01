import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/responsive_layout.dart';
import 'package:jain_stories_app/widgets/settings_scroll_under_header.dart';

import 'color_theme_test.dart' show initialize;
import '../tool/comic_floating_review_test.dart' show loadFonts;

Future<(int, Uint8List)> _pixels(
  WidgetTester tester,
  GlobalKey boundary,
) async => (await tester.runAsync(() async {
  final render =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await render.toImage(pixelRatio: 1);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final result = (image.width, bytes!.buffer.asUint8List());
  image.dispose();
  return result;
}))!;

List<int> _sample((int, Uint8List) pixels, int x, int y) {
  final start = (y * pixels.$1 + x) * 4;
  return pixels.$2.sublist(start, start + 4);
}

double _patchDifference(
  (int, Uint8List) first,
  (int, Uint8List) second,
  int centerX,
  int centerY,
) {
  var difference = 0;
  var samples = 0;
  for (var y = centerY - 2; y <= centerY + 2; y++) {
    for (var x = centerX - 2; x <= centerX + 2; x++) {
      final a = _sample(first, x, y);
      final b = _sample(second, x, y);
      for (var channel = 0; channel < 3; channel++) {
        difference += (a[channel] - b[channel]).abs();
        samples++;
      }
    }
  }
  return difference / samples;
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets(
    'Settings content underlaps local glass without a tinted strip in16 palettes',
    (tester) async {
      final theme = await initialize();
      await Get.find<LanguageService>().init();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final boundary = GlobalKey();
      final page = ValueNotifier<Widget>(const SettingsScreen());
      addTearDown(page.dispose);
      await tester.pumpWidget(
        Obx(
          () => GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            theme: theme.themeData,
            home: ValueListenableBuilder<Widget>(
              valueListenable: page,
              builder: (context, screen, _) =>
                  RepaintBoundary(key: boundary, child: screen),
            ),
          ),
        ),
      );

      for (final dark in [false, true]) {
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        for (final family in AppColorTheme.values) {
          theme.setColorTheme(family);
          page.value = SettingsScreen(key: ValueKey('${family.name}/$dark'));
          await tester.pumpAndSettle();
          final name = '${family.name}/${dark ? 'dark' : 'light'}';
          final source = tester.widget<Scaffold>(
            find.descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scaffold),
            ),
          );
          final stack = source.body! as Stack;
          final body = tester.widget<FloatingPageScrollView>(
            find.byKey(const ValueKey('settings_main_scroll')),
          );
          final scroll = tester
              .state<ScrollableState>(
                find.descendant(
                  of: find.byKey(const ValueKey('settings_main_scroll')),
                  matching: find.byType(Scrollable),
                ),
              )
              .position;
          final header = tester.getRect(find.byType(FloatingPageHeader));
          final back = tester.getRect(
            find.byKey(const ValueKey('settings_back_button')),
          );
          final top = await _pixels(tester, boundary);
          scroll.jumpTo(250);
          await tester.pumpAndSettle();
          final under = await _pixels(tester, boundary);
          final language = find.text('settings_language'.tr);
          final actualLanguageTop = tester.getRect(language).top;
          final collapsedHeader = tester.getRect(
            find.byType(FloatingPageHeader),
          );
          expect(collapsedHeader.top, header.top);
          expect(collapsedHeader.left, header.left);
          expect(collapsedHeader.width, header.width);
          expect(collapsedHeader.height, lessThan(header.height));
          expect(
            tester.getRect(find.byKey(const ValueKey('settings_back_button'))),
            back,
          );
          final y = (header.bottom + 16).ceil();
          expect(
            _sample(under, 150, y),
            isNot(_sample(top, 150, y)),
            reason: name,
          );

          // Reuse the same scroll-aware layout with a transparent header, so
          // both captures compare equivalent viewport geometry.
          final referenceController = ScrollController();
          page.value = Scaffold(
            backgroundColor: source.backgroundColor,
            body: Stack(
              children: [
                for (final child in stack.children)
                  if (child is Positioned) child,
                SafeArea(
                  child: ResponsiveContent(
                    maxWidth: 760,
                    child: FloatingPageOverlay(
                      header: const SizedBox.shrink(),
                      collapseOnScroll: true,
                      protectScrollUnder: false,
                      child: SettingsScrollUnderProtection(
                        child: FloatingPageScrollView(
                          controller: referenceController,
                          padding: body.padding,
                          children: (body.delegate! as SliverChildListDelegate)
                              .children,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          referenceController.jumpTo(250);
          await tester.pumpAndSettle();
          final referenceLanguageTop = tester.getRect(language).top;
          referenceController.jumpTo(
            referenceController.offset +
                referenceLanguageTop -
                actualLanguageTop,
          );
          await tester.pumpAndSettle();
          final reference = await _pixels(tester, boundary);
          for (final point in [
            Offset(150, y.toDouble()),
            Offset(280, y.toDouble()),
            const Offset(4, 32),
            const Offset(386, 32),
          ]) {
            expect(
              _patchDifference(
                under,
                reference,
                point.dx.toInt(),
                point.dy.toInt(),
              ),
              lessThanOrEqualTo(2.0),
              reason: '$name outside lenses at$point',
            );
          }
          expect(find.byType(LiquidNavigationGlass), findsNothing);
          expect(tester.takeException(), isNull, reason: name);
          page.value = const SizedBox.shrink();
          await tester.pump();
          referenceController.dispose();
        }
      }
    },
  );
}
