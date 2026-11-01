import 'package:flutter/material.dart';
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
                          child: FloatingPageScrollView(),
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
                expect(back.size, const Size(48, 48), reason: name);
                expect(title.left, greaterThan(back.right), reason: name);
                expect(title.overlaps(back), isFalse, reason: name);
                expect(title.overlaps(action), isFalse, reason: name);
                expect(find.byType(AppBar), findsNothing, reason: name);
                expect(
                  find.ancestor(
                    of: find.byKey(titleKey),
                    matching: find.byType(GlassSurface),
                  ),
                  findsOneWidget,
                  reason: name,
                );
                final clearance = tester
                    .widget<SliverPersistentHeader>(
                      find.byType(SliverPersistentHeader),
                    )
                    .delegate
                    .minExtent;
                expect(
                  clearance + 32,
                  greaterThanOrEqualTo(header.bottom),
                  reason: name,
                );
                expect(
                  tester.widget<Text>(find.byKey(titleKey)).overflow,
                  TextOverflow.ellipsis,
                  reason: name,
                );
                for (final lens in tester.widgetList<GlassSurface>(
                  find.byType(GlassSurface),
                )) {
                  expect(lens.blurSigma, 16, reason: name);
                  expect(lens.fill!.a, lessThanOrEqualTo(.121), reason: name);
                }
                expect(tester.takeException(), isNull, reason: name);
              }
            }
          }
        }
      }
    },
  );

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
            child: FloatingPageScrollView(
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
    final header = tester.getRect(find.byType(FloatingPageHeader));
    final viewport = tester.getRect(find.byType(Viewport));
    expect(
      viewport.top,
      0,
      reason: 'The body actually extends under the lenses.',
    );
    expect(
      tester.getRect(find.byKey(target)).top,
      greaterThanOrEqualTo(header.bottom),
    );
    await tester.tap(find.byKey(target));
    expect(taps, 1);
  });
}
