// Opt-in visual evidence from production Profile widgets and synthetic data.
// This file is outside normal test discovery and is included in the review ZIP.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';
import 'package:jain_stories_app/widgets/profile_switcher_sheet.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'comic_floating_review_test.dart' show loadFonts;
import 'profile_liquid_glass_review_test.dart' as fixture;

const reviewRoot = String.fromEnvironment(
  'PROFILE_GLASS_ROOT',
  defaultValue: '.codex-review/profile_real_liquid_glass',
);

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('real centered Profile popup geometry and reversible frames', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await fixture.mount(tester, boundary, const ProfileTab(), dark: false);
    final traces = <String, Object>{};

    await tester.ensureVisible(find.byTooltip('View All'));
    await tester.pumpAndSettle();
    traces['all_badges'] = await traceCycle(
      tester,
      boundary,
      'all_badges',
      () => tester.tap(find.byTooltip('View All')),
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );

    await tester.ensureVisible(find.text('words_learned_title'.tr).first);
    await tester.pumpAndSettle();
    traces['words_learned'] = await traceCycle(
      tester,
      boundary,
      'words_learned',
      () => tester.tap(find.text('words_learned_title'.tr).first),
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );

    await tester.ensureVisible(find.text('profile_history_title'.tr).first);
    await tester.pumpAndSettle();
    traces['reading_history'] = await traceCycle(
      tester,
      boundary,
      'reading_history',
      () => tester.tap(find.text('profile_history_title'.tr).first),
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );

    traces['switch_profile'] = await traceCycle(
      tester,
      boundary,
      'switch_profile',
      () async {
        showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
      },
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );

    showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
    await tester.pumpAndSettle();
    traces['create_profile'] = await traceCycle(
      tester,
      boundary,
      'create_profile',
      () => tester.tap(find.text('profile_add_new'.tr)),
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );
    await tester.tap(find.text('profile_add_new'.tr));
    await tester.pumpAndSettle();
    await fixture.still(tester, boundary, 'light_create_profile_keyboard_before');
    final keyboardBefore = geometry(tester);
    for (var i = 0; i <= 6; i++) {
      tester.view.viewInsets = FakeViewPadding(bottom: (i * 50).toDouble());
      await tester.pump(const Duration(milliseconds: 40));
      await fixture.motionFrame(
        tester,
        boundary,
        'create_profile_keyboard',
        i,
      );
    }
    await tester.pumpAndSettle();
    await fixture.still(tester, boundary, 'light_create_profile_keyboard_after');
    final keyboardAfter = geometry(tester, keyboardBottom: 300);
    await tester.ensureVisible(find.text('profile_create_action'.tr).last);
    await tester.pumpAndSettle();
    await fixture.still(
      tester,
      boundary,
      'light_create_profile_keyboard_actions_visible',
    );
    final actionRect = tester.getRect(find.text('profile_create_action'.tr).last);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ProfileTab))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ProfileTab))).pop();
    await tester.pumpAndSettle();
    traces['create_profile_keyboard'] = {
      'before': keyboardBefore,
      'after': keyboardAfter,
      'action_after_internal_scroll': {
        'top': actionRect.top,
        'bottom': actionRect.bottom,
        'within_unobstructed_viewport': actionRect.bottom < 544,
      },
    };

    traces['streak_details'] = await traceCycle(
      tester,
      boundary,
      'streak_details',
      () async {
        showStreakDetailsSheet(
          tester.element(find.byType(ProfileTab)),
          currentStreak: 5,
          bestStreak: 12,
        );
      },
      () => Navigator.of(tester.element(find.byType(ProfileTab))).pop(),
    );

    writeJson('MODAL_GEOMETRY_TRACE.json', {
      'source': 'production Flutter widgets with synthetic Profile fixture',
      'viewport_dp': [390, 844],
      'safe_area_insets_dp': {'left': 0, 'top': 0, 'right': 0, 'bottom': 0},
      'traces': traces,
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass samples two live Profile backgrounds', (tester) async {
    final boundary = GlobalKey();
    await fixture.mount(tester, boundary, const ProfileTab(), dark: false);
    final profileContext = tester.element(find.byType(ProfileTab));
    showProfileSwitcherSheet(profileContext);
    await tester.pumpAndSettle();
    await fixture.still(tester, boundary, 'light_switch_over_identity');
    final identityRect = geometry(tester);
    Navigator.of(profileContext).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('profile_history_title'.tr).first);
    await tester.pumpAndSettle();
    showProfileSwitcherSheet(profileContext);
    await tester.pumpAndSettle();
    await fixture.still(tester, boundary, 'light_switch_over_feature_cards');
    final featuresRect = geometry(tester);
    writeJson('TRANSPARENCY_GEOMETRY.json', {
      'same_popup': 'Switch Profile',
      'backgrounds': {
        'learner_identity': identityRect,
        'feature_cards': featuresRect,
      },
      'screenshots': [
        'screenshots/after/light_switch_over_identity.png',
        'screenshots/after/light_switch_over_feature_cards.png',
      ],
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked Avatar panel centers over actual Avatar artwork', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await fixture.mount(tester, boundary, const MyAvatarScreen(), dark: false);
    final locked = find.byKey(const ValueKey('collection-tree'));
    await tester.ensureVisible(locked);
    await tester.pumpAndSettle();
    await tester.tap(locked);
    await tester.pumpAndSettle();
    await fixture.still(tester, boundary, 'light_locked_avatar_dialog');
    writeJson('AVATAR_LOCKED_GEOMETRY.json', geometry(tester));
    expect(tester.takeException(), isNull);
  });
}

Future<Map<String, Object?>> traceCycle(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
  Future<void> Function() open,
  void Function() close,
) async {
  final openFrames = <Map<String, Object?>>[];
  final closeFrames = <Map<String, Object?>>[];
  await fixture.motionFrame(tester, boundary, '${name}_open', 0);
  await open();
  await tester.pump();
  for (var i = 1; i <= 14; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    await fixture.motionFrame(tester, boundary, '${name}_open', i);
    openFrames.add({'time_ms': i * 20, ...geometry(tester)});
  }
  await tester.pumpAndSettle();
  await fixture.motionFrame(tester, boundary, '${name}_open', 15);
  final settled = geometry(tester);
  await fixture.still(tester, boundary, 'light_${name}_centered');

  await fixture.motionFrame(tester, boundary, '${name}_close', 0);
  close();
  await tester.pump();
  for (var i = 1; i <= 14; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    await fixture.motionFrame(tester, boundary, '${name}_close', i);
    closeFrames.add({'time_ms': i * 20, ...geometry(tester)});
  }
  await tester.pumpAndSettle();
  await fixture.motionFrame(tester, boundary, '${name}_close', 15);
  return {
    'opening': openFrames,
    'settled': settled,
    'closing': closeFrames,
    'after_close': geometry(tester),
  };
}

Map<String, Object?> geometry(WidgetTester tester, {double keyboardBottom = 0}) {
  const viewport = Size(390, 844);
  final panel = find.byKey(const ValueKey('profile-glass-dialog'));
  if (panel.evaluate().isEmpty) return {'panel': null};
  final render = tester.renderObject<RenderBox>(panel.last);
  final material = tester.widget<GlassSurface>(panel.last);
  final transformed = MatrixUtils.transformRect(
    render.getTransformTo(null),
    Offset.zero & render.size,
  );
  final usableCenter = Offset(195, (844 - keyboardBottom) / 2);
  return {
    'panel': {
      'left': transformed.left,
      'top': transformed.top,
      'right': transformed.right,
      'bottom': transformed.bottom,
      'width': transformed.width,
      'height': transformed.height,
      'center_x': transformed.center.dx,
      'center_y': transformed.center.dy,
      'center_delta_x': transformed.center.dx - usableCenter.dx,
      'center_delta_y': transformed.center.dy - usableCenter.dy,
      'screen_bottom_gap': viewport.height - transformed.bottom,
      'touches_bottom_edge': transformed.bottom >= viewport.height - .5,
      'corner_radius': material.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      'fill_alpha': material.fill?.a,
      'blur_sigma': material.blurSigma,
    },
    'viewport_dp': {'width': viewport.width, 'height': viewport.height},
    'keyboard_bottom_dp': keyboardBottom,
    'usable_center_dp': [usableCenter.dx, usableCenter.dy],
    'internal_scrollable': find.byKey(
      const ValueKey('profile-glass-dialog-scroll'),
    ).evaluate().isNotEmpty,
  };
}

void writeJson(String name, Object value) {
  final file = File('$reviewRoot/$name');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(value));
}
