import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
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
const _featured = ValueKey('home_featured_bahubali');
const _resume = ValueKey('home_continue_comic_bahubali');

void main() {
  if (_root.isEmpty || !{'before', 'after'}.contains(_phase)) {
    throw StateError('Set BALNADU_REVIEW_ROOT and BALNADU_REVIEW_PHASE.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  final en = LanguageService.english;
  for (final (name, locale, dark, scale, reduced, size, progress) in [
    ('light', en, false, 1.0, false, const Size(390, 844), ''),
    ('dark', en, true, 1.0, false, const Size(390, 844), ''),
    ('unfinished-story', en, false, 1.0, false, const Size(390, 844), 'story'),
    ('unfinished-comic', en, false, 1.0, false, const Size(390, 844), 'comic'),
    if (_phase == 'after') ...[
      (
        'kannada',
        LanguageService.kannada,
        false,
        1.0,
        false,
        const Size(390, 844),
        '',
      ),
      (
        'hindi',
        LanguageService.hindi,
        false,
        1.0,
        false,
        const Size(390, 844),
        '',
      ),
      ('narrow', en, false, 1.0, false, const Size(320, 700), ''),
      ('large-text', en, false, 1.6, false, const Size(390, 844), ''),
      ('reduced-motion', en, false, 1.0, true, const Size(390, 844), ''),
      ('desktop', en, false, 1.0, false, const Size(1280, 900), ''),
    ],
  ]) {
    testWidgets('Home $_phase $name', (tester) async {
      final theme = await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      final saved = Get.find<ProgressService>();
      if (progress == 'story') saved.saveReaderPosition('bahubali', 3);
      if (progress == 'comic') saved.saveComicPosition('bahubali', 4);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
              accessibleNavigation: reduced,
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await waitAssets(tester);
      await _capture(tester, boundary, 'screenshots/$_phase/$name.png');
      if (_phase == 'after' && name == 'light') {
        final page = find.byKey(const ValueKey('home_scroll'));
        final scroll = tester
            .state<ScrollableState>(
              find
                  .descendant(of: page, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        for (var frame = 0; frame <= 24; frame++) {
          scroll.jumpTo(frame * 12);
          await tester.pump(const Duration(milliseconds: 40));
          await _frame(tester, boundary, 'scroll', frame);
          if (frame == 18) {
            await _capture(
              tester,
              boundary,
              'screenshots/regression/scroll-under.png',
            );
          }
        }
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
      }

      if (_phase == 'after' &&
          ['light', 'unfinished-comic', 'reduced-motion'].contains(name)) {
        final target = find.byKey(
          name == 'unfinished-comic' ? _resume : _featured,
        );
        final at = tester.getCenter(target);
        TestGesture? gesture;
        for (var frame = 0; frame < 32; frame++) {
          if (frame == 2) gesture = await tester.startGesture(at);
          if (frame == 6) await gesture!.up();
          if (frame == 6 && reduced) await tester.tapAt(at);
          await tester.pump(const Duration(milliseconds: 40));
          await _frame(tester, boundary, name, frame);
          if (frame == 5 && name == 'light') {
            await _capture(
              tester,
              boundary,
              'screenshots/after/featured-pressed.png',
            );
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _frame(
  WidgetTester tester,
  GlobalKey key,
  String clip,
  int index,
) => _capture(
  tester,
  key,
  'frames/$clip/${index.toString().padLeft(3, '0')}.png',
);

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
}
