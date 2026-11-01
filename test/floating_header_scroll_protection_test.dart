import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  testWidgets(
    'floating header fits every palette, width, script and text scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const titleKey = ValueKey('matrix_title');
      const backKey = ValueKey('matrix_back');
      const actionKey = ValueKey('matrix_action');
      const titles = {
        'en': 'Family Dashboard',
        'hi': 'परिवार की पढ़ने की प्रगति',
        'kn': 'ಕುಟುಂಬದ ಓದುವ ಪ್ರಗತಿ',
      };
      for (final width in [
        320.0,
        360.0,
        390.0,
        412.0,
        430.0,
        600.0,
        800.0,
        1024.0,
        1440.0,
      ]) {
        tester.view.physicalSize = Size(width, 900);
        for (final family in AppColorTheme.values) {
          for (final dark in [false, true]) {
            final palette = family.palette(dark);
            AppColors.palette = palette;
            for (final locale in LanguageService.supported) {
              Get.locale = locale;
              for (final scale in [1.0, 1.6, 2.0, 3.2]) {
                final name =
                    '${family.name}/$dark/${locale.languageCode}/${width}dp/${scale}x';
                await tester.pumpWidget(
                  GetMaterialApp(
                    locale: locale,
                    theme: AppTheme.forLocale(locale, palette),
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        padding: const EdgeInsets.only(top: 32, bottom: 24),
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: child!,
                    ),
                    home: Scaffold(
                      body: SafeArea(
                        child: FloatingPageOverlay(
                          header: FloatingPageHeader(
                            title: titles[locale.languageCode]!,
                            titleKey: titleKey,
                            backKey: backKey,
                            trailing: const SizedBox(
                              key: actionKey,
                              width: 50,
                              height: 50,
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                );
                await tester.pump();
                final header = tester.getRect(find.byType(FloatingPageHeader));
                final title = tester.getRect(find.byKey(titleKey));
                final back = tester.getRect(find.byKey(backKey));
                final action = tester.getRect(find.byKey(actionKey));
                expect(header.top, 40, reason: name);
                expect(back.size, const Size(50, 50), reason: name);
                expect(title.center.dx, closeTo(width / 2, .1), reason: name);
                expect(title.overlaps(back), isFalse, reason: name);
                expect(title.overlaps(action), isFalse, reason: name);
                expect(find.byType(AppBar), findsNothing, reason: name);
                expect(
                  find.ancestor(
                    of: find.byKey(titleKey),
                    matching: find.byType(GlassSurface),
                  ),
                  findsNothing,
                  reason: name,
                );
                final clipBounds = tester.getRect(
                  find.byKey(const ValueKey('floating_header_content_clip')),
                );
                expect(
                  clipBounds.top,
                  greaterThanOrEqualTo(header.bottom),
                  reason: name,
                );
                expect(tester.takeException(), isNull, reason: name);
              }
            }
          }
        }
      }
    },
  );

  testWidgets('scrolling paint stays outside transparent fixed chrome', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundaryKey = GlobalKey();
    const titleKey = ValueKey('paint_title');
    const backKey = ValueKey('paint_back');
    const ground = Color(0xff153746);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: boundaryKey,
          child: Scaffold(
            backgroundColor: ground,
            body: FloatingPageOverlay(
              header: FloatingPageHeader(
                title: 'Settings',
                titleKey: titleKey,
                backKey: backKey,
                onBack: () {},
              ),
              child: ListView(
                controller: controller,
                children: const [
                  SizedBox(height: 2400, child: ColoredBox(color: Colors.red)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = tester.getRect(find.byKey(titleKey));
    final back = tester.getRect(find.byKey(backKey));
    final render =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    for (final offset in [
      0.0,
      50.0,
      150.0,
      800.0,
      1500.0,
      double.infinity,
      0.0,
    ]) {
      controller.jumpTo(offset.clamp(0, controller.position.maxScrollExtent));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(titleKey)), title);
      expect(tester.getRect(find.byKey(backKey)), back);
      final sample = await tester.runAsync(() async {
        final image = await render.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final result = (image.width, bytes!.buffer.asUint8List());
        image.dispose();
        return result;
      });
      // Between the controls, the exact page ground must survive. Red scroll
      // content and an enclosing header tint would both change these pixels.
      for (final point in [
        const Offset(4, 24),
        const Offset(90, 24),
        const Offset(300, 24),
        const Offset(386, 24),
      ]) {
        final index = (point.dy.toInt() * sample!.$1 + point.dx.toInt()) * 4;
        expect(sample.$2.sublist(index, index + 4), [21, 55, 70, 255]);
      }
    }
  });

  testWidgets('focused content reveals below the header and remains tappable', (
    tester,
  ) async {
    var taps = 0;
    const target = ValueKey('reveal_target');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FloatingPageOverlay(
            header: FloatingPageHeader(title: 'Settings', onBack: () {}),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 1000),
                  TextButton(
                    key: target,
                    onPressed: () => taps++,
                    child: const Text('Reveal action'),
                  ),
                  const SizedBox(height: 1000),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(find.byKey(target)));
    await tester.pumpAndSettle();
    final viewport = tester.getRect(
      find.byKey(const ValueKey('floating_header_content_clip')),
    );
    expect(
      tester.getRect(find.byKey(target)).top,
      greaterThanOrEqualTo(viewport.top),
    );
    await tester.tap(find.byKey(target));
    expect(taps, 1);
  });
}
