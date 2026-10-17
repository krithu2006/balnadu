// Real production-reader frames; phase only labels the artifact directory.
// Run with --dart-define=COMIC_REVIEW_ROOT=.codex-review/comic_edge_docking
// and --dart-define=COMIC_REVIEW_PHASE=before (before production edits), or after.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as regression;
import 'comic_floating_review_test.dart' as review;

void main() {
  setUpAll(() async {
    await Directory(review.output).create(recursive: true);
    await review.loadFonts();
  });
  tearDown(Get.reset);
  for (final config in [
    ('en', false),
    ('kn', false),
    ('hi', false),
    ('en', true),
  ]) {
    testWidgets('edge docking ${config.$1} dark=${config.$2}', (tester) async {
      final theme = await initialize();
      final locale = Locale(config.$1);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.find<ProgressService>().saveComicPosition('bahubali', 1);
      theme.setMode(config.$2 ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme.themeData,
          locale: locale,
          translations: AppTranslations(),
          builder: (context, child) => RepaintBoundary(
            key: key,
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: child!,
            ),
          ),
          home: ComicReaderScreen(),
        ),
      );
      await review.settle(tester);
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await review.settle(tester);
      final stem = '${config.$1}_${config.$2 ? 'dark' : 'light'}';
      final button = find.byKey(const ValueKey('comic_magnifier_button'));
      final page = find.byKey(const ValueKey('comic_page_frame'));
      final original = tester.getRect(page);
      var frame = 0;
      Future<void> snap(String label) async {
        expect(tester.getRect(page), original);
        await review.capture(
          tester,
          key,
          '${stem}_${(frame++).toString().padLeft(3, '0')}_$label',
        );
      }

      await snap('initial_right');
      final gesture = await tester.startGesture(tester.getCenter(button));
      final start = tester.getCenter(button);
      final dialogue = tester.getCenter(review.target(ComicTextKind.dialogue));
      for (var i = 1; i <= 8; i++) {
        await gesture.moveTo(Offset.lerp(start, dialogue, i / 8)!);
        await tester.pump(const Duration(milliseconds: 32));
        await snap('drag_left');
      }
      await review.settle(tester);
      await snap('popup_held');
      await gesture.up();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        await snap('release_left');
      }
      await review.settle(tester);
      await snap('left_docked');
      expect(find.byType(ComicLiquidLens), findsNothing);
      final leftDock = tester.getCenter(button);
      final viewing = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final lowerRight = Offset(viewing.right - 42, viewing.bottom - 80);
      final second = await tester.startGesture(leftDock);
      for (var i = 1; i <= 8; i++) {
        await second.moveTo(Offset.lerp(leftDock, lowerRight, i / 8)!);
        await tester.pump(const Duration(milliseconds: 32));
        await snap('drag_lower_right');
      }
      await second.up();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        await snap('release_right');
      }
      await review.settle(tester);
      await snap('right_docked');
      final rightDock = tester.getCenter(button);
      final third = await tester.startGesture(rightDock);
      await tester.pump();
      expect(tester.getCenter(button), rightDock);
      await snap('third_drag_starts_at_dock');
      await third.moveBy(const Offset(-35, -30));
      await tester.pump(const Duration(milliseconds: 32));
      await snap('third_drag_moves');
      await third.cancel();
      await review.settle(tester);
      await snap('cancel_restores_dock');
      if (review.phase == 'after') {
        expect(leftDock.dx, lessThan(viewing.center.dx));
        expect(rightDock.dx, greaterThan(viewing.center.dx));
        expect(rightDock.dy, closeTo(lowerRight.dy, .1));
        expect(tester.getCenter(button), rightDock);
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('real pinch and page curl still work after edge docking', (
    tester,
  ) async {
    await regression.mount(tester);
    final button = find.byKey(const ValueKey('comic_magnifier_button'));
    final drag = await tester.startGesture(tester.getCenter(button));
    await drag.moveTo(const Offset(60, 360));
    await drag.up();
    await review.settle(tester);
    final dock = tester.getRect(button);
    await tester.tap(button);
    await review.settle(tester);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final center = tester.getCenter(find.byType(InteractiveViewer));
    final first = await tester.startGesture(
      center - const Offset(30, 0),
      pointer: 11,
    );
    final second = await tester.startGesture(
      center + const Offset(30, 0),
      pointer: 12,
    );
    for (var i = 1; i <= 6; i++) {
      await first.moveTo(center - Offset(30 + i * 12.0, 0));
      await second.moveTo(center + Offset(30 + i * 12.0, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await first.up();
    await second.up();
    await review.settle(tester);
    expect(
      viewer.transformationController!.value.getMaxScaleOnAxis(),
      greaterThan(1.15),
    );
    expect(tester.getRect(button), dock);
    await tester.tap(button);
    await review.settle(tester);
    expect(
      tester.widget<PageFlipView>(find.byType(PageFlipView)).turnsEnabled,
      isTrue,
    );
    final controller = Get.find<ComicController>();
    final prior = controller.currentPage.value;
    // The decorative page frame is inside the viewport's gesture surface.
    await tester.dragFrom(center, const Offset(-270, 0));
    await review.settle(tester);
    expect(controller.currentPage.value, prior + 1);
    expect(tester.getRect(button), dock);
    expect(tester.takeException(), isNull);
  });

  tearDownAll(() async {
    await File('${review.output}/geometry.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(review.evidence),
    );
  });
}
