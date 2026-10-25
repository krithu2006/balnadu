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
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment(
  'FINAL_UI_H3_PHASE',
  defaultValue: 'after',
);
const reviewRoot = String.fromEnvironment(
  'FINAL_UI_H3_ROOT',
  defaultValue: '.codex-review/final_ui_h3',
);
const captureSet = String.fromEnvironment(
  'FINAL_UI_H3_SET',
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
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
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
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
          accessibleNavigation: reducedMotion,
        ),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: HomeScreen(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  await waitAssets(t);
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
