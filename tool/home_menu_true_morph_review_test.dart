// Actual production Flutter raster evidence for the Home menu's shared morph.
// The existing capture mount is reused verbatim so approved resting screenshots
// can be compared against the verified previous production capture provenance.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';

import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'home_menu_spring_review_test.dart' show mount;

const reviewRoot = String.fromEnvironment(
  'HOME_MENU_TRUE_MORPH_REVIEW_ROOT',
  defaultValue: '.codex-review/home_menu_true_morph',
);
const output = '$reviewRoot/screenshots/after';
const captureSet = String.fromEnvironment(
  'HOME_MENU_TRUE_MORPH_CAPTURE_SET',
  defaultValue: 'all',
);

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    if (captureSet == 'all' || captureSet == 'motion') {
      testWidgets('$mode actual production opening and reverse closing', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark);
        final capture = MorphCapture(t, boundary, mode);
        capture.rect('navigation', find.byType(GlassNavCluster));
        capture.rect('trigger', trigger);
        capture.rect('trigger_glass', triggerGlass);
        capture.rect('trigger_icon', triggerIcon);
        await capture.still('home_closed');
        await t.tap(trigger);
        await t.pump();
        final route =
            ModalRoute.of(
                  find
                      .byKey(const ValueKey('home_utility_menu'))
                      .evaluate()
                      .first,
                )!
                as HomeUtilityMenuRoute<dynamic>;
        await capture.sequence('opening', route);
        await t.pumpAndSettle();
        capture.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await capture.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pump();
        await capture.sequence('closing', route);
        await t.pumpAndSettle();
        await capture.still('home_dismissed');
        expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
        Get.find<HomeController>().changeTab(2);
        await t.pumpAndSettle();
        await waitAssets(t);
        await capture.still('profile');
        capture.save();
        expect(t.takeException(), isNull);
      });
    }

    if (captureSet == 'all' || captureSet == 'resting') {
      testWidgets('$mode reduced motion actual production resting capture', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, reducedMotion: true);
        final capture = MorphCapture(t, boundary, '${mode}_reduced');
        capture.rect('trigger', trigger);
        capture.rect('trigger_glass', triggerGlass);
        capture.rect('trigger_icon', triggerIcon);
        capture.rect('navigation', find.byType(GlassNavCluster));
        await capture.still('home_closed');
        await t.tap(trigger);
        await t.pumpAndSettle();
        capture.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await capture.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pumpAndSettle();
        await capture.still('home_dismissed');
        capture.save();
        expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
        expect(t.takeException(), isNull);
      });

      testWidgets('$mode desktop rail and menu actual production capture', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, width: 1440, height: 900);
        final capture = MorphCapture(t, boundary, '${mode}_desktop');
        capture.rect('navigation', find.byType(NavigationRail));
        capture.rect('trigger', trigger);
        capture.rect('trigger_glass', triggerGlass);
        capture.rect('trigger_icon', triggerIcon);
        await capture.still('home_closed');
        await t.tap(trigger);
        await t.pumpAndSettle();
        capture.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await capture.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pumpAndSettle();
        await capture.still('home_dismissed');
        capture.save();
        expect(t.takeException(), isNull);
      });
    }
  }
}

Finder get trigger => find.byKey(const ValueKey('home_utility_menu_button'));
Finder get triggerGlass =>
    find.ancestor(of: trigger, matching: find.byType(GlassSurface)).first;
Finder get triggerIcon =>
    find.descendant(of: trigger, matching: find.byIcon(Icons.menu_rounded));

class MorphCapture {
  MorphCapture(this.t, this.boundary, this.stem);
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  final trace = <Map<String, Object?>>[];

  List<double> bounds(Finder finder) {
    final render = t.renderObject<RenderBox>(finder);
    final a = render.localToGlobal(Offset.zero);
    final b = render.localToGlobal(render.size.bottomRight(Offset.zero));
    return [a.dx, a.dy, b.dx - a.dx, b.dy - a.dy];
  }

  void rect(String name, Finder finder) => geometry[name] = bounds(finder);

  Future<void> sequence(
    String direction,
    HomeUtilityMenuRoute<dynamic> route,
  ) async {
    // 16 ms clock sampling preserves real spring timing. No image tweening,
    // synthetic panel or slow-motion time dilation is involved.
    for (var elapsed = 0; elapsed <= 640; elapsed += 16) {
      if (elapsed > 0) await t.pump(const Duration(milliseconds: 16));
      final name = '${direction}_${elapsed.toString().padLeft(3, '0')}ms';
      await still(name, flush: false);
      final surface = find.byKey(const ValueKey('home_menu_morph_surface'));
      final present = surface.evaluate().isNotEmpty;
      final dynamic liveRoute = route;
      final triggerVisibility = find.byKey(
        const ValueKey('home_menu_trigger_visibility'),
      );
      double? radius;
      double? glassRadius;
      double? glassBlur;
      double? glassFillAlpha;
      if (present) {
        radius = (liveRoute.currentRadius as num).toDouble();
        final glass = t.widget<GlassSurface>(
          find.byKey(const ValueKey('home_utility_menu')),
        );
        glassRadius = glass.borderRadius.topLeft.x;
        glassBlur = glass.blurSigma;
        glassFillAlpha = glass.fill?.a;
        expect(glassRadius, closeTo(radius, .000001));
      }
      trace.add({
        'direction': direction,
        'elapsed_ms': elapsed,
        'png': '${stem}_$name.png',
        'surface_present': present,
        'surface_bounds': present ? bounds(surface) : null,
        'actual_glass_surface_bounds': present
            ? bounds(find.byKey(const ValueKey('home_utility_menu')))
            : null,
        'corner_radius': radius,
        'corner_radius_from_actual_glass_widget': glassRadius,
        'blur_sigma_from_actual_glass_widget': glassBlur,
        'authored_fill_alpha_from_actual_glass_widget': glassFillAlpha,
        'content_opacity': present
            ? (liveRoute.contentOpacity as num).toDouble()
            : 0.0,
        'original_trigger_opacity': triggerVisibility.evaluate().isEmpty
            ? null
            : t.widget<Opacity>(triggerVisibility).opacity,
        'raw_morph_progress': present
            ? (liveRoute.progress.value as num).toDouble()
            : (direction == 'closing' ? 0.0 : 1.0),
        'original_trigger_bounds': geometry['trigger'],
        'original_trigger_glass_bounds': bounds(triggerGlass),
        'original_trigger_icon_bounds': bounds(triggerIcon),
        'trigger_bounds_when_overlay_absent': !present ? bounds(trigger) : null,
      });
    }
  }

  Future<void> still(String name, {bool flush = true}) async {
    // Sequence callers have just painted their explicit Flutter timestamp.
    // Avoid an additional zero-time frame consuming a compact-endpoint handoff.
    if (flush) await t.pump();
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

  void save() {
    final folder = Directory(output)..createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    File(
      '${folder.path}/${stem}_geometry.json',
    ).writeAsStringSync(encoder.convert(geometry));
    if (trace.isNotEmpty) {
      File(
        '${folder.path}/${stem}_trace.json',
      ).writeAsStringSync(encoder.convert(trace));
    }
  }
}
