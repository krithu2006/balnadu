import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import 'color_theme_test.dart' show initialize;
import '../tool/comic_floating_review_test.dart' show loadFonts;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final color in [
    AppColorTheme.signature,
    AppColorTheme.peacock,
    AppColorTheme.mango,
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
          await tester.pumpWidget(
            GetMaterialApp(
              theme: theme.themeData.copyWith(platform: TargetPlatform.android),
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
          await tester.pumpAndSettle();
          // Finish asset decoding before comparing frames; loading the hero
          // image is unrelated to pointer/scroll state.
          var imagesReady = false;
          await tester.runAsync(() async {
            Future.wait([
              for (final image in tester.widgetList<Image>(find.byType(Image)))
                precacheImage(
                  image.image,
                  tester.element(find.byType(ProfileTab)),
                ),
            ]).then((_) => imagesReady = true);
          });
          for (var attempt = 0; attempt < 100 && !imagesReady; attempt++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(imagesReady, isTrue, reason: 'Profile artwork must decode');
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

          // The vector loads independently of the raster hero. Compare only
          // fully painted frames, never the initial palette undercoat.
          final artwork = find.descendant(
            of: find.byType(VectorGraphic),
            matching: find.byType(FittedBox),
          );
          for (var i = 0; i < 100 && artwork.evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(artwork, findsOneWidget);
          await tester.pumpAndSettle();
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
          expect(theme.mode.value, AppThemeMode.light);
          await drag.up();
          await tester.pumpAndSettle();
          expect(await pixels('released'), idle);
          await tester.fling(
            find.byKey(const ValueKey('profile_main_scroll')),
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
