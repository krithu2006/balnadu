// Opt-in visual evidence. Captures production Profile widgets with synthetic
// learner data; run explicitly, outside the normal test discovery directory.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import 'comic_floating_review_test.dart' show loadFonts;
import 'profile_liquid_glass_review_test.dart' as fixture;

const reviewRoot = String.fromEnvironment(
  'PROFILE_CORRECTION_ROOT',
  defaultValue: '.codex-review/profile_glass_layout_correction',
);

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('capture corrected My Avatar $mode geometry and motion', (
      tester,
    ) async {
      final boundary = GlobalKey();
      await fixture.mount(
        tester,
        boundary,
        const MyAvatarScreen(),
        dark: dark,
        width: 390,
        height: 844,
      );
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final traces = <String, Object>{};

      await capture(tester, boundary, '${mode}_top');
      traces['top'] = geometry(tester, scroll);

      await putFirstRowAt(tester, scroll, 125);
      await capture(tester, boundary, '${mode}_collection_before_scroll');
      traces['collection_before_scroll'] = geometry(tester, scroll);
      await motionFrame(tester, boundary, '${mode}_scroll_under_header', 0);

      final start = scroll.pixels;
      await putFirstRowAt(tester, scroll, 6);
      final near = scroll.pixels;
      for (var frame = 1; frame <= 5; frame++) {
        scroll.jumpTo(start + (near - start) * frame / 5);
        await tester.pump();
        await motionFrame(
          tester,
          boundary,
          '${mode}_scroll_under_header',
          frame,
        );
      }
      await capture(tester, boundary, '${mode}_first_row_near_header');
      traces['first_row_near_header'] = geometry(tester, scroll);

      final deep = (near + 280).clamp(0.0, scroll.maxScrollExtent);
      for (var frame = 6; frame <= 10; frame++) {
        scroll.jumpTo(near + (deep - near) * (frame - 5) / 5);
        await tester.pump();
        await motionFrame(
          tester,
          boundary,
          '${mode}_scroll_under_header',
          frame,
        );
      }
      await capture(tester, boundary, '${mode}_deeper_scroll');
      traces['deeper_scroll'] = geometry(tester, scroll);

      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_return_to_top');
      traces['return_to_top'] = geometry(tester, scroll);

      await putFirstRowAt(tester, scroll, 125);
      final cat = find.byKey(const ValueKey('collection-cat')).last;
      final rabbit = find.byKey(const ValueKey('collection-rabbit'));
      await tester.tap(cat);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_selected_cat');
      traces['selected_cat'] = geometry(tester, scroll);

      await motionFrame(tester, boundary, '${mode}_avatar_selection', 0);
      final press = await tester.startGesture(tester.getCenter(rabbit));
      for (var frame = 1; frame <= 4; frame++) {
        await tester.pump(const Duration(milliseconds: 40));
        await motionFrame(tester, boundary, '${mode}_avatar_selection', frame);
      }
      await press.up();
      for (var frame = 5; frame <= 9; frame++) {
        await tester.pump(const Duration(milliseconds: 40));
        await motionFrame(tester, boundary, '${mode}_avatar_selection', frame);
      }
      await tester.pumpAndSettle();
      await motionFrame(tester, boundary, '${mode}_avatar_selection', 10);
      await capture(tester, boundary, '${mode}_selected_rabbit');
      traces['selected_rabbit'] = geometry(tester, scroll);

      final locked = find.byKey(const ValueKey('collection-tree'));
      await tester.ensureVisible(locked);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_locked_tree_card');
      traces['locked_tree_card'] = geometry(tester, scroll);
      await tester.tap(locked);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_locked_tree_sheet');

      final file = File('$reviewRoot/geometry/${mode}_390x844.json');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'viewport_dp': {'width': 390, 'height': 844},
          'mode': mode,
          'source': 'Flutter production widgets with synthetic fixture',
          'stages': traces,
        }),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('capture corrected sparse Profile sheets $mode', (
      tester,
    ) async {
      final boundary = GlobalKey();
      await fixture.mount(
        tester,
        boundary,
        const ProfileTab(),
        dark: dark,
        width: 390,
        height: 844,
      );
      final traces = <String, Object>{};

      await tester.ensureVisible(find.text('words_learned_title'.tr).first);
      await tester.tap(find.text('words_learned_title'.tr).first);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_words_learned');
      traces['words_learned'] = sheetGeometry(tester);
      Navigator.of(tester.element(find.byType(ProfileTab))).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('profile_history_title'.tr).first);
      await tester.tap(find.text('profile_history_title'.tr).first);
      await tester.pumpAndSettle();
      await capture(tester, boundary, '${mode}_reading_history');
      traces['reading_history'] = sheetGeometry(tester);

      final file = File(
        '$reviewRoot/geometry/${mode}_sparse_sheets_390x844.json',
      );
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'viewport_dp': {'width': 390, 'height': 844},
          'mode': mode,
          'fixture':
              'Synthetic learner with two learned words and one history item',
          'sheets': traces,
        }),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

Map<String, Object> sheetGeometry(WidgetTester tester) {
  final sheet = tester.getRect(find.byType(DraggableScrollableSheet).last);
  return {
    'sheet_rect': rectJson(sheet),
    'sheet_top': sheet.top,
    'sheet_height': sheet.height,
    'screen_coverage_fraction': sheet.height / 844,
  };
}

Future<void> putFirstRowAt(
  WidgetTester tester,
  ScrollPosition scroll,
  double distanceBelowHeader,
) async {
  final header = tester.getRect(find.byType(FloatingPageHeader));
  final cat = tester.getRect(find.byKey(const ValueKey('collection-cat')).last);
  final desiredTop = header.bottom + distanceBelowHeader;
  scroll.jumpTo(
    (scroll.pixels + cat.top - desiredTop).clamp(0.0, scroll.maxScrollExtent),
  );
  await tester.pumpAndSettle();
}

Map<String, Object?> geometry(WidgetTester tester, ScrollPosition scroll) {
  Rect rect(Finder finder) => tester.getRect(finder);
  final cat = rect(find.byKey(const ValueKey('collection-cat')).last);
  final rabbit = rect(find.byKey(const ValueKey('collection-rabbit')));
  final header = rect(find.byType(FloatingPageHeader));
  final scrollViewport = rect(find.byType(CustomScrollView));
  final visibleCat = cat.intersect(scrollViewport);
  final visibleRabbit = rabbit.intersect(scrollViewport);
  final horizontal = {
    'left_outer_margin': cat.left,
    'between_cards': rabbit.left - cat.right,
    'right_outer_margin': 390 - rabbit.right,
    'occupied_width': rabbit.right - cat.left,
    'right_blank_strip': 390 - rabbit.right,
    'width_difference': (cat.width - rabbit.width).abs(),
  };
  return {
    'scroll_offset': scroll.pixels,
    'header_rect': rectJson(header),
    'scroll_viewport_rect': rectJson(scrollViewport),
    'protected_content_top': scrollViewport.top,
    'header_to_viewport_gap': scrollViewport.top - header.bottom,
    'cat_rect': rectJson(cat),
    'rabbit_rect': rectJson(rabbit),
    'visible_cat_rect': visibleCat.isEmpty ? null : rectJson(visibleCat),
    'visible_rabbit_rect': visibleRabbit.isEmpty
        ? null
        : rectJson(visibleRabbit),
    'cat_clipped_by_viewport': cat.top < scrollViewport.top,
    'rabbit_clipped_by_viewport': rabbit.top < scrollViewport.top,
    'grid_horizontal': horizontal,
  };
}

Map<String, double> rectJson(Rect rect) => {
  'left': rect.left,
  'top': rect.top,
  'right': rect.right,
  'bottom': rect.bottom,
  'width': rect.width,
  'height': rect.height,
};

Future<void> capture(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    final artwork = tester.widgetList<RawImage>(find.byType(RawImage));
    if (artwork.every((image) => image.image != null)) break;
  }
  await writePng(tester, boundary, '$reviewRoot/screenshots/after/$name.png');
}

Future<void> motionFrame(
  WidgetTester tester,
  GlobalKey boundary,
  String sequence,
  int frame,
) => writePng(
  tester,
  boundary,
  '$reviewRoot/motion_frames/$sequence/${frame.toString().padLeft(2, '0')}.png',
);

Future<void> writePng(
  WidgetTester tester,
  GlobalKey boundary,
  String filename,
) async {
  await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(filename);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}
