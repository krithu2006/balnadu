// Opt-in evidence: real production Flutter widgets, artwork, and bundled fonts.
// The isolated before project contains the task-entry library snapshot; it never
// swaps or reverts the working library. Screenshot timing uses Flutter's clock.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment(
  'HOME_MENU_REVIEW_PHASE',
  defaultValue: 'after',
);
const reviewRoot = String.fromEnvironment(
  'HOME_MENU_REVIEW_ROOT',
  defaultValue: '.codex-review/home_menu_spring',
);
const captureSet = String.fromEnvironment(
  'HOME_MENU_CAPTURE_SET',
  defaultValue: 'all',
);
const output = '$reviewRoot/screenshots/$phase';
const openingTimes = <int>[
  0,
  16,
  32,
  48,
  64,
  80,
  96,
  112,
  128,
  160,
  192,
  224,
  256,
  300,
  400,
  600,
  700,
  1000,
];
const closingTimes = <int>[
  0,
  16,
  32,
  48,
  64,
  80,
  96,
  112,
  128,
  144,
  160,
  192,
  224,
  300,
];

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  if (captureSet == 'all' || captureSet == 'motion') {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      testWidgets('$phase $mode production Home menu motion capture', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark);
        final c = Capture(t, boundary, mode);
        c.rect('navigation', find.byType(GlassNavCluster));
        c.rect(
          'trigger',
          find.byKey(const ValueKey('home_utility_menu_button')),
        );
        await c.still('home_closed');
        await t.tap(find.byKey(const ValueKey('home_utility_menu_button')));
        await t.pump();
        await c.sequence('opening', openingTimes);
        await t.pumpAndSettle();
        c.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await c.still('menu_settled');
        expect(find.byKey(const ValueKey('home_utility_menu')), findsOneWidget);

        // Use the original Close control; release has no added test-only delay.
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pump();
        await c.sequence('closing', closingTimes);
        await t.pumpAndSettle();
        await c.still('home_dismissed');
        expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);

        Get.find<HomeController>().changeTab(2);
        await t.pumpAndSettle();
        await waitAssets(t);
        await c.still('profile');
        c.save();
        expect(t.takeException(), isNull);
      });

      testWidgets('$phase $mode reduced motion production capture', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, reducedMotion: true);
        final c = Capture(t, boundary, '${mode}_reduced');
        await c.still('home_closed');
        await t.tap(find.byKey(const ValueKey('home_utility_menu_button')));
        await t.pump();
        await c.sequence('opening', const [0, 16, 48, 80]);
        await t.pumpAndSettle();
        c.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await c.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pump();
        await c.sequence('closing', const [0, 16, 48, 80]);
        await t.pumpAndSettle();
        await c.still('home_dismissed');
        c.save();
        expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
        expect(t.takeException(), isNull);
      });

      testWidgets('$phase $mode desktop rail and menu production capture', (
        t,
      ) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, width: 1440, height: 900);
        final c = Capture(t, boundary, '${mode}_desktop');
        c.rect('navigation', find.byType(NavigationRail));
        c.rect(
          'trigger',
          find.byKey(const ValueKey('home_utility_menu_button')),
        );
        await c.still('home_closed');
        await t.tap(find.byKey(const ValueKey('home_utility_menu_button')));
        await t.pumpAndSettle();
        c.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
        await c.still('menu_settled');
        await t.tap(find.byKey(const ValueKey('home_menu_close')));
        await t.pumpAndSettle();
        await c.still('home_dismissed');
        c.save();
        expect(t.takeException(), isNull);
      });
    }
  }

  if (captureSet == 'all' || captureSet == 'matrix') {
    for (final palette in AppColorTheme.values) {
      for (final dark in [false, true]) {
        for (final locale in [
          LanguageService.english,
          LanguageService.hindi,
          LanguageService.kannada,
        ]) {
          final stem =
              '${palette.name}_${dark ? 'dark' : 'light'}_'
              '${locale.languageCode}';
          testWidgets('$phase $stem settled production menu capture', (
            t,
          ) async {
            final boundary = GlobalKey();
            await mount(
              t,
              boundary,
              dark: dark,
              palette: palette,
              locale: locale,
            );
            final c = Capture(t, boundary, stem);
            c.rect('navigation', find.byType(GlassNavCluster));
            await t.tap(find.byKey(const ValueKey('home_utility_menu_button')));
            await t.pumpAndSettle();
            c.rect('menu', find.byKey(const ValueKey('home_utility_menu')));
            c.rect('close', find.byKey(const ValueKey('home_menu_close')));
            for (final action in [
              'switchChild',
              'parents',
              'language',
              'settings',
              'about',
            ]) {
              c.rect(action, find.byKey(ValueKey('home_menu_$action')));
            }
            await c.still('menu_settled');
            c.save();
            await t.tap(find.byKey(const ValueKey('home_menu_close')));
            await t.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('home_utility_menu')),
              findsNothing,
            );
            expect(t.takeException(), isNull);
          });
        }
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
  final home = HomeScreen();
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.noScaling,
          disableAnimations: reducedMotion,
          accessibleNavigation: reducedMotion,
        ),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: home,
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  await waitAssets(t);
}

class Capture {
  Capture(this.t, this.boundary, this.stem);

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

  Future<void> sequence(String name, List<int> times) async {
    var previous = 0;
    for (final elapsed in times) {
      await t.pump(Duration(milliseconds: elapsed - previous));
      previous = elapsed;
      final file = '${name}_${elapsed.toString().padLeft(3, '0')}ms';
      await still(file);
      final menu = find.byKey(const ValueKey('home_utility_menu'));
      final scale = find.byKey(const ValueKey('home_menu_scale'));
      final fade = find.byKey(const ValueKey('home_menu_fade'));
      double? scaleValue;
      double? opacity;
      if (scale.evaluate().isNotEmpty) {
        final widget = t.widget(scale);
        if (widget is ScaleTransition) scaleValue = widget.scale.value;
        if (widget is Transform) scaleValue = widget.transform.entry(0, 0);
      }
      if (fade.evaluate().isNotEmpty) {
        final widget = t.widget(fade);
        if (widget is FadeTransition) opacity = widget.opacity.value;
        if (widget is Opacity) opacity = widget.opacity;
      }
      trace.add({
        'direction': name,
        'elapsed_ms': elapsed,
        'png': '${stem}_$file.png',
        'menu_present': menu.evaluate().isNotEmpty,
        'menu_bounds': menu.evaluate().isNotEmpty ? bounds(menu) : null,
        'scale': scaleValue,
        'opacity': opacity,
      });
    }
  }

  Future<void> still(String name) async {
    // A zero-time pump flushes paint without advancing the animation clock.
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

  void save() {
    final folder = Directory(output)..createSync(recursive: true);
    File(
      '${folder.path}/${stem}_geometry.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
    if (trace.isNotEmpty) {
      File(
        '${folder.path}/${stem}_trace.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(trace));
    }
  }
}
