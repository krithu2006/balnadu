import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/access.dart';
import 'package:jain_stories_app/features/adventure/liquid_mode_switch.dart';
import 'package:jain_stories_app/features/adventure/world.dart';
import 'package:jain_stories_app/features/adventure/world_clock.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';

import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount, snap;
import '../color_theme_test.dart' show initialize;
import 'phase10b_pilot_test.dart' show waitImages;

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> timeSignal(WidgetTester t) async {
  await t.binding.defaultBinaryMessenger.handlePlatformMessage(
    'balnadu/world_clock',
    const StandardMethodCodec().encodeMethodCall(const MethodCall('changed')),
    (_) {},
  );
  await t.pump();
}

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    WorldClock.overrideNow = null;
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });
  testWidgets('Wall time boundaries, resume, hidden route and zone changes', (
    t,
  ) async {
    var time = DateTime(2026, 12, 1, 5, 59, 59);
    final retiring = WorldClock(() => time);
    final clock = WorldClock(() => time)..show(true);
    retiring.dispose();
    addTearDown(clock.dispose);
    expect(clock.value, isTrue);
    time = DateTime(2026, 12, 1, 6);
    await t.pump(const Duration(seconds: 1));
    expect(clock.value, isFalse);
    time = DateTime(2026, 12, 1, 17, 59, 59);
    await timeSignal(t);
    expect(clock.value, isFalse);
    time = DateTime(2026, 12, 1, 18);
    await t.pump(const Duration(seconds: 1));
    expect(clock.value, isTrue);
    clock.didChangeAppLifecycleState(AppLifecycleState.paused);
    time = DateTime(2026, 12, 2, 7);
    await timeSignal(t);
    expect(clock.value, isTrue);
    clock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(clock.value, isFalse);
    clock.show(false);
    time = DateTime(2026, 12, 2, 23);
    clock.show(true);
    expect(clock.value, isTrue);
    clock.show(false);
  });
  testWidgets(
    'System dark and synchronized legacy values resolve to light palettes',
    (t) async {
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      final theme = await initialize();
      for (final old in ['system', 'dark']) {
        await theme.restoreBackupData({'mode': old, 'colorTheme': 'peacock'});
        theme.reloadFromStorage();
        expect(theme.exportBackupData(), {
          'mode': 'light',
          'colorTheme': 'peacock',
        });
        expect(theme.themeData.brightness, Brightness.light);
      }
      final boundary = GlobalKey();
      await mount(t, boundary, const SettingsScreen(), width: 390);
      await t.ensureVisible(key('settings_color_theme'));
      await t.tap(key('settings_color_theme'));
      await t.pumpAndSettle();
      await waitImages(t);
      await snap(t, boundary, '10b3/personalize');
      expect(find.text('System'), findsNothing);
      expect(find.text('Dark'), findsNothing);
      expect(
        Theme.of(t.element(key('theme_picker_done'))).brightness,
        Brightness.light,
      );
    },
  );
  testWidgets(
    'Reduced motion commits once, keeps touch bounds and snaps at release',
    (t) async {
      await initialize();
      var calls = 0;
      bool play = false;
      await mount(
        t,
        GlobalKey(),
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 148,
              child: StatefulBuilder(
                builder: (context, setLocal) => LiquidGlassModeSwitch(
                  isPlay: play,
                  onChanged: (v) => setLocal(() {
                    play = v;
                    calls++;
                  }),
                ),
              ),
            ),
          ),
        ),
        width: 320,
        language: 'kn',
        scale: 2.3,
        reduced: true,
      );
      for (final id in ['mode_read', 'mode_play']) {
        expect(t.getSize(key(id)).height, greaterThanOrEqualTo(48));
        expect(t.getSize(key(id)).width, greaterThanOrEqualTo(48));
      }
      final start = t.getCenter(key('mode_read'));
      final end = t.getCenter(key('mode_play'));
      final drag = await t.startGesture(start);
      await drag.moveBy(const Offset(50, 0));
      await t.pump();
      expect(calls, 0);
      await drag.up();
      await t.pump();
      expect(calls, 1);
      expect(t.getCenter(key('mode_lens')).dx, closeTo(end.dx, .1));
      await t.tap(key('mode_play'));
      await t.pump();
      expect(calls, 1);
      await t.dragFrom(end, const Offset(0, 65));
      expect(calls, 1);
      await t.tap(key('mode_read'));
      await t.pump();
      expect(calls, 2);
      expect(t.getCenter(key('mode_lens')).dx, closeTo(start.dx, .1));
    },
  );
  if (!adventureReview) return;
  testWidgets(
    'Continuous drag, cancelled release, flick, rapid taps and fixed header',
    (t) async {
      await initialize();
      var time = DateTime(2026, 12, 1, 12);
      WorldClock.overrideNow = () => time;
      final boundary = GlobalKey();
      final pointer = ValueNotifier<Offset?>(null);
      addTearDown(pointer.dispose);
      await mount(
        t,
        boundary,
        Listener(
          onPointerDown: (e) => pointer.value = e.position,
          onPointerMove: (e) => pointer.value = e.position,
          onPointerUp: (_) => pointer.value = null,
          onPointerCancel: (_) => pointer.value = null,
          child: Stack(
            children: [
              HomeScreen(),
              ValueListenableBuilder<Offset?>(
                valueListenable: pointer,
                builder: (_, p, child) => p == null
                    ? const SizedBox.shrink()
                    : Positioned(
                        left: p.dx - 11,
                        top: p.dy - 11,
                        child: IgnorePointer(
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x353B72BC),
                              border: Border.all(
                                color: const Color(0xcc315c9e),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        width: 390,
      );
      Future<void> settle() async {
        for (int i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 65));
        }
      }

      Future<void> shot(String name) async {
        await settle();
        await waitImages(t);
        await snap(t, boundary, '10b3/$name');
      }

      await shot('read');
      final header = t.getRect(key('home_brand_header'));
      final lens = key('mode_lens');
      final start = t.getCenter(lens);
      final gesture = await t.startGesture(start);
      await gesture.moveBy(const Offset(36, 0));
      await t.pump();
      expect(t.getCenter(lens).dx - start.dx, closeTo(36, 1));
      expect(key('home_scroll'), findsOneWidget);
      await gesture.cancel();
      await settle();
      expect(t.getCenter(lens), start);
      await t.dragFrom(start, const Offset(25, 0));
      await settle();
      expect(key('home_scroll'), findsOneWidget);
      int frame = 0;
      Future<void> record() async {
        await t.pump(const Duration(milliseconds: 45));
        await snap(
          t,
          boundary,
          '10b3/frames/${(frame++).toString().padLeft(3, '0')}',
        );
      }

      for (final direction in [1, -1]) {
        final down = t.getCenter(lens);
        final drag = await t.startGesture(down);
        for (int i = 0; i < 4; i++) {
          await record();
        }
        for (int i = 1; i <= 18; i++) {
          await drag.moveTo(down + Offset(direction * i * 3.8, 0));
          await record();
        }
        expect(
          key(direction == 1 ? 'home_scroll' : 'world_scroll'),
          findsOneWidget,
        );
        await drag.up();
        await t.pump();
        await waitImages(t);
        for (int i = 0; i < 6; i++) {
          await record();
        }
      }
      expect(key('home_scroll'), findsOneWidget);
      await t.timedDragFrom(
        start,
        const Offset(40, 0),
        const Duration(milliseconds: 40),
        frequency: 240,
      );
      await settle();
      expect(key('world_scroll'), findsOneWidget);
      await shot('day');
      final scroll = t
          .state<ScrollableState>(
            find
                .descendant(
                  of: key('world_scroll'),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      scroll.jumpTo(24);
      await t.pump();
      time = DateTime(2026, 12, 1, 19);
      await timeSignal(t);
      await shot('night_scrolled');
      expect(
        t.widget<AdventureWorld>(find.byType(AdventureWorld)).night,
        isTrue,
      );
      expect(scroll.pixels, 24);
      scroll.jumpTo(0);
      await shot('night');
      expect(Theme.of(t.element(lens)).brightness, Brightness.light);
      for (final mode in ['read', 'play', 'read']) {
        await t.tap(key('mode_$mode'));
        await t.pump(const Duration(milliseconds: 45));
      }
      await settle();
      await t.drag(key('home_scroll'), const Offset(0, -275));
      await shot('underlap');
      expect(t.getRect(key('home_brand_header')), header);
      await t.drag(key('home_scroll'), const Offset(0, 500));
      await settle();
      t.view.physicalSize = const Size(1100, 800);
      await shot('tablet');
      expect(t.takeException(), isNull);
    },
  );
}
