// Opt-in Stage C evidence. Renders production Profile widgets with the
// synthetic data from profile_liquid_glass_review_test.dart. No user data or
// Android recording frames enter these screenshots.
//
// Before/after use the same fixture and viewport:
// flutter test --no-pub tool/final_profile_material_capture_test.dart --dart-define=FINAL_PROFILE_MATERIAL_PHASE=before
// flutter test --no-pub tool/final_profile_material_capture_test.dart --dart-define=FINAL_PROFILE_MATERIAL_PHASE=after
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/profile_glass_dialog.dart';
import 'package:jain_stories_app/widgets/profile_switcher_sheet.dart';

import 'comic_floating_review_test.dart' show loadFonts;
import 'profile_liquid_glass_review_test.dart' as fixture;

const _phase = String.fromEnvironment(
  'FINAL_PROFILE_MATERIAL_PHASE',
  defaultValue: 'after',
);
const _reviewRoot = String.fromEnvironment(
  'FINAL_APP_REVIEW_ROOT',
  defaultValue: '.codex-review/final_app_visual_consistency',
);
const _panelKey = ValueKey('profile-glass-dialog');

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$_phase $mode Profile glass on two live backgrounds', (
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
      final profileScroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ProfileTab),
          matching: find.byType(Scrollable),
        ).first,
      ).position;
      final captures = <String, Object?>{};

      // All Badges is opened through its real production entry point. Moving
      // only the live Profile scroll offset behind the settled modal gives a
      // paired material comparison with identical dialog content and bounds.
      await tester.ensureVisible(find.byTooltip('View All'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('View All'));
      await tester.pumpAndSettle();
      expect(find.byKey(_panelKey), findsOneWidget);
      captures.addAll(await _captureBackdropPair(
        tester,
        boundary,
        profileScroll,
        '${mode}_all_badges',
      ));
      Navigator.of(tester.element(find.byType(ProfileTab))).pop();
      await tester.pumpAndSettle();

      // The same paired capture for the compact Profile switcher. This is
      // useful for measuring the material without badge tiles over most of it.
      profileScroll.jumpTo(0);
      await tester.pumpAndSettle();
      showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
      await tester.pumpAndSettle();
      expect(find.byKey(_panelKey), findsOneWidget);
      captures.addAll(await _captureBackdropPair(
        tester,
        boundary,
        profileScroll,
        '${mode}_switch_profile',
      ));
      Navigator.of(tester.element(find.byType(ProfileTab))).pop();
      await tester.pumpAndSettle();

      final file = File('$_reviewRoot/traces/profile_material_${_phase}_$mode.json');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
        'source': 'production Flutter Profile widgets with synthetic data',
        'phase': _phase,
        'appearance': mode,
        'viewport_dp': {'width': 390, 'height': 844},
        'capture_pixel_ratio': 1,
        'captures': captures,
      }));
      expect(tester.takeException(), isNull);
    });
  }
}

Future<Map<String, Object?>> _captureBackdropPair(
  WidgetTester tester,
  GlobalKey boundary,
  ScrollPosition profileScroll,
  String prefix,
) async {
  final captures = <String, Object?>{};
  for (final (background, targetOffset) in [
    ('identity', 0.0),
    ('feature_cards', math.min(420.0, profileScroll.maxScrollExtent)),
  ]) {
    profileScroll.jumpTo(targetOffset);
    await tester.pumpAndSettle();
    final stem = '${prefix}_over_$background';
    await _still(tester, boundary, stem);
    captures[stem] = {
      'screenshot': 'screenshots/$_phase/$stem.png',
      'background': background,
      'profile_scroll_offset_dp': profileScroll.pixels,
      ..._materialTrace(tester),
    };
  }
  return captures;
}

Map<String, Object?> _materialTrace(WidgetTester tester) {
  final panel = find.byKey(_panelKey).last;
  final render = tester.renderObject<RenderBox>(panel);
  final glass = tester.widget<GlassSurface>(panel);
  final context = tester.element(panel);
  final rect = MatrixUtils.transformRect(
    render.getTransformTo(null),
    Offset.zero & render.size,
  );
  return {
    'dialog_rect_dp': {
      'left': rect.left,
      'top': rect.top,
      'right': rect.right,
      'bottom': rect.bottom,
      'width': rect.width,
      'height': rect.height,
      'center_x': rect.center.dx,
      'center_y': rect.center.dy,
    },
    'material': {
      'fill_argb': glass.fill?.toARGB32(),
      'fill_alpha': glass.fill?.a,
      'blur_sigma_dp': glass.blurSigma,
      'corner_radius_dp': glass.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      'sheen_enabled': glass.sheen,
      'border_argb': glass.border == null
          ? AppColors.glassFloatingRim.toARGB32()
          : null,
      'uses_default_border': glass.border == null,
      'shadow_count': (glass.boxShadow ?? AppColors.glassShadowLifted).length,
      'barrier_argb': ProfileGlassTones.barrier(context).toARGB32(),
      'barrier_alpha': ProfileGlassTones.barrier(context).a,
      'palette_cream_card_argb': AppColors.creamCard.toARGB32(),
      'brightness': Theme.of(context).brightness.name,
    },
  };
}

Future<void> _still(
  WidgetTester tester,
  GlobalKey boundary,
  String stem,
) async {
  // Image widgets decode asynchronously in the test renderer. Capture after
  // live Avatar/background art and the settled dialog have resolved.
  for (var attempt = 0; attempt < 20; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    final artwork = tester.widgetList<RawImage>(find.byType(RawImage));
    if (artwork.every((image) => image.image != null)) break;
  }
  await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory('$_reviewRoot/screenshots/$_phase');
      folder.createSync(recursive: true);
      File('${folder.path}/$stem.png').writeAsBytesSync(
        data!.buffer.asUint8List(),
      );
    } finally {
      image.dispose();
    }
  });
}
