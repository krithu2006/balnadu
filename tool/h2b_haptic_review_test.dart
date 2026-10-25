// Opt-in production-widget screenshots; baseline library is isolated, never reverted.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment('H2B_REVIEW_PHASE', defaultValue: 'after');
const reviewRoot = String.fromEnvironment(
  'H2B_REVIEW_ROOT',
  defaultValue: '.codex-review/h2b_haptic',
);
const output = '$reviewRoot/screenshots/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final locale in [
    LanguageService.english,
    LanguageService.hindi,
    LanguageService.kannada,
  ]) {
    for (final width in [320.0, 390.0]) {
      for (final scale in [1.0, 1.6]) {
        for (final dark in [false, true]) {
          final stem =
              '${locale.languageCode}_${width.toInt()}_'
              '${scale == 1 ? 'normal' : 'large'}_${dark ? 'dark' : 'light'}';
          testWidgets('$phase compact Settings $stem', (t) async {
            final boundary = GlobalKey();
            await mount(
              t,
              boundary,
              const SettingsScreen(),
              dark: dark,
              width: width,
              height: 2400,
              locale: locale,
              scale: scale,
            );
            final c = Capture(t, boundary, stem);
            final row = find.byKey(
              const ValueKey('settings_app_touch_feedback_row'),
            );
            await t.scrollUntilVisible(row, 240, scrollable: mainScroll());
            await Scrollable.ensureVisible(t.element(row), alignment: .35);
            await t.pumpAndSettle();
            final card = find
                .ancestor(of: row, matching: find.byType(GlassSurface))
                .first;
            c.rect('card', card);
            c.rect('row', row);
            c.rect(
              'switch',
              find.byKey(const ValueKey('settings_app_touch_feedback_switch')),
            );
            c.rect(
              'icon',
              find.descendant(
                of: row,
                matching: find.byIcon(Icons.vibration_rounded),
              ),
            );
            c.rect(
              'title',
              find.descendant(
                of: row,
                matching: find.text('settings_app_touch_feedback'.tr),
              ),
            );
            c.rect(
              'description',
              find.descendant(
                of: row,
                matching: find.text('settings_app_touch_feedback_hint'.tr),
              ),
            );
            final glass = t.widget<GlassSurface>(card);
            c.geometry['glass_padding'] = glass.padding.toString();
            c.geometry['glass_radius'] = glass.borderRadius.toString();
            c.geometry['row_padding'] = t
                .widget<Padding>(row)
                .padding
                .toString();
            c.geometry['switch_enabled'] =
                t
                    .widget<Switch>(
                      find.byKey(
                        const ValueKey('settings_app_touch_feedback_switch'),
                      ),
                    )
                    .onChanged !=
                null;
            c.geometry['text_widgets'] = find
                .descendant(of: row, matching: find.byType(Text))
                .evaluate()
                .map((e) => (e.widget as Text).data)
                .toList();
            await c.still('touch_feedback');
            for (final (name, key) in [
              ('narration', 'settings_audio_narration'),
              ('notifications', 'settings_daily_reminder'),
            ]) {
              final label = find.text(key.tr).first;
              await t.scrollUntilVisible(label, 180, scrollable: mainScroll());
              final surface = find
                  .ancestor(of: label, matching: find.byType(GlassSurface))
                  .first;
              await Scrollable.ensureVisible(t.element(surface), alignment: .4);
              await t.pumpAndSettle();
              c.rect('${name}_card', surface);
              await c.still(name);
            }
            c.save();
            expect(t.takeException(), isNull);
          });
        }
      }
    }
  }
  // Supplementary true renders exercise every authored palette at 390dp.
  for (final palette in AppColorTheme.values.skip(1)) {
    for (final dark in [false, true]) {
      testWidgets('$phase palette ${palette.name} $dark compact Settings', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(
          t,
          boundary,
          const SettingsScreen(),
          dark: dark,
          height: 1800,
          palette: palette,
        );
        final c = Capture(
          t,
          boundary,
          'palette_${palette.name}_${dark ? 'dark' : 'light'}',
        );
        final row = find.byKey(
          const ValueKey('settings_app_touch_feedback_row'),
        );
        await t.scrollUntilVisible(row, 240, scrollable: mainScroll());
        await Scrollable.ensureVisible(t.element(row), alignment: .4);
        await t.pumpAndSettle();
        c.rect(
          'card',
          find.ancestor(of: row, matching: find.byType(GlassSurface)).first,
        );
        await c.still('touch_feedback');
        c.save();
        expect(t.takeException(), isNull);
      });
    }
  }
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$phase $mode Home navigation and Profile', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, HomeScreen(), dark: dark);
      final c = Capture(t, boundary, '${mode}_home');
      await c.still('rest');
      c.rect('navigation', find.byType(GlassNavCluster));
      Get.find<HomeController>().changeTab(2);
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('profile');
      c.save();
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode Search resting results', (t) async {
      final boundary = GlobalKey();
      // SearchTab is normally hosted by HomeScreen's Scaffold/Material.
      await mount(t, boundary, Scaffold(body: SearchTab()), dark: dark);
      final c = Capture(t, boundary, '${mode}_search');
      await c.still('rest');
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode About and FAQ rest', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, const AboutPage(), dark: dark);
      final c = Capture(t, boundary, '${mode}_about');
      await c.still('rest');
      final faq = find.byKey(const ValueKey('about_faq'));
      await t.scrollUntilVisible(
        faq,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(t.element(faq), alignment: .4);
      await t.pumpAndSettle();
      await c.still('help');
      await t.tap(faq);
      await t.pumpAndSettle();
      await c.still('faq_collapsed');
      final header = find.byKey(
        const ValueKey('about_faq_header_settings_faq_q1'),
      );
      await t.tap(header);
      await t.pumpAndSettle();
      await c.still('faq_expanded');
      expect(t.takeException(), isNull);
    });
  }
}

Finder mainScroll() => find
    .descendant(
      of: find.byKey(const ValueKey('settings_main_scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary,
  Widget home, {
  required bool dark,
  double width = 390,
  double height = 844,
  Locale locale = LanguageService.english,
  double scale = 1,
  AppColorTheme palette = AppColorTheme.signature,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
  if (home is HomeScreen) Get.put(home.controller);
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      platform: TargetPlatform.android,
      isWeb: false,
      driver: const NoopHapticDriver(),
    ),
  );
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  theme.setColorTheme(palette);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: home,
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  if (home is! SettingsScreen) await waitAssets(t);
}

class Capture {
  Capture(this.t, this.boundary, this.stem);
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  void rect(String name, Finder finder) {
    final r = t.getRect(finder);
    geometry[name] = [r.left, r.top, r.width, r.height];
  }

  Future<void> still(String name) async {
    await t.pump();
    await t.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$output/${stem}_$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  void save() => File(
    '$output/${stem}_geometry.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
}
