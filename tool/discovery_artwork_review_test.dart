import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const _root = String.fromEnvironment('BALNADU_REVIEW_ROOT');
const _phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');
Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  if (_root.isEmpty || !{'before', 'after'}.contains(_phase)) {
    throw StateError('Set the BALNADU review flags.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final (name, locale, dark, size, scale, missing) in [
    ('light', LanguageService.english, false, const Size(390, 844), 1.0, false),
    ('dark', LanguageService.english, true, const Size(390, 844), 1.0, false),
    (
      'kannada',
      LanguageService.kannada,
      false,
      const Size(390, 844),
      1.0,
      false,
    ),
    (
      'hindi-large',
      LanguageService.hindi,
      true,
      const Size(320, 844),
      1.6,
      false,
    ),
    (
      'missing',
      LanguageService.english,
      false,
      const Size(390, 844),
      1.0,
      true,
    ),
  ]) {
    testWidgets('discovery $_phase $name', (tester) async {
      final theme = await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      if (!missing && name == 'light') {
        Get.find<ProgressService>().saveComicPosition('bahubali', 4);
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final boundary = GlobalKey();
      final home = missing
          ? HomeScreen(
              storyCatalog: () => const [
                Story(
                  id: 'art_fixture',
                  title: 'Missing artwork fixture',
                  description: 'Bundled image unavailable',
                  coverImagePath: 'assets/missing-review-cover.png',
                  pages: [],
                ),
              ],
            )
          : HomeScreen();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: home,
        ),
      );
      await _save(tester, boundary, '$name-home');
      if (missing) return;
      if (name == 'light') {
        final homeScroll = _scroll(tester, 'home_scroll');
        if (_phase == 'after') {
          for (var index = 0; index < 18; index++) {
            homeScroll.jumpTo(index * 24);
            await tester.pump(const Duration(milliseconds: 50));
            await _capture(
              tester,
              boundary,
              'frames/${index.toString().padLeft(3, '0')}.png',
            );
          }
        }
        homeScroll.jumpTo(420);
        await _save(tester, boundary, 'light-explore');
        homeScroll.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(_key('home_utility_menu_button'));
        await _save(tester, boundary, 'light-menu');
        await tester.tap(_key('home_menu_close'));
        await tester.pumpAndSettle();
      }
      Get.find<HomeController>().changeTab(1);
      await _save(tester, boundary, '$name-search');
      if (name != 'light') return;
      final search = _scroll(tester, 'discover_scroll_view');
      search.jumpTo(260);
      await _save(tester, boundary, 'light-categories');
      search.jumpTo(0);
      await tester.pumpAndSettle();
      final featured = _key('discover_story_bahubali');
      await tester.tapAt(tester.getRect(featured).center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await _save(tester, boundary, 'light-storybook', settle: false);
      Get.back<void>();
      await tester.pumpAndSettle();
      await tester.tap(_key('discover_comic_bahubali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await _save(tester, boundary, 'light-comic-book', settle: false);
    });
  }
}

ScrollPosition _scroll(WidgetTester tester, String key) => tester
    .state<ScrollableState>(
      find.descendant(of: _key(key), matching: find.byType(Scrollable)).first,
    )
    .position;

Future<void> _save(
  WidgetTester tester,
  GlobalKey key,
  String name, {
  bool settle = true,
}) async {
  if (settle) await tester.pumpAndSettle();
  await waitAssets(tester);
  await _capture(tester, key, 'screenshots/$_phase/$name.png');
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$_root/$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  expect(tester.takeException(), isNull);
}
