import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'color_theme_test.dart' show initialize;

Finder get lens => find.byKey(navToggleThumbKey);
Finder get track => find.byKey(const ValueKey('nav_home_profile_glass'));
Finder get search => find.byKey(const ValueKey('nav_search_glass'));
double travel(WidgetTester tester) => (tester.getSize(track).width - 10) / 2;
double progress(WidgetTester tester) {
  final left = tester.getRect(track).left + 5;
  return (tester.getCenter(lens).dx - left - travel(tester) / 2) /
      travel(tester);
}

void main() {
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
  });
  final events = <int>[];
  Future<void> mount(
    WidgetTester tester, {
    int selected = 0,
    double width = 390,
    bool reduced = false,
    bool accessible = false,
    bool settle = true,
  }) async {
    events.clear();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forLocale(null, AppPalette.light),
        home: StatefulBuilder(
          builder: (context, update) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduced,
              accessibleNavigation: accessible,
            ),
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: GlassNavCluster(
                  selectedIndex: selected,
                  homeLabel: 'Home',
                  profileLabel: 'Profile',
                  searchLabel: 'Search',
                  onDestinationSelected: (value) {
                    events.add(value);
                    update(() => selected = value);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<TestGesture> move(
    WidgetTester tester,
    double amount, {
    Offset? start,
  }) async {
    final gesture = await tester.startGesture(start ?? tester.getCenter(lens));
    await gesture.moveBy(
      Offset(travel(tester) * amount, 0),
      timeStamp: const Duration(milliseconds: 300),
    );
    await tester.pump();
    return gesture;
  }

  Future<void> releaseSlow(WidgetTester tester, TestGesture gesture) async {
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
  }

  double presence(WidgetTester tester) => tester
      .widget<Transform>(find.byKey(const ValueKey('nav_lens_presence')))
      .transform
      .getMaxScaleOnAxis();

  for (final reduced in [false, true]) {
    for (final cancel in [false, true]) {
      testWidgets('held lens response reduced=$reduced cancel=$cancel', (
        tester,
      ) async {
        await mount(tester, reduced: reduced);
        expect(presence(tester), 1);
        final gesture = await tester.startGesture(tester.getCenter(lens));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(events, isEmpty);
        expect(presence(tester), closeTo(1.10, .001));
        await tester.pump(const Duration(seconds: 3));
        expect(presence(tester), closeTo(1.10, .001));
        await gesture.moveBy(Offset(travel(tester) * .7, 0));
        await tester.pump();
        expect(events, [2]);
        expect(presence(tester), closeTo(1.10, .001));
        if (cancel) {
          await gesture.cancel();
        } else {
          await gesture.up(timeStamp: const Duration(seconds: 5));
        }
        await tester.pumpAndSettle();
        expect(presence(tester), 1);
        expect(progress(tester), closeTo(cancel ? 0 : 1, .001));
      });
    }
  }

  testWidgets('initial hint has two mild cycles then stays idle', (
    tester,
  ) async {
    await mount(tester, settle: false);
    expect(presence(tester), 1);
    for (var cycle = 0; cycle < 2; cycle++) {
      await tester.pump(const Duration(milliseconds: 600));
      expect(presence(tester), closeTo(1.03, .001));
      await tester.pump(const Duration(milliseconds: 600));
      expect(presence(tester), closeTo(1, .001));
    }
    await tester.pump(const Duration(seconds: 8));
    expect(presence(tester), 1);
    expect(events, isEmpty);
  });

  testWidgets('touch cancels hint permanently and reduced motion disables it', (
    tester,
  ) async {
    await mount(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(presence(tester), closeTo(1.03, .001));
    final gesture = await tester.startGesture(tester.getCenter(lens));
    await tester.pump();
    // Decorative hint disappears immediately, before press animation advances.
    expect(presence(tester), 1);
    await gesture.cancel();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    expect(presence(tester), 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await mount(tester, reduced: true, settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(presence(tester), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('mouse hover is mild; held press wins and exit settles', (
    tester,
  ) async {
    await mount(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(lens));
    await tester.pumpAndSettle();
    expect(presence(tester), closeTo(1.03, .001));
    await mouse.down(tester.getCenter(lens));
    await tester.pumpAndSettle();
    expect(presence(tester), closeTo(1.10, .001));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(presence(tester), closeTo(1.03, .001));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(presence(tester), 1);
    await mouse.removePointer();
  });

  testWidgets(
    'initial endpoints and both tap directions use existing callback',
    (tester) async {
      await mount(tester);
      expect(progress(tester), closeTo(0, .001));
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(progress(tester), closeTo(1, .001));
      expect(events, [2]);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(progress(tester), closeTo(0, .001));
      expect(events, [2, 0]);
    },
  );
  for (final start in ['icon', 'label', 'background']) {
    testWidgets(
      'drag from $start follows finger before release, commits once',
      (tester) async {
        await mount(tester);
        final home = tester.getRect(lens);
        final point = start == 'icon'
            ? Offset(home.center.dx, home.top + 17)
            : start == 'label'
            ? tester.getCenter(find.text('Home'))
            : Offset(home.left + 9, home.center.dy);
        final gesture = await move(tester, .35, start: point);
        expect(progress(tester), closeTo(.35, .015));
        expect(events, isEmpty);
        await gesture.moveBy(
          Offset(travel(tester) * .37, 0),
          timeStamp: const Duration(milliseconds: 600),
        );
        await tester.pump();
        expect(progress(tester), closeTo(.72, .015));
        expect(events, [2]);
        await releaseSlow(tester, gesture);
        expect(events, [2]);
        expect(progress(tester), closeTo(1, .001));
      },
    );
  }
  testWidgets('short slow drag returns Home without navigation', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await move(tester, .35);
    await releaseSlow(tester, gesture);
    expect(events, isEmpty);
    expect(progress(tester), closeTo(0, .001));
  });
  testWidgets('live hysteresis switches once per stable threshold crossing', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await move(tester, .5);
    expect(events, isEmpty);
    expect(
      tester
          .widget<GlassNavCluster>(find.byType(GlassNavCluster))
          .selectedIndex,
      0,
    );
    var previous = .5;
    var time = 300;
    for (final next in [.56, .62, .70, .51, .50, .46]) {
      await gesture.moveBy(
        Offset((next - previous) * travel(tester), 0),
        timeStamp: Duration(milliseconds: time += 100),
      );
      await tester.pump();
      expect(progress(tester), closeTo(next, .015));
      expect(events, [2]);
      expect(
        tester
            .widget<GlassNavCluster>(find.byType(GlassNavCluster))
            .selectedIndex,
        2,
      );
      previous = next;
    }
    await gesture.moveBy(
      Offset((.44 - previous) * travel(tester), 0),
      timeStamp: const Duration(milliseconds: 1100),
    );
    await tester.pump();
    expect(events, [2, 0]);
    expect(
      tester
          .widget<GlassNavCluster>(find.byType(GlassNavCluster))
          .selectedIndex,
      0,
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(events, [2, 0]);
  });
  for (final initial in [0, 2]) {
    testWidgets(
      'release corrects live destination from $initial within hysteresis band',
      (tester) async {
        await mount(tester, selected: initial);
        final gesture = await move(tester, initial == 0 ? .7 : -.7);
        expect(events, [initial == 0 ? 2 : 0]);
        await gesture.moveBy(
          Offset(travel(tester) * (initial == 0 ? -.22 : .22), 0),
          timeStamp: const Duration(milliseconds: 650),
        );
        await tester.pump();
        expect(events, [initial == 0 ? 2 : 0]);
        await releaseSlow(tester, gesture);
        expect(events, [initial == 0 ? 2 : 0, initial]);
        expect(progress(tester), closeTo(initial == 0 ? 0 : 1, .001));
      },
    );
  }
  testWidgets('live callbacks deduplicate before a parent frame', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await tester.startGesture(tester.getCenter(lens));
    await gesture.moveBy(Offset(travel(tester) * .6, 0));
    await gesture.moveBy(Offset(travel(tester) * .1, 0));
    expect(events, [2]);
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    expect(events, [2]);
    await tester.pumpAndSettle();
    expect(progress(tester), closeTo(1, .001));
  });
  testWidgets(
    'Profile to Home and crossing then reversing do not flicker pages',
    (tester) async {
      await mount(tester, selected: 2);
      var gesture = await move(tester, -.7);
      expect(progress(tester), closeTo(.3, .015));
      expect(events, [0]);
      await releaseSlow(tester, gesture);
      expect(events, [0]);
      gesture = await move(tester, .75);
      await gesture.moveBy(
        Offset(-travel(tester) * .5, 0),
        timeStamp: const Duration(milliseconds: 650),
      );
      await tester.pump();
      expect(progress(tester), closeTo(.25, .015));
      await releaseSlow(tester, gesture);
      expect(events, [0, 2, 0]);
      expect(progress(tester), closeTo(0, .001));
    },
  );
  for (final initial in [0, 2]) {
    testWidgets(
      'fast flick from $initial crosses destination without midpoint',
      (tester) async {
        await mount(tester, selected: initial);
        final direction = initial == 0 ? 1.0 : -1.0;
        final gesture = await tester.startGesture(tester.getCenter(lens));
        for (var i = 1; i <= 4; i++) {
          await gesture.moveBy(
            Offset(direction * 8, 0),
            timeStamp: Duration(milliseconds: i * 8),
          );
          await tester.pump(const Duration(milliseconds: 8));
        }
        expect((progress(tester) - (initial == 0 ? 0 : 1)).abs(), lessThan(.5));
        await gesture.up(timeStamp: const Duration(milliseconds: 34));
        await tester.pumpAndSettle();
        expect(events, [initial == 0 ? 2 : 0]);
      },
    );
  }
  testWidgets('cancel restores selection; tiny movement stays a tap', (
    tester,
  ) async {
    await mount(tester);
    var gesture = await move(tester, .8);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(events, [2, 0]);
    expect(progress(tester), closeTo(0, .001));
    gesture = await tester.startGesture(tester.getCenter(lens));
    await gesture.moveBy(const Offset(4, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(events, [2, 0, 0]);
  });
  testWidgets('reduced motion still tracks finger and snaps on release', (
    tester,
  ) async {
    await mount(tester, reduced: true);
    final width = tester.getSize(lens).width;
    final gesture = await move(tester, .7);
    expect(progress(tester), closeTo(.7, .015));
    expect(tester.getSize(lens).width, width);
    expect(events, [2]);
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    await tester.pump();
    expect(progress(tester), closeTo(1, .001));
    expect(events, [2]);
  });
  testWidgets('accessibleNavigation tracks the finger and snaps on release', (
    tester,
  ) async {
    await mount(tester, accessible: true);
    final width = tester.getSize(lens).width;
    final gesture = await move(tester, .7);
    expect(progress(tester), closeTo(.7, .015));
    expect(tester.getSize(lens).width, width);
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    await tester.pump();
    expect(progress(tester), closeTo(1, .001));
    expect(events, [2]);
  });
  testWidgets('new tap interrupts release; repeated taps remain callbacks', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await move(tester, .7);
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(progress(tester), closeTo(0, .001));
    expect(events, [2, 0]);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(events, [2, 0, 0]);
  });
  testWidgets('Search stays separate; overdrag clamps to Profile', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await move(tester, 3);
    expect(tester.getRect(lens).right, lessThan(tester.getRect(search).left));
    await releaseSlow(tester, gesture);
    expect(events, [2]);
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    expect(events, [2, 1]);
    expect(lens, findsNothing);
    await tester.drag(track, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(events, [2, 1]);
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    expect(events, [2, 1, 1]);
  });
  for (final width in [320.0, 360.0, 390.0, 430.0, 900.0]) {
    testWidgets('$width track uses measured travel', (tester) async {
      await mount(tester, width: width);
      final gesture = await move(tester, .6);
      expect(progress(tester), closeTo(.6, .015));
      await releaseSlow(tester, gesture);
      expect(events, [2]);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('resize during a held drag cannot strand the lens', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await move(tester, .7);
    tester.view.physicalSize = const Size(900, 800);
    await tester.pump();
    expect(progress(tester), closeTo(.7, .015));
    await gesture.moveBy(
      const Offset(10, 0),
      timeStamp: const Duration(milliseconds: 700),
    );
    await tester.pump();
    expect(progress(tester), closeTo(.7 + 10 / travel(tester), .015));
    await releaseSlow(tester, gesture);
    expect(progress(tester), closeTo(1, .001));
  });
  testWidgets(
    'real Home/Profile retain their scroll positions across drag commits',
    (tester) async {
      await initialize();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          theme: AppTheme.forLocale(null, AppPalette.light),
          home: HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final homeScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('home_scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      homeScroll.position.jumpTo(180);
      await tester.pump();
      final gesture = await move(tester, .7);
      expect(Get.find<HomeController>().tabIndex.value, 2);
      expect(find.byType(ProfileTab), findsOneWidget);
      await releaseSlow(tester, gesture);
      expect(Get.find<HomeController>().tabIndex.value, 2);
      final profileScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ProfileTab),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      profileScroll.position.jumpTo(120);
      await tester.pump();
      await releaseSlow(tester, await move(tester, -.7));
      final homeAgain = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('home_scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(homeAgain.position.pixels, 180);
      await releaseSlow(tester, await move(tester, .7));
      final profileAgain = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ProfileTab),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(profileAgain.position.pixels, 120);
    },
  );
}
