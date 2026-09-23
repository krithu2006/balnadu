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
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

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
          // Raster tests use the test font. Ignore only unavailable bundled
          // Google Fonts, as in share_card_render_test; propagate other errors.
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
                      body: Stack(
                        children: [
                          const Positioned.fill(child: ProfileTab()),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: GlassNavCluster(
                              selectedIndex: 2,
                              onDestinationSelected: (_) =>
                                  fail('Scrolling must not select a tab'),
                              homeLabel: 'Home',
                              searchLabel: 'Search',
                              profileLabel: 'Profile',
                            ),
                          ),
                        ],
                      ),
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
          // Finish asset decoding before comparing frames; loading the hero
          // image is unrelated to pointer/scroll state.
          await tester.runAsync(
            () => Future.wait([
              for (final image in tester.widgetList<Image>(find.byType(Image)))
                precacheImage(
                  image.image,
                  tester.element(find.byType(ProfileTab)),
                ),
            ]),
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
          // Repeat at the lower edge after a ballistic scroll, including the
          // floating navigation material in the pixel comparison.
          scroll.position.jumpTo(scroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          final bottom = await pixels('bottom-idle');
          final upward = await tester.startGesture(const Offset(370, 350));
          await upward.moveBy(const Offset(0, -25));
          await upward.moveBy(const Offset(0, -100));
          await tester.pump(const Duration(milliseconds: 200));
          expect(await pixels('bottom-held'), bottom);
          await upward.up();
          await tester.pumpAndSettle();
          expect(await pixels('bottom-released'), bottom);
          expect(
            tester
                .widget<GlassNavCluster>(find.byType(GlassNavCluster))
                .selectedIndex,
            2,
          );
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
