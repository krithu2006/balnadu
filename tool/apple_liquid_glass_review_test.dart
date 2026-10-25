// Opt-in evidence from the real production Home widgets and deterministic fonts.
// Before renders run in an isolated copy of the saved task-entry library.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment(
  'APPLE_GLASS_PHASE',
  defaultValue: 'after',
);
const reviewRoot = String.fromEnvironment(
  'APPLE_GLASS_ROOT',
  defaultValue: '.codex-review/apple_liquid_glass',
);
const captureSet = String.fromEnvironment(
  'APPLE_GLASS_SET',
  defaultValue: 'core',
);
const output = '$reviewRoot/screenshots/$phase';

Finder get trigger => find.byKey(const ValueKey('home_utility_menu_button'));
Finder get menu => find.byKey(const ValueKey('home_utility_menu'));
Finder get scroll => find.byKey(const ValueKey('home_scroll'));

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    if (captureSet == 'core' || captureSet == 'morph') {
      testWidgets('$phase $mode real bidirectional glass morph', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark);
        final c = Evidence(t, boundary, mode);
        c.measureResting();
        await c.still('home_top');
        await t.tap(trigger);
        await t.pump();
        final route =
            ModalRoute.of(menu.evaluate().first)!
                as HomeUtilityMenuRoute<dynamic>;
        await c.sequence('opening', route);
        await t.pumpAndSettle();
        c.geometry['menu'] = c.bounds(menu);
        await c.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pump();
        await c.sequence('closing', route);
        await t.pumpAndSettle();
        await c.still('home_restored');
        expect(menu, findsNothing);
        c.save();
        expect(t.takeException(), isNull);
      });
    }
    if (captureSet == 'core' || captureSet == 'header') {
      testWidgets('$phase $mode same-offset production Home scroll', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark);
        final c = Evidence(t, boundary, '${mode}_scroll');
        await c.scrollStates(includeMenu: true);
        c.save();
        expect(t.takeException(), isNull);
      });
    }
  }
  settingsEvidence();
  if (captureSet == 'matrix') {
    for (final palette in AppColorTheme.values) {
      for (final dark in [false, true]) {
        testWidgets(
          '$phase matrix ${palette.name} ${dark ? 'dark' : 'light'}',
          (t) async {
            final boundary = GlobalKey();
            await mount(t, boundary, dark: dark, palette: palette);
            final c = Evidence(
              t,
              boundary,
              'matrix_${palette.name}_${dark ? 'dark' : 'light'}',
            );
            await c.scrollStates(compact: true);
            c.save();
            expect(t.takeException(), isNull);
          },
        );
      }
    }
    for (final fixture
        in <
              String,
              ({
                double width,
                double height,
                double textScale,
                Locale locale,
                bool reduced,
              })
            >{
              'compact_hi_large': (
                width: 320,
                height: 640,
                textScale: 1.4,
                locale: LanguageService.hindi,
                reduced: false,
              ),
              'compact_kn_large': (
                width: 360,
                height: 720,
                textScale: 1.4,
                locale: LanguageService.kannada,
                reduced: false,
              ),
              'tablet_en': (
                width: 800,
                height: 1000,
                textScale: 1,
                locale: LanguageService.english,
                reduced: false,
              ),
              'desktop_kn': (
                width: 1440,
                height: 900,
                textScale: 1.2,
                locale: LanguageService.kannada,
                reduced: false,
              ),
              'reduced_en': (
                width: 390,
                height: 844,
                textScale: 1,
                locale: LanguageService.english,
                reduced: true,
              ),
            }
            .entries) {
      for (final dark in [false, true]) {
        testWidgets('$phase matrix ${fixture.key} ${dark ? 'dark' : 'light'}', (
          t,
        ) async {
          final boundary = GlobalKey();
          final f = fixture.value;
          await mount(
            t,
            boundary,
            dark: dark,
            width: f.width,
            height: f.height,
            textScale: f.textScale,
            locale: f.locale,
            reducedMotion: f.reduced,
          );
          final c = Evidence(
            t,
            boundary,
            'matrix_${fixture.key}_${dark ? 'dark' : 'light'}',
          );
          await c.scrollStates(compact: true, includeMenu: true);
          c.save();
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary, {
  required bool dark,
  double width = 390,
  double height = 844,
  double textScale = 1,
  Locale locale = LanguageService.english,
  AppColorTheme palette = AppColorTheme.signature,
  bool reducedMotion = false,
  bool settings = false,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  theme.setColorTheme(palette);
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      platform: TargetPlatform.android,
      isWeb: false,
      driver: const NoopHapticDriver(),
    ),
  );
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
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
          accessibleNavigation: reducedMotion,
        ),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: settings ? const SettingsScreen() : HomeScreen(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  if (!settings) await waitAssets(t);
}

class Evidence {
  Evidence(this.t, this.boundary, this.stem);
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object?>{};
  final trace = <Map<String, Object?>>[];
  final scrollTrace = <Map<String, Object?>>[];
  List<double> bounds(Finder finder) {
    final box = t.renderObject<RenderBox>(finder);
    final p = box.localToGlobal(Offset.zero);
    return [p.dx, p.dy, box.size.width, box.size.height];
  }

  void measureResting() {
    geometry['trigger'] = bounds(trigger);
    geometry['header'] = bounds(
      find.byKey(const ValueKey('home_brand_header')),
    );
    geometry['logo'] = bounds(find.byType(BalnaduWordmark));
    final nav = find.byType(GlassNavCluster);
    geometry['navigation'] = bounds(
      nav.evaluate().isNotEmpty ? nav : find.byType(NavigationRail),
    );
    geometry['viewport'] = [
      t.view.physicalSize.width,
      t.view.physicalSize.height,
    ];
  }

  Future<void> still(String name) async {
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

  Future<void> sequence(
    String direction,
    HomeUtilityMenuRoute<dynamic> route,
  ) async {
    final opening = direction == 'opening';
    final simulation = SpringSimulation(
      opening
          ? HomeUtilityMenuRoute.openingSpring
          : HomeUtilityMenuRoute.closingSpring,
      opening ? 0 : 1,
      opening ? 1 : 0,
      0,
    );
    final stamps = <int, double?>{
      for (var us = 0; us <= 640000; us += 16000) us: null,
    };
    for (final target in [.25, .5, .75]) {
      var lo = 0.0, hi = .64;
      for (var i = 0; i < 60; i++) {
        final mid = (lo + hi) / 2;
        if (opening ? simulation.x(mid) < target : simulation.x(mid) > target) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      stamps[((lo + hi) * 500000).round()] = target;
    }
    var last = 0;
    for (final elapsed in stamps.keys.toList()..sort()) {
      if (elapsed > last) await t.pump(Duration(microseconds: elapsed - last));
      last = elapsed;
      final name = '${direction}_${elapsed.toString().padLeft(6, '0')}us';
      await still(name);
      final surface = find.byKey(const ValueKey('home_menu_morph_surface'));
      final present = surface.evaluate().isNotEmpty;
      final glass = present ? t.widget<GlassSurface>(menu) : null;
      final progress = present ? route.progress.value : (opening ? 1.0 : 0.0);
      final target = stamps[elapsed];
      if (target != null) expect(progress, closeTo(target, .0001));
      trace.add({
        'direction': direction,
        'elapsed_us': elapsed,
        'elapsed_ms': elapsed / 1000,
        'requested_exact_progress': target,
        'raw_morph_progress': progress,
        'png': '${stem}_$name.png',
        'surface_present': present,
        'surface_bounds': present ? bounds(surface) : null,
        'actual_glass_surface_bounds': present ? bounds(menu) : null,
        'corner_radius': glass?.borderRadius.topLeft.x,
        'blur_sigma': glass?.blurSigma,
        'fill_argb': glass?.fill?.toARGB32(),
        'fill_alpha': glass?.fill?.a,
        'content_opacity': present ? route.contentOpacity : 0,
        'trigger_bounds': bounds(trigger),
        'original_trigger_opacity': t
            .widget<Opacity>(
              find.byKey(const ValueKey('home_menu_trigger_visibility')),
            )
            .opacity,
      });
    }
  }

  Future<void> scrollStates({
    bool compact = false,
    bool includeMenu = false,
  }) async {
    measureResting();
    final state = t.state<ScrollableState>(
      find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
    );
    final positions = compact
        ? <String, double>{'top': 0, 'under_logo': 500, 'return_top': 0}
        : <String, double>{
            'top': 0,
            'slight': 16,
            'under_logo': 500,
            'deep': 600,
            'return_top': 0,
          };
    for (final entry in positions.entries) {
      final offset = entry.value.clamp(0.0, state.position.maxScrollExtent);
      state.position.jumpTo(offset);
      await t.pump();
      await t.pumpAndSettle();
      await still(entry.key);
      scrollTrace.add({
        'state': entry.key,
        'requested_offset': entry.value,
        'actual_offset': state.position.pixels,
        'max_scroll_extent': state.position.maxScrollExtent,
        'logo': bounds(find.byType(BalnaduWordmark)),
        'header': bounds(find.byKey(const ValueKey('home_brand_header'))),
        'trigger': bounds(trigger),
        'header_scrim_opacity': _headerOpacity(),
        'png': '${stem}_${entry.key}.png',
      });
    }
    if (includeMenu) {
      state.position.jumpTo(180.0.clamp(0.0, state.position.maxScrollExtent));
      await t.pumpAndSettle();
      final before = bounds(trigger);
      await t.tap(trigger);
      await t.pumpAndSettle();
      final route =
          ModalRoute.of(menu.evaluate().first)!
              as HomeUtilityMenuRoute<dynamic>;
      expect([
        route.triggerRect.left,
        route.triggerRect.top,
        route.triggerRect.width,
        route.triggerRect.height,
      ], before);
      await still('scrolled_menu');
      geometry['scrolled_menu'] = bounds(menu);
      geometry['scrolled_menu_trigger'] = before;
      await t.tap(find.byKey(const ValueKey('home_menu_close')));
      await t.pumpAndSettle();
      expect(menu, findsNothing);
      expect(bounds(trigger), before);
    }
  }

  double? _headerOpacity() {
    final material = find.byKey(
      const ValueKey('home_header_scroll_under_paint'),
    );
    if (material.evaluate().isEmpty) return null;
    final dynamic painter = t.widget<CustomPaint>(material).painter;
    return (painter.readOpacity() as num).toDouble();
  }

  void save() {
    final directory = Directory(output)..createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    File(
      '${directory.path}/${stem}_geometry.json',
    ).writeAsStringSync(encoder.convert(geometry));
    if (trace.isNotEmpty) {
      File(
        '${directory.path}/${stem}_trace.json',
      ).writeAsStringSync(encoder.convert(trace));
    }
    if (scrollTrace.isNotEmpty) {
      File(
        '${directory.path}/${stem}_scroll_trace.json',
      ).writeAsStringSync(encoder.convert(scrollTrace));
    }
  }
}

void settingsEvidence() {
  if (captureSet == 'core' || captureSet == 'settings') {
    for (final dark in [false, true]) {
      testWidgets(
        '$phase ${dark ? 'dark' : 'light'} actual Settings controls',
        (t) async {
          final boundary = GlobalKey();
          await mount(t, boundary, dark: dark, settings: true, height: 1000);
          final c = SettingsEvidence(
            t,
            boundary,
            'settings_${dark ? 'dark' : 'light'}',
          );
          await c.showOption('settings_appearance', 0);
          await c.still('appearance_initial');
          if (dark) {
            await c.segmentSequence(
              'appearance_dark_system',
              'settings_appearance',
              2,
            );
            await c.segmentSequence(
              'appearance_system_light',
              'settings_appearance',
              0,
            );
            await c.segmentSequence(
              'appearance_light_dark',
              'settings_appearance',
              1,
            );
            await c.segmentSequence(
              'appearance_rapid_reversal',
              'settings_appearance',
              0,
              reverse: 1,
            );
          } else {
            await c.segmentSequence(
              'appearance_light_dark',
              'settings_appearance',
              1,
            );
            await c.segmentSequence(
              'appearance_dark_system',
              'settings_appearance',
              2,
            );
            await c.segmentSequence(
              'appearance_system_light',
              'settings_appearance',
              0,
            );
            await c.segmentSequence(
              'appearance_rapid_reversal',
              'settings_appearance',
              1,
              reverse: 0,
            );
          }
          await c.segmentSequence('text_size', 'settings_text_size', 2);
          await c.segmentSequence('line_spacing', 'settings_line_spacing', 2);
          final theme = find.byKey(const ValueKey('settings_color_theme'));
          await c.show(theme);
          await t.tap(theme);
          await t.pumpAndSettle();
          await c.still('theme_picker_light');
          await c.pickerSequence();
          await t.tap(find.byKey(const ValueKey('theme_picker_done')));
          await t.pumpAndSettle();
          await c.switchSequence();
          await c.switchExtras();
          c.save();
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  if (captureSet == 'settings_matrix') {
    for (final palette in AppColorTheme.values) {
      for (final dark in [false, true]) {
        for (final locale in [
          LanguageService.english,
          LanguageService.hindi,
          LanguageService.kannada,
        ]) {
          testWidgets(
            '$phase Settings matrix ${palette.name} $dark ${locale.languageCode}',
            (t) async {
              final boundary = GlobalKey();
              await mount(
                t,
                boundary,
                dark: dark,
                settings: true,
                width: 320,
                height: 1000,
                textScale: 1.4,
                locale: locale,
                palette: palette,
              );
              final c = SettingsEvidence(
                t,
                boundary,
                'settings_matrix_${palette.name}_${dark ? 'dark' : 'light'}_${locale.languageCode}',
              );
              await c.showOption('settings_appearance', 0);
              await c.still('reading');
              await c.show(
                find.byKey(const ValueKey('settings_app_touch_feedback_row')),
              );
              await c.still('feedback_off');
              await t.tap(
                find.byKey(
                  const ValueKey('settings_app_touch_feedback_switch'),
                ),
              );
              await t.pumpAndSettle();
              await c.still('feedback_on');
              await c.show(find.text('settings_daily_reminder'.tr).first);
              await c.still('notifications');
              c.save();
              expect(t.takeException(), isNull);
            },
          );
        }
      }
    }
    for (final f in [
      (1440.0, 900.0, 1.2, false),
      (320.0, 900.0, 2.0, false),
      (390.0, 1000.0, 1.0, true),
    ]) {
      for (final dark in [false, true]) {
        testWidgets('$phase settings accessibility $f $dark', (t) async {
          final boundary = GlobalKey();
          await mount(
            t,
            boundary,
            dark: dark,
            settings: true,
            width: f.$1,
            height: f.$2,
            textScale: f.$3,
            reducedMotion: f.$4,
            locale: LanguageService.kannada,
          );
          final c = SettingsEvidence(
            t,
            boundary,
            'settings_access_${f.$1.toInt()}_${f.$3}_${f.$4}_${dark ? 'dark' : 'light'}',
          );
          await c.showOption('settings_appearance', 0);
          await c.still('reading');
          await c.show(
            find.byKey(const ValueKey('settings_app_touch_feedback_row')),
          );
          await c.still('feedback');
          c.save();
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}

class SettingsEvidence extends Evidence {
  SettingsEvidence(super.t, super.boundary, super.stem) {
    geometry.addAll({
      'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
      'locale': Get.locale.toString(),
      'text_scale': MediaQuery.textScalerOf(boundary.currentContext!).scale(1),
      'reduced_motion': MediaQuery.disableAnimationsOf(
        boundary.currentContext!,
      ),
      'palette': Get.find<AppThemeService>().colorTheme.value.name,
      'initial_appearance_mode': Get.find<AppThemeService>().mode.value.name,
    });
  }
  final movements = <Map<String, Object?>>[];
  Finder get mainScroll => find
      .descendant(
        of: find.byKey(const ValueKey('settings_main_scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> show(Finder finder) async {
    await t.scrollUntilVisible(finder, 140, scrollable: mainScroll);
    await Scrollable.ensureVisible(t.element(finder), alignment: .35);
    await t.pumpAndSettle();
  }

  Future<void> showOption(String prefix, int index) async =>
      show(find.byKey(ValueKey('${prefix}_$index')));
  Finder capsule(String prefix) => find.byKey(ValueKey('${prefix}_capsule'));
  Finder track(String prefix) => find.byKey(ValueKey('${prefix}_track'));
  Future<void> recordMovement(
    String action,
    int us,
    String prefix, {
    int? target,
  }) async {
    final name = '${action}_${us.toString().padLeft(6, '0')}us';
    await still(name);
    final cap = capsule(prefix), trk = track(prefix);
    final row = <String, Object?>{
      'action': action,
      'elapsed_us': us,
      'target_index': target,
      'png': '${stem}_$name.png',
      'capsule_count': cap.evaluate().length,
    };
    if (cap.evaluate().isNotEmpty) row['capsule_bounds'] = bounds(cap);
    if (trk.evaluate().isNotEmpty) row['track_bounds'] = bounds(trk);
    row['segments'] = [
      for (var i = 0; i < (prefix.contains('theme_preview') ? 2 : 3); i++)
        if (find.byKey(ValueKey('${prefix}_$i')).evaluate().isNotEmpty)
          bounds(find.byKey(ValueKey('${prefix}_$i'))),
    ];
    movements.add(row);
  }

  List<int> movementStamps() {
    final stamps = <int>{for (var us = 0; us <= 480000; us += 16000) us};
    final spring = SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 438.6490844928604,
        ratio: 1,
      ),
      0,
      1,
      0,
    );
    for (final p in [.25, .5, .75]) {
      var lo = 0.0, hi = .48;
      for (var n = 0; n < 60; n++) {
        final m = (lo + hi) / 2;
        if (spring.x(m) < p) {
          lo = m;
        } else {
          hi = m;
        }
      }
      stamps.add(((lo + hi) * 500000).round());
    }
    return stamps.toList()..sort();
  }

  Future<void> segmentSequence(
    String name,
    String prefix,
    int target, {
    int? reverse,
  }) async {
    await showOption(prefix, target);
    await still('${name}_before');
    await t.tap(find.byKey(ValueKey('${prefix}_$target')));
    await t.pump();
    var lastUs = 0;
    for (final us in movementStamps()) {
      if (us > lastUs) await t.pump(Duration(microseconds: us - lastUs));
      lastUs = us;
      if (reverse != null && us == 80000) {
        await recordMovement(
          '${name}_before_retarget',
          us,
          prefix,
          target: target,
        );
        await t.tap(find.byKey(ValueKey('${prefix}_$reverse')));
        await t.pump();
        await recordMovement(
          '${name}_after_retarget',
          us,
          prefix,
          target: reverse,
        );
      }
      await recordMovement(
        name,
        us,
        prefix,
        target: reverse != null && us >= 80000 ? reverse : target,
      );
    }
    await t.pumpAndSettle();
    await still('${name}_settled');
  }

  Future<void> pickerSequence() async {
    final lightKey = find.byKey(const ValueKey('settings_theme_preview_0'));
    await t.tap(
      lightKey.evaluate().isNotEmpty
          ? lightKey
          : find
                .descendant(
                  of: find.byType(ThemePicker),
                  matching: find.text('theme_light'.tr),
                )
                .first,
    );
    await t.pumpAndSettle();
    await still('theme_picker_light');
    final keyed = find.byKey(const ValueKey('settings_theme_preview_1'));
    final target = keyed.evaluate().isNotEmpty
        ? keyed
        : find
              .descendant(
                of: find.byType(ThemePicker),
                matching: find.text('theme_dark'.tr),
              )
              .first;
    await t.tap(target);
    await t.pump();
    var lastUs = 0;
    for (final us in movementStamps()) {
      if (us > lastUs) await t.pump(Duration(microseconds: us - lastUs));
      lastUs = us;
      await recordMovement(
        'theme_picker_light_dark',
        us,
        'settings_theme_preview',
        target: 1,
      );
    }
    await t.pumpAndSettle();
    await still('theme_picker_dark');
  }

  Finder get touchSwitch =>
      find.byKey(const ValueKey('settings_app_touch_feedback_switch'));
  List<double> thumbBounds(Finder f) {
    final box = t.renderObject<RenderBox>(f);
    final r = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    return [r.left, r.top, r.width, r.height];
  }

  Future<void> switchFrame(String action, int us) async {
    final name = '${action}_${us.toString().padLeft(6, '0')}us';
    await still(name);
    final thumb = find.byKey(
      const ValueKey('settings_app_touch_feedback_switch_thumb'),
    );
    final trk = find.byKey(
      const ValueKey('settings_app_touch_feedback_switch_track'),
    );
    movements.add({
      'action': action,
      'elapsed_us': us,
      'png': '${stem}_$name.png',
      'control_bounds': bounds(touchSwitch),
      'thumb_count': thumb.evaluate().length,
      'thumb_bounds': thumb.evaluate().isEmpty ? null : thumbBounds(thumb),
      'track_bounds': trk.evaluate().isEmpty ? null : bounds(trk),
      'service_value':
          Get.find<SettingsService>().appTouchFeedbackEnabled.value,
    });
  }

  Future<void> switchSequence() async {
    await show(find.byKey(const ValueKey('settings_app_touch_feedback_row')));
    geometry['touch_switch_off'] = bounds(touchSwitch);
    await still('switch_off');
    final gesture = await t.startGesture(t.getCenter(touchSwitch));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await still('switch_pressed');
    await gesture.up();
    await t.pump();
    var lastUs = 0;
    for (final us in movementStamps()) {
      if (us > lastUs) await t.pump(Duration(microseconds: us - lastUs));
      lastUs = us;
      await switchFrame('switch_off_on', us);
    }
    await t.pumpAndSettle();
    await still('switch_on');
    await t.tap(touchSwitch);
    await t.pump();
    lastUs = 0;
    for (final us in movementStamps()) {
      if (us > lastUs) await t.pump(Duration(microseconds: us - lastUs));
      lastUs = us;
      await switchFrame('switch_on_off', us);
    }
    await t.pumpAndSettle();
    await still('switch_off_restored');
    await t.tap(touchSwitch);
    await t.pump();
    lastUs = 0;
    for (final us in movementStamps()) {
      if (us > lastUs) await t.pump(Duration(microseconds: us - lastUs));
      lastUs = us;
      if (us == 80000) {
        await switchFrame('switch_before_retarget', us);
        await t.tap(touchSwitch);
        await t.pump();
        await switchFrame('switch_after_retarget', us);
      }
      await switchFrame('switch_rapid_reversal', us);
    }
    await t.pumpAndSettle();
  }

  Future<void> switchExtras() async {
    await show(find.text('settings_autoplay'.tr).first);
    await still('autoplay_disabled');
    await show(find.text('settings_daily_reminder'.tr).first);
    await still('notifications');
  }

  @override
  void save() {
    super.save();
    File('$output/${stem}_movements.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'phase': phase,
        'stem': stem,
        'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
        'movements': movements,
      }),
    );
  }
}
