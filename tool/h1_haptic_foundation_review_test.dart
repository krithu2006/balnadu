// Opt-in screenshot evidence. Images render the actual production widgets.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment('H1_REVIEW_PHASE', defaultValue: 'after');
const output = '.codex-review/h1_haptic_foundation/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$phase $mode Settings stable regions', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, dark: dark, settings: true);
      final c = Capture(t, boundary, '${mode}_settings');
      await c.still('top');
      await revealSection(t, 'settings_narration_section');
      await c.still('narration');
      c.rect('narration_section', section('settings_narration_section'));
      await revealSection(t, 'settings_notifications');
      await c.still('notifications');
      c.rect('notifications_section', section('settings_notifications'));
      c.save();
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode protected Home and Profile', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, dark: dark, settings: false);
      final c = Capture(t, boundary, '${mode}_protected');
      await c.still('home');
      c.rect('home_navigation', find.byType(GlassNavCluster));
      Get.find<HomeController>().changeTab(2);
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('profile');
      c.rect('profile_navigation', find.byType(GlassNavCluster));
      c.save();
      expect(t.takeException(), isNull);
    });
  }
  if (phase == 'after') {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      testWidgets('after $mode Android-eligible native switch Off and On', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, settings: true);
        final c = Capture(t, boundary, '${mode}_android_eligible');
        await revealRow(t);
        final control = find.byKey(
          const ValueKey('settings_app_touch_feedback_switch'),
        );
        expect(t.widget<Switch>(control).value, isFalse);
        expect(t.widget<Switch>(control).onChanged, isNotNull);
        await c.still('off');
        await t.tap(control);
        await t.pumpAndSettle();
        expect(t.widget<Switch>(control).value, isTrue);
        await c.still('on');
        expect(t.takeException(), isNull);
      });
      for (final savedOn in [false, true]) {
        testWidgets('after $mode Web unavailable saved $savedOn', (t) async {
          final boundary = GlobalKey();
          await mount(
            t,
            boundary,
            dark: dark,
            settings: true,
            isWeb: true,
            stored: {SettingsService.appTouchFeedbackPreferenceKey: savedOn},
          );
          final c = Capture(t, boundary, '${mode}_web_unavailable');
          await revealRow(t);
          final control = find.byKey(
            const ValueKey('settings_app_touch_feedback_switch'),
          );
          expect(t.widget<Switch>(control).value, savedOn);
          expect(t.widget<Switch>(control).onChanged, isNull);
          await c.still(savedOn ? 'saved_on' : 'saved_off');
          expect(t.takeException(), isNull);
        });
      }
    }
    for (final locale in [
      LanguageService.english,
      LanguageService.hindi,
      LanguageService.kannada,
    ]) {
      for (final dark in [false, true]) {
        testWidgets(
          'after ${locale.languageCode} ${dark ? 'dark' : 'light'} narrow large text',
          (t) async {
            final boundary = GlobalKey();
            await mount(
              t,
              boundary,
              dark: dark,
              settings: true,
              locale: locale,
              size: const Size(320, 844),
              textScale: 1.6,
            );
            final c = Capture(
              t,
              boundary,
              '${locale.languageCode}_${dark ? 'dark' : 'light'}_320_text160',
            );
            await revealRow(t);
            await c.still('app_touch_feedback');
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }
}

Finder section(String key) => find
    .ancestor(
      of: find.text(key.tr.toUpperCase()),
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_Section',
      ),
    )
    .first;

Future<void> revealSection(WidgetTester t, String key) async {
  await t.scrollUntilVisible(
    find.text(key.tr.toUpperCase()),
    250,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('settings_main_scroll')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await Scrollable.ensureVisible(t.element(section(key)), alignment: .18);
  await t.pumpAndSettle();
  if (phase == 'after') {
    // Align unchanged content at the exact baseline viewport coordinate. The
    // Narration card grows, so proportional alignment would move its old rows.
    final targetTop = key == 'settings_narration_section' ? 116.1 : 103.86;
    final scrollable = find
        .descendant(
          of: find.byKey(const ValueKey('settings_main_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final position = t.state<ScrollableState>(scrollable).position;
    final delta = t.getRect(section(key)).top - targetTop;
    position.jumpTo(
      (position.pixels + delta).clamp(0.0, position.maxScrollExtent),
    );
    await t.pumpAndSettle();
  }
}

Future<void> revealRow(WidgetTester t) async {
  final row = find.byKey(const ValueKey('settings_app_touch_feedback_row'));
  await t.scrollUntilVisible(
    row,
    240,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('settings_main_scroll')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await Scrollable.ensureVisible(t.element(row), alignment: .4);
  await t.pumpAndSettle();
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary, {
  required bool dark,
  required bool settings,
  Locale locale = LanguageService.english,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool isWeb = false,
  Map<String, Object> stored = const {},
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize(stored);
  if (phase == 'after') {
    Get.put(
      BalnaduHapticService(
        enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
        platform: TargetPlatform.android,
        isWeb: isWeb,
        driver: const NoopHapticDriver(),
      ),
    );
  }
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) => RepaintBoundary(
        key: boundary,
        child: MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
      home: settings ? const SettingsScreen() : HomeScreen(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  if (!settings) await waitAssets(t);
}

class Capture {
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  Capture(this.t, this.boundary, this.stem);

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
