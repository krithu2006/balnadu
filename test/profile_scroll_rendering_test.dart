import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(Get.reset);
  for (final color in [
    AppColorTheme.signature,
    AppColorTheme.peacock,
    AppColorTheme.aurora,
  ]) {
    for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
      testWidgets(
        'Profile held edge drag preserves pixels: ${color.name} ${mode.name}',
        (tester) async {
          final theme = await initialize();
          theme.setColorTheme(color);
          theme.setMode(mode);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final capture = GlobalKey();
          await runZonedGuarded(
            () async {
              await tester.pumpWidget(
                GetMaterialApp(
                  theme: theme.themeData.copyWith(
                    platform: TargetPlatform.android,
                  ),
                  home: RepaintBoundary(
                    key: capture,
                    child: Scaffold(
                      backgroundColor: AppColors.cream,
                      body: const ProfileTab(),
                    ),
                  ),
                ),
              );
            },
            (error, stack) {
              if (!error.toString().contains(
                'GoogleFonts.config.allowRuntimeFetching is false',
              )) {
                Error.throwWithStackTrace(error, stack);
              }
            },
          );
          await tester.pumpAndSettle();
          Future<List<int>> pixels(String label) async {
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            return (await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 1);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              );
              final output = Platform.environment['PROFILE_SCROLL_OUT'];
              if (output != null) {
                final png = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await File(
                  '$output-${color.name}-${mode.name}-$label.png',
                ).writeAsBytes(png!.buffer.asUint8List());
              }
              image.dispose();
              return bytes!.buffer.asUint8List().toList();
            }))!;
          }

          final idle = await pixels('idle');
          final fills = tester
              .widgetList<GlassSurface>(find.byType(GlassSurface))
              .map((w) => w.fill)
              .toList();
          // Pull down at the top boundary, then hold: content offset stays zero.
          final drag = await tester.startGesture(const Offset(370, 350));
          await drag.moveBy(const Offset(0, 25));
          await drag.moveBy(const Offset(0, 100));
          await tester.pump(const Duration(milliseconds: 200));
          final scroll = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          expect(scroll.position.pixels, 0);
          expect(
            await pixels('held'),
            idle,
            reason:
                'Held overscroll must not change the glass backdrop/compositing.',
          );
          expect(
            tester
                .widgetList<GlassSurface>(find.byType(GlassSurface))
                .map((w) => w.fill)
                .toList(),
            fills,
          );
          expect(theme.colorTheme.value, color);
          expect(theme.mode.value, mode);
          await drag.up();
          await tester.pumpAndSettle();
          expect(await pixels('released'), idle);
          await tester.fling(
            find.byType(ListView).first,
            const Offset(0, -220),
            1500,
          );
          await tester.pumpAndSettle();
          expect(scroll.position.pixels, greaterThan(0));
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
