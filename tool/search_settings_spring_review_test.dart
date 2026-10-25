// Opt-in, real production-widget evidence. Capture before production edits.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/language_toggle_button.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment(
  'STEP3_REVIEW_PHASE',
  defaultValue: 'after',
);
const output = '.codex-review/search_settings_spring/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$phase $mode Search production render', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, dark: dark, settings: false);
      final c = Capture(t, boundary, '${mode}_search');
      await c.still('rest');
      c.rect('navigation', find.byType(GlassNavCluster));
      final story = find.byKey(const ValueKey('discover_story_bahubali'));
      final viewAll = find.byKey(const ValueKey('discover_view_all'));
      c.rect('story', story);
      c.rect('view_all', viewAll);
      if (phase == 'after') {
        await c.press('story', story);
        await c.press('view_all', viewAll);
      }
      await t.tap(viewAll);
      await t.pumpAndSettle();
      await waitAssets(t);
      expect(find.byType(AllStoriesPage), findsOneWidget);
      await c.still('view_all_destination');
      Get.back<void>();
      await t.pumpAndSettle();
      await waitAssets(t);
      final scroll = find.byKey(const ValueKey('discover_scroll_view'));
      t
          .state<ScrollableState>(
            find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first,
          )
          .position
          .jumpTo(340);
      await t.pumpAndSettle();
      await c.still('filters_rest');
      final filter = find.byKey(const ValueKey('discover_chip_Ahimsa'));
      c.rect('filter', filter);
      if (phase == 'after') await c.press('filter', filter);
      t
          .state<ScrollableState>(
            find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first,
          )
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Bahubali');
      t.testTextInput.hide();
      Get.find<SearchTabController>().searchFocusNode.unfocus();
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('query_rest');
      final clear = find.descendant(
        of: find.byKey(const ValueKey('discover_search_field')),
        matching: find.byType(IconButton),
      );
      c.rect('clear', clear);
      if (phase == 'after') await c.press('clear', clear);
      if (phase == 'after') {
        Get.find<SearchTabController>().clearQuery();
        await t.pumpAndSettle();
        await waitAssets(t);
        await c.scroll('horizontal_cancel', story, const Offset(-180, 0));
      }
      c.save();
      expect(t.takeException(), isNull);
    });
    testWidgets('$phase $mode Settings production render', (t) async {
      final boundary = GlobalKey();
      await mount(t, boundary, dark: dark, settings: true);
      final c = Capture(t, boundary, '${mode}_settings');
      await c.still('rest');
      final language = find.byType(LanguageToggleButton);
      c.rect('language', language);
      if (phase == 'after') await c.press('language', language);
      await t.tap(language);
      await t.pumpAndSettle();
      await c.still('language_popup_rest');
      Navigator.of(t.element(find.byType(PopupMenuButton<Locale>))).pop();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('settings_color_theme')));
      await t.pumpAndSettle();
      expect(find.byType(ThemePicker), findsOneWidget);
      await c.still('themes_rest');
      final card = find.byKey(const ValueKey('theme_preview_signature'));
      c.rect('theme', card);
      if (phase == 'after') await c.press('theme', card);
      await t.tap(find.byKey(const ValueKey('theme_picker_done')));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('settings_about')),
        450,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('settings_main_scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      await c.still('ordinary_rest');
      final ordinary = find.byKey(const ValueKey('settings_about'));
      c.rect('ordinary', ordinary);
      if (phase == 'after') await c.press('ordinary', ordinary);
      c.save();
      expect(t.takeException(), isNull);
    });
  }
}

Future<void> mount(
  WidgetTester t,
  GlobalKey boundary, {
  required bool dark,
  required bool settings,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = await initialize();
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.locale = LanguageService.english;
  Get.find<LanguageService>().currentLocale.value = LanguageService.english;
  await t.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: LanguageService.english,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) =>
          RepaintBoundary(key: boundary, child: child!),
      home: settings ? const SettingsScreen() : HomeScreen(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  if (!settings) {
    Get.find<HomeController>().changeTab(1);
    await t.pumpAndSettle();
    await waitAssets(t);
  }
}

class Capture {
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  Capture(this.t, this.boundary, this.stem);

  void rect(String name, Finder f) {
    final r = t.getRect(f);
    geometry[name] = [r.left, r.top, r.width, r.height];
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
    await t.pumpAndSettle();
    await still('${action}_settled');
    expect(find.byType(SearchTab), findsOneWidget);
  }

  void save() => File(
    '$output/${stem}_geometry.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
}
