import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/access.dart';
import 'package:jain_stories_app/features/adventure/memory_garden_screen.dart';
import 'package:jain_stories_app/features/adventure/world.dart';
import 'package:jain_stories_app/features/adventure/world_artwork.dart';
import 'package:jain_stories_app/features/adventure/world_clock.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show capture, mount, snap;
import '../color_theme_test.dart' show initialize;
import 'phase10b_pilot_test.dart' show waitImages;

Finder key(String id) => find.byKey(ValueKey(id));

Future<void> frames(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 65));
  }
}

ScrollPosition positionIn(WidgetTester tester, Finder view) => tester
    .state<ScrollableState>(
      find.descendant(of: view, matching: find.byType(Scrollable)).first,
    )
    .position;

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    WorldClock.overrideNow = null;
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });

  test('All four original images have disjoint, in-bounds hit regions', () {
    const image = Rect.fromLTWH(0, 0, 1, 1);
    for (final art in WorldArtwork.values) {
      expect(art.landmarks, hasLength(Place.values.length));
      for (final (index, (target, label)) in art.landmarks.indexed) {
        expect(image.contains(target.topLeft), isTrue, reason: art.name);
        expect(image.contains(target.bottomRight), isTrue, reason: art.name);
        expect(image.contains(label), isTrue, reason: art.name);
        for (final (other, _) in art.landmarks.skip(index + 1)) {
          expect(target.overlaps(other), isFalse, reason: art.name);
        }
      }
      expect(art.trail.every(image.contains), isTrue, reason: art.name);
    }
  });

  testWidgets('Illustrated targets, large text fallback and stable navigation', (
    t,
  ) async {
    for (final (size, night) in [
      (const Size(320, 700), false),
      (const Size(390, 844), true),
      (const Size(860, 430), false),
      (const Size(1100, 800), true),
    ]) {
      await initialize();
      WorldClock.overrideNow = () => DateTime(2026, 12, 18, night ? 22 : 12);
      final boundary = GlobalKey();
      await mount(
        t,
        boundary,
        HomeScreen(),
        width: size.width.toInt(),
        reduced: true,
      );
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      await t.tap(key('mode_play'));
      await t.pumpAndSettle();
      await waitImages(t);
      final header = t.getRect(key('home_brand_header'));
      final scene = t.getRect(key('landscape'));
      final wide = size.width > size.height;
      expect(scene.width / scene.height, closeTo(wide ? 1.5 : 2 / 3, 0.001));
      final mapScroll = positionIn(t, key('world_scroll'));
      final variant =
          '${size.width.toInt()}x${size.height.toInt()}_${night ? 'night' : 'day'}';
      await snap(t, boundary, 'world/${variant}_top');

      for (final p in Place.values) {
        final marker = key('landmark_${p.name}');
        await Scrollable.ensureVisible(t.element(marker), alignment: .5);
        await t.pumpAndSettle();
        expect(t.getSize(marker).shortestSide, greaterThanOrEqualTo(44));
        final name = p.title.$1;
        expect(find.bySemanticsLabel(RegExp('^$name\\.')), findsOneWidget);
        if (p == Place.memory) {
          final pond = t.getRect(key('landscape'));
          final point = wide ? const Offset(.49, .57) : const Offset(.48, .56);
          await t.tapAt(
            pond.topLeft +
                Offset(point.dx * pond.width, point.dy * pond.height),
          );
          await t.pumpAndSettle();
          expect(find.byType(MemoryGardenScreen), findsOneWidget);
          if (capture) await waitImages(t);
          await snap(t, boundary, 'world/${variant}_memory');
          await t.tap(key('memory_garden_back'));
        } else {
          await t.tapAt(
            t.getCenter(marker) - Offset(t.getSize(marker).width * .18, 0),
          );
          await t.pumpAndSettle();
          expect(key('destination_preview_dialog'), findsOneWidget);
          expect(find.text(name), findsNWidgets(2));
          await t.tap(key('preview_dialog_close'));
        }
        await t.pumpAndSettle();
      }
      mapScroll.jumpTo(mapScroll.maxScrollExtent);
      await t.pumpAndSettle();
      expect(t.getRect(key('home_brand_header')), header);
      await snap(t, boundary, 'world/${variant}_lower');
      mapScroll.jumpTo(0);
      await t.pumpAndSettle();
      final toggle = key('world_view_toggle');
      final toggleRect = t.getRect(toggle);
      final icon = find.descendant(of: toggle, matching: find.byType(Icon));
      final focus = Focus.of(t.element(icon));
      focus.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(key('landscape'), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(7));
      expect(t.getRect(toggle).left, toggleRect.left);
      expect(t.getRect(toggle).size, toggleRect.size);
      expect(focus.hasFocus, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(key('landscape'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    }
  }, skip: !adventureReview);

  for (final (language, night) in [('kn', false), ('hi', true)]) {
    testWidgets('Map and accessible list in $language', (t) async {
      await initialize();
      WorldClock.overrideNow = () => DateTime(2026, 12, 18, night ? 22 : 12);
      final boundary = GlobalKey();
      await mount(
        t,
        boundary,
        HomeScreen(),
        width: 390,
        language: language,
        reduced: true,
      );
      await t.tap(key('mode_play'));
      await t.pumpAndSettle();
      if (capture) await waitImages(t);
      await snap(t, boundary, 'world/${language}_top');
      final scroll = positionIn(t, key('world_scroll'));
      scroll.jumpTo(scroll.maxScrollExtent);
      await t.pumpAndSettle();
      await snap(t, boundary, 'world/${language}_lower');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await mount(
        t,
        boundary,
        HomeScreen(),
        width: 320,
        language: language,
        scale: 2,
        accessibleNavigation: true,
        reduced: true,
      );
      await t.tap(key('mode_play'));
      await t.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(7));
      expect(key('landscape'), findsNothing);
      await snap(t, boundary, 'world/${language}_accessible_list');
      expect(t.takeException(), isNull);
    }, skip: !adventureReview);
  }

  testWidgets('World animation pauses on background and covered routes', (
    t,
  ) async {
    await initialize();
    WorldClock.overrideNow = () => DateTime(2026, 12, 18, 12);
    final boundary = GlobalKey();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await mount(t, boundary, HomeScreen(), width: 390);
    if (capture) await waitImages(t);
    await snap(t, boundary, 'world/read');
    await t.tap(key('mode_play'));
    await frames(t);
    await waitImages(t);
    await snap(t, boundary, 'world/day');
    expect(t.binding.hasScheduledFrame, isTrue);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(t.binding.hasScheduledFrame, isTrue);

    if (capture) {
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 90));
        await snap(
          t,
          boundary,
          'recording/water/${i.toString().padLeft(3, '0')}',
        );
      }
    }

    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.tap(key('world_butterfly_demo'));
    await frames(t);
    if (capture) {
      for (var i = 0; i < 70; i++) {
        await t.pump(const Duration(milliseconds: 250));
        await snap(
          t,
          boundary,
          'recording/guide/${i.toString().padLeft(3, '0')}',
        );
      }
    }

    final marker = key('landmark_heritage');
    final gesture = await t.startGesture(t.getCenter(marker));
    await t.pump(const Duration(milliseconds: 80));
    await snap(t, boundary, 'world/temple_pressed');
    await gesture.up();
    await t.pumpAndSettle();
    await snap(t, boundary, 'world/temple_preview');
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.tap(key('preview_dialog_close'));
    await frames(t);
    expect(t.binding.hasScheduledFrame, isTrue);

    await Scrollable.ensureVisible(
      t.element(key('landmark_memory')),
      alignment: .45,
    );
    await frames(t);
    await t.tap(key('landmark_memory'));
    await t.pump(const Duration(milliseconds: 80));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pumpAndSettle();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(t);
    expect(find.byType(MemoryGardenScreen), findsNothing);

    final header = t.getRect(key('home_brand_header'));
    final scroll = positionIn(t, key('world_scroll'));
    scroll.jumpTo(scroll.maxScrollExtent);
    await frames(t);
    await snap(t, boundary, 'world/home_glass_underlap');
    expect(t.getRect(key('home_brand_header')), header);
    await t.tap(key('mode_read'));
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
  }, skip: !adventureReview);

  testWidgets(
    'Settings, personalization and Family Dashboard sample the scrollable backdrop',
    (t) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(t, boundary, const SettingsScreen(), width: 390);
      await t.pumpAndSettle();
      if (capture) await waitImages(t);
      final back = key('settings_back_button');
      final backRect = t.getRect(back);
      final scroll = key('settings_main_scroll');
      await snap(t, boundary, 'glass/settings_top');
      positionIn(t, scroll).jumpTo(192);
      await t.pumpAndSettle();
      expect(t.getRect(back), backRect);
      expect(find.byType(BackdropFilter), findsWidgets);
      await snap(t, boundary, 'glass/settings_underlap');

      final theme = key('settings_color_theme');
      positionIn(t, scroll).jumpTo(0);
      await t.pumpAndSettle();
      await t.ensureVisible(theme);
      await t.pumpAndSettle();
      await t.tap(theme);
      await t.pumpAndSettle();
      final done = key('theme_picker_done');
      final doneRect = t.getRect(done);
      expect(
        find.ancestor(of: done, matching: find.byType(LiquidNavigationGlass)),
        findsOneWidget,
      );
      positionIn(t, key('theme_gallery_scroll')).jumpTo(220);
      await t.pumpAndSettle();
      expect(t.getRect(done), doneRect);
      await snap(t, boundary, 'glass/personalization_underlap');
      await t.tap(done);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();

      await mount(t, boundary, const FamilyDashboardScreen(), width: 390);
      await t.pumpAndSettle();
      if (capture) await waitImages(t);
      final familyBack = key('family_dashboard_back_button');
      final familyRect = t.getRect(familyBack);
      await snap(t, boundary, 'glass/family_top');
      final familyScroll = find.byType(Scrollable).first;
      t.state<ScrollableState>(familyScroll).position.jumpTo(256);
      await t.pumpAndSettle();
      expect(t.getRect(familyBack), familyRect);
      expect(find.byType(BackdropFilter), findsWidgets);
      await snap(t, boundary, 'glass/family_underlap');
      expect(t.takeException(), isNull);
    },
  );
}
