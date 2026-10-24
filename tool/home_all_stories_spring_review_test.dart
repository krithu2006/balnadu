// Opt-in visual evidence from the unchanged production screen tree.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment(
  'HOME_SPRING_PHASE',
  defaultValue: 'after',
);
const output = '.codex-review/home_all_stories_spring/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    for (final journeys in [false, true]) {
      final stem =
          '${dark ? 'dark' : 'light'}_home${journeys ? '_journeys' : ''}';
      testWidgets('$phase $stem real Flutter capture', (t) async {
        final boundary = GlobalKey();
        await mount(t, boundary, dark: dark, journeys: journeys);
        final evidence = Capture(t, boundary, stem);
        await evidence.still('rest');
        evidence.rect('navigation', find.byType(GlassNavCluster));
        if (journeys) {
          final card = find.byKey(
            const ValueKey('home_continue_story_bahubali'),
          );
          evidence.rect('continuation', card);
          if (phase == 'after') await evidence.press('continuation', card);
          final shelf = find.byKey(const ValueKey('home_continue_shelf'));
          final shelfPosition = t
              .state<ScrollableState>(
                find.descendant(of: shelf, matching: find.byType(Scrollable)),
              )
              .position;
          shelfPosition.jumpTo(shelfPosition.maxScrollExtent);
          await t.pumpAndSettle();
          await evidence.still('shelf_second');
          if (phase == 'after') {
            shelfPosition.jumpTo(0);
            await t.pumpAndSettle();
            await evidence.scroll(
              'horizontal_cancel',
              card,
              const Offset(-220, 0),
            );
          }
        } else {
          final spotlight = find.byKey(
            const ValueKey('home_featured_bahubali'),
          );
          evidence.rect('spotlight', spotlight);
          if (phase == 'after') await evidence.press('spotlight', spotlight);
          final homeScroll = find.byKey(const ValueKey('home_scroll'));
          final position = t
              .state<ScrollableState>(
                find.descendant(
                  of: homeScroll,
                  matching: find.byType(Scrollable),
                ),
              )
              .position;
          position.jumpTo(420);
          await t.pumpAndSettle();
          await waitAssets(t);
          await evidence.still('explore_rest');
          final explore = find.byKey(const ValueKey('home_story_bahubali'));
          evidence.rect('explore', explore);
          if (phase == 'after') {
            await evidence.press('explore', explore);
            await evidence.scroll(
              'vertical_cancel',
              explore,
              const Offset(0, -200),
            );
          }
        }
        evidence.save();
        expect(t.takeException(), isNull);
      });
    }
    final stem = '${dark ? 'dark' : 'light'}_all_stories';
    testWidgets('$phase $stem View All and production list capture_refresh', (
      t,
    ) async {
      final boundary = GlobalKey();
      await mount(t, boundary, dark: dark);
      Get.find<HomeController>().changeTab(1);
      await t.pumpAndSettle();
      await waitAssets(t);
      final evidence = Capture(t, boundary, stem);
      await evidence.still('view_all_rest');
      final viewAll = find.byKey(const ValueKey('discover_view_all'));
      evidence.rect('view_all', viewAll);
      if (phase == 'after') await evidence.press('view_all', viewAll);
      await t.tap(viewAll);
      await t.pumpAndSettle();
      await waitAssets(t);
      expect(find.byType(AllStoriesPage), findsOneWidget);
      await evidence.still('rest');
      final tile = find.byKey(const ValueKey('all_stories_card_bahubali'));
      evidence.rect('tile', tile);
      if (phase == 'after') {
        await evidence.press('tile', tile);
        await evidence.scroll(
          'list_scroll_cancel',
          tile,
          const Offset(0, -220),
        );
      }
      evidence.save();
      expect(t.takeException(), isNull);
    });
    if (phase == 'after') {
      testWidgets(
        '$phase ${dark ? 'dark' : 'light'} utility menu press capture_refresh',
        (t) async {
          final boundary = GlobalKey();
          await mount(t, boundary, dark: dark);
          final evidence = Capture(
            t,
            boundary,
            '${dark ? 'dark' : 'light'}_home',
          );
          final geometryFile = File('$output/${evidence.stem}_geometry.json');
          evidence.geometry.addAll(
            Map<String, Object>.from(
              jsonDecode(geometryFile.readAsStringSync()) as Map,
            ),
          );
          final utility = find.byKey(
            const ValueKey('home_utility_menu_button'),
          );
          evidence.rect('utility', utility);
          await evidence.press('utility', utility);
          evidence.save();
          expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary, {
  required bool dark,
  bool journeys = false,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.locale = LanguageService.english;
  Get.find<LanguageService>().currentLocale.value = LanguageService.english;
  if (journeys) {
    Get.find<ProgressService>().readerPositions['bahubali'] = 2;
    Get.find<ProgressService>().comicPositions['bahubali'] = 2;
  }
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: LanguageService.english,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) =>
          RepaintBoundary(key: boundary, child: child!),
      home: HomeScreen(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  await waitAssets(t);
  expect(
    t.widgetList<RawImage>(find.byType(RawImage)).any((w) => w.image != null),
    isTrue,
  );
}

Future<void> waitAssets(WidgetTester t) async {
  for (var attempt = 0; attempt < 120; attempt++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pump(const Duration(milliseconds: 300));
    final images = t.widgetList<RawImage>(find.byType(RawImage)).toList();
    if (attempt >= 5 &&
        images.isNotEmpty &&
        images.every((w) => w.image != null)) {
      return;
    }
  }
  expect(
    t.widgetList<RawImage>(find.byType(RawImage)).every((w) => w.image != null),
    isTrue,
    reason:
        'Every actual visible/cache-area artwork must decode before capture.',
  );
}

class Capture {
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  Capture(this.t, this.boundary, this.stem);

  void rect(String label, Finder finder) {
    final r = t.getRect(finder);
    geometry[label] = [r.left, r.top, r.width, r.height];
  }

  Future<void> still(String name, {bool frame = false}) async {
    await t.pump();
    await t.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final path = frame
          ? '$output/frames/${stem}_$name.png'
          : '$output/${stem}_$name.png';
      final file = File(path);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> press(String action, Finder finder) async {
    var frame = 0;
    Future<void> sample() =>
        still('$action/${(frame++).toString().padLeft(4, '0')}', frame: true);
    await sample();
    final gesture = await t.startGesture(t.getCenter(finder));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await still('${action}_pressed');
    await gesture.cancel();
    for (var i = 0; i < 18; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
      if (i == 2) await still('${action}_release');
    }
    await t.pumpAndSettle();
    await still('${action}_settled');
  }

  Future<void> scroll(String action, Finder finder, Offset delta) async {
    rect(action, finder);
    var frame = 0;
    Future<void> sample() =>
        still('$action/${(frame++).toString().padLeft(4, '0')}', frame: true);
    await sample();
    final gesture = await t.startGesture(t.getCenter(finder));
    await t.pump(const Duration(milliseconds: 140));
    await sample();
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(delta / 8);
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await gesture.up();
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await t.pumpAndSettle();
    await still('${action}_settled');
    expect(
      find.byType(stem.endsWith('_all_stories') ? AllStoriesPage : HomeScreen),
      findsOneWidget,
      reason: 'The same production screen must remain after a scroll gesture.',
    );
  }

  void save() {
    File(
      '$output/${stem}_geometry.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
  }
}
