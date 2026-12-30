import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/decorations.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';
import 'package:flutter/material.dart';
import 'package:jain_stories_app/widgets/balnadu_motion.dart';
import 'package:jain_stories_app/widgets/search_lens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_gesture.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'color_theme_test.dart' show initialize;

Finder key(String id) => find.byKey(ValueKey(id));

void main() {
  tearDown(Get.reset);
  Future<HomeController> mount(WidgetTester t, {bool reduced = false}) async {
    await initialize();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en'),
        theme: AppTheme.forLocale(null, AppPalette.light),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: HomeScreen(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return Get.find<HomeController>();
  }

  testWidgets(
    'Filter returns to its trigger and reverses without a second route',
    (t) async {
      final home = await mount(t);
      home.changeTab(1);
      await t.pumpAndSettle();
      final filter = key('discover_filter');
      final trigger = t.getRect(filter);
      await t.tap(filter);
      await t.pump();
      final panel = key('discovery_dialog');
      final route = ModalRoute.of(t.element(panel))! as HomeUtilityMenuRoute;
      expect(route.triggerRect.center.dx, closeTo(trigger.center.dx, 1));
      await t.pump(const Duration(milliseconds: 90));
      expect(
        route.currentRect.width,
        inExclusiveRange(trigger.width, route.expandedRect.width),
      );
      await t.pumpAndSettle();
      expect(t.getRect(panel), route.expandedRect);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(milliseconds: 115));
      expect(route.closing, isTrue);
      await t.tapAt(trigger.center);
      await t.pumpAndSettle();
      expect(route.closing, isFalse);
      expect(ModalRoute.of(t.element(panel)), same(route));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(panel, findsNothing);
    },
  );
  testWidgets('interrupted dock transfer and retained library offset', (
    t,
  ) async {
    final home = await mount(t);
    final dock = find.byType(GlassNavCluster);
    final bounds = t.getRect(dock);
    home.changeTab(1);
    await t.pump();
    await t.pump(const Duration(milliseconds: 130));
    final lens = key('nav_travelling_lens');
    expect(lens, findsOneWidget);
    final center = t.getCenter(lens);
    home.changeTab(2);
    await t.pump();
    expect(t.getCenter(lens), center);
    await t.pump(const Duration(milliseconds: 50));
    home.changeTab(1);
    await t.pumpAndSettle();
    expect(t.getRect(dock), bounds);
    await t.tap(key('discover_view_all'));
    await t.pumpAndSettle();
    final list = key('discover_scroll_view');
    await t.fling(list, const Offset(0, -430), 4800);
    await t.pumpAndSettle();
    final scroll = t.widget<CustomScrollView>(list).controller!;
    final offset = scroll.offset;
    expect(offset, greaterThan(56));
    home.changeTab(0);
    await t.pumpAndSettle();
    expect(
      ModalRoute.of(t.element(dock))!.popDisposition,
      isNot(RoutePopDisposition.doNotPop),
    );
    home.changeTab(1);
    await t.pumpAndSettle();
    expect(scroll.offset, offset);
    await t.tap(key('discover_compact_search'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final field = key('discover_search_field');
    final mid = t.getSize(field).width;
    expect(find.byType(TextField), findsOneWidget);
    await t.pumpAndSettle();
    expect(mid, inExclusiveRange(48, t.getSize(field).width));
    expect(Get.find<SearchTabController>().searchFocusNode.hasFocus, isTrue);
    t.view.viewInsets = const FakeViewPadding(bottom: 290);
    await t.pumpAndSettle();
    t.renderObject(find.byType(EditableText)).showOnScreen();
    await t.pumpAndSettle();
    expect(scroll.offset, offset);
    await t.enterText(find.byType(TextField), 'bahu');
    await t.pumpAndSettle();
    expect(key('discover_story_bahubali'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Reader arrows use the live dock optics on a flat page', (
    t,
  ) async {
    await mount(t);
    final dock = t.widget<GlassSurface>(key('nav_search_glass'));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ReaderArrowButton(
              icon: Icons.chevron_right_rounded,
              semanticLabel: 'Next',
              onTap: () {},
              isPrimary: true,
            ),
          ),
        ),
      ),
    );
    final arrow = find.byType(ReaderArrowButton);
    final glass = t.widget<OpticalGlass>(
      find.descendant(of: arrow, matching: find.byType(OpticalGlass)),
    );
    expect(glass.lens, dock.lens);
    expect(glass.displaceEdge, isTrue);
    expect(glass.lens.depth, greaterThan(0));
    expect(glass.contact, isNotNull);
    expect(
      find.descendant(of: arrow, matching: find.byType(BackdropFilter)),
      findsWidgets,
    );
    final hold = await t.startGesture(t.getCenter(arrow));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(glass.press!.value, greaterThan(0));
    await hold.up();
    await t.pumpAndSettle();
  });

  testWidgets(
    'Cover flight isolates outgoing and incoming ink on every frame',
    (t) async {
      await mount(t);
      final card = key('home_featured_bahubali');
      final hero = find.byWidgetPredicate(
        (w) => w is Hero && w.tag == const ValueKey('home_featured_bahubali'),
      );
      expect(t.getSize(hero).width, lessThan(t.getSize(card).width / 2));
      await t.tap(card);
      await t.pump();
      Future<void> checkFrames() async {
        var partial = 0;
        for (var i = 0; i < 21; i++) {
          await t.pump(const Duration(milliseconds: 16));
          final ink = t
              .widget<FadeTransition>(key('artwork_content'))
              .opacity
              .value;
          final paper = t
              .widget<FadeTransition>(key('artwork_paper'))
              .opacity
              .value;
          if (ink > 0) expect(paper, 1.0);
          if (ink > 0 && ink < 1) partial++;
        }
        expect(partial, greaterThan(2));
      }

      await checkFrames();
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pump();
      await checkFrames();
      await t.pumpAndSettle();
      expect(card.hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'More, Filter and Values traverse the same normalized frames on reversal',
    (t) async {
      final home = await mount(t);
      Future<List<double>> trace(String trigger, String surface) async {
        await t.tap(key(trigger));
        await t.pump();
        final route =
            ModalRoute.of(t.element(key(surface)))! as HomeUtilityMenuRoute;
        final values = <double>[];
        Future<void> sample(int frames) async {
          for (var i = 0; i < frames; i++) {
            await t.pump(const Duration(milliseconds: 16));
            final rect = t.getRect(key(surface));
            final start = route.triggerRect, end = route.expandedRect;
            final width =
                (rect.width - start.width) / (end.width - start.width);
            final height =
                (rect.height - start.height) / (end.height - start.height);
            final opacity = t.widget<Opacity>(key('home_menu_fade')).opacity;
            expect(width, closeTo(route.progress.value.clamp(0.0, 1.0), .0001));
            expect(
              rect.left,
              closeTo(start.left + (end.left - start.left) * width, .001),
            );
            expect(
              rect.top,
              closeTo(start.top + (end.top - start.top) * height, .001),
            );
            final radius =
                (route.currentRadius - 25) /
                (route.placement == PanelPlacement.home ? 3 : 1);
            expect(height, closeTo(width, .0001));
            values.addAll([width, height, opacity, radius, route.fillProgress]);
          }
        }

        await sample(9);
        await t.binding.handlePopRoute();
        await t.pump();
        await sample(7);
        await t.tapAt(route.triggerRect.center);
        await t.pump();
        expect(route.closing, isFalse);
        await sample(35);
        await t.binding.handlePopRoute();
        await t.pump();
        await sample(17);
        await t.pumpAndSettle();
        expect(key(surface), findsNothing);
        return values;
      }

      final reference = await trace(
        'home_utility_menu_button',
        'home_menu_morph_surface',
      );
      home.changeTab(1);
      await t.pumpAndSettle();
      for (final trigger in ['discover_filter', 'discover_values']) {
        final measured = await trace(trigger, 'discovery_dialog');
        for (var i = 0; i < reference.length; i++) {
          expect(
            measured[i],
            closeTo(reference[i], .0001),
            reason: '$trigger sample $i',
          );
        }
      }
    },
  );

  testWidgets('card flight can pop mid-push and re-open', (t) async {
    await mount(t);
    final card = key('home_featured_bahubali');
    await t.tap(card);
    await t.pump();
    await t.pump(const Duration(milliseconds: 112));
    expect(find.byType(StoryDetailScreen), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(card.hitTestable(), findsOneWidget);
    await t.tap(card);
    await t.pumpAndSettle();
    expect(key('story_detail_hero_image'), findsOneWidget);
    expect(
      t.widget<GlassNavCluster>(find.byType(GlassNavCluster)).showIntroHint,
      isFalse,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('reduced motion suppresses flights and destination travel', (
    t,
  ) async {
    final home = await mount(t, reduced: true);
    expect(find.byType(Hero), findsNothing);
    home.changeTab(1);
    await t.pump();
    expect(key('nav_travelling_lens'), findsNothing);
    expect(key('discover_search_field'), findsOneWidget);
    expect(key('home_featured_bahubali'), findsNothing);
  });

  testWidgets('speed changes strain, holds persist and release velocity ages', (
    t,
  ) async {
    final g = GlassGesture(t);
    addTearDown(g.dispose);
    const size = Size(180, 60);
    void pull(int ms) {
      g.reset();
      g.sample(const PointerDownEvent(position: Offset(10, 10)), size);
      g.sample(
        PointerMoveEvent(
          position: const Offset(36, 10),
          timeStamp: Duration(milliseconds: ms),
        ),
        size,
      );
    }

    pull(400);
    final slow = g.strain.dx;
    pull(16);
    final fast = g.strain.dx;
    expect(fast, greaterThan(slow));
    await t.pump(const Duration(seconds: 1));
    expect(g.strain.dx, fast);
    g.release(const PointerUpEvent(timeStamp: Duration(milliseconds: 1016)));
    expect(g.releaseVelocity.distance, lessThan(.01));
    pull(16);
    g.sample(
      const PointerMoveEvent(
        position: Offset(-12, 10),
        timeStamp: Duration(milliseconds: 32),
      ),
      size,
    );
    expect(g.strain.dx, lessThan(0));
    g.release(const PointerUpEvent(timeStamp: Duration(milliseconds: 33)));
    expect(g.releaseVelocity.dx, lessThan(0));
    await t.pumpAndSettle();
    expect(g.strain, Offset.zero);
  });

  testWidgets(
    'constant and noisy pressure stay neutral, useful samples are normalized',
    (t) async {
      final g = GlassGesture(t);
      addTearDown(g.dispose);
      const size = Size(64, 64);
      void sample(double p, int ms) => g.sample(
        PointerMoveEvent(
          position: const Offset(32, 32),
          pressure: p,
          pressureMin: 1,
          pressureMax: 3,
          timeStamp: Duration(milliseconds: ms),
        ),
        size,
      );
      g.sample(
        const PointerDownEvent(
          position: Offset(32, 32),
          pressure: 1,
          pressureMin: 1,
          pressureMax: 3,
        ),
        size,
      );
      sample(1, 10);
      sample(1, 20);
      sample(1.02, 30);
      expect(g.measuredPressure, isNull);
      final soft = g.transform(TouchResponse.glass, 1, .97)[0];
      sample(2.8, 50);
      expect(g.measuredPressure, inExclusiveRange(0, .9));
      expect(g.transform(TouchResponse.glass, 1, .97)[0], lessThan(soft));
      g.reset();
      g.sample(const PointerDownEvent(pressureMin: 1, pressureMax: 1), size);
      expect(g.measuredPressure, isNull);
    },
  );
  testWidgets('push shortens, pull stretches, reader travel stays restrained', (
    t,
  ) async {
    final g = GlassGesture(t);
    addTearDown(g.dispose);
    const size = Size(60, 60);
    g.sample(const PointerDownEvent(position: Offset(4, 30)), size);
    void move(double x, int ms) => g.sample(
      PointerMoveEvent(
        position: Offset(x, 30),
        timeStamp: Duration(milliseconds: ms),
      ),
      size,
    );
    move(24, 100);
    expect(g.transform(TouchResponse.glass, 1, .97)[0], lessThan(.97));
    move(-16, 160);
    final pull = g.transform(TouchResponse.glass, 1, .97);
    expect(pull[0], greaterThan(.97));
    expect(
      pull[12].abs(),
      greaterThan(g.transform(TouchResponse.reader, 1, .97)[12].abs()),
    );
    move(-800, 190);
    expect(g.transform(TouchResponse.glass, 1, .97)[0], lessThan(1.11));
    g.release(const PointerCancelEvent());
    await t.pumpAndSettle();
    expect(g.strain, Offset.zero);
  });
  testWidgets(
    'first Search card contact uses its own origin before fling detection',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.bottomLeft,
            child: SearchLens(
              onTap: () {},
              child: const SizedBox(width: 160, height: 64),
            ),
          ),
        ),
      );
      final finger = await t.startGesture(const Offset(32, 568));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final transform = find
          .descendant(
            of: find.byType(SearchLens),
            matching: find.byType(Transform),
          )
          .first;
      expect(t.widget<Transform>(transform).transform[0], lessThan(1));
      await finger.moveBy(const Offset(0, -60));
      await t.pumpAndSettle();
      expect(t.widget<Transform>(transform).transform[0], 1);
      await finger.cancel();
    },
  );
}
