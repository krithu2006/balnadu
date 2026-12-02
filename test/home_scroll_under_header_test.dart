import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/home_scroll_under_header.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import 'color_theme_test.dart' show initialize;

const _underlying = Color(0xFFFF0000);

Finder _key(String value) => find.byKey(ValueKey(value));

ScrollableState _homeScroll(WidgetTester tester) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: _key('home_scroll'),
            matching: find.byType(Scrollable),
          )
          .first,
    );

Future<void> _mountHome(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  double textScale = 1,
  double safeTop = 0,
  bool dark = false,
  bool reducedMotion = false,
  AppColorTheme palette = AppColorTheme.signature,
  Locale locale = LanguageService.english,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final theme = await initialize();
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  theme.setColorTheme(palette);
  Get.find<LanguageService>().currentLocale.value = locale;
  Get.locale = locale;
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: EdgeInsets.only(top: safeTop, bottom: 16),
          viewPadding: EdgeInsets.only(top: safeTop, bottom: 16),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
        ),
        child: child!,
      ),
      home: HomeScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

class _BuildCounter extends StatelessWidget {
  const _BuildCounter({required this.onBuild, required this.child});
  final VoidCallback onBuild;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return child;
  }
}

Future<void> _mountMaterialFixture(
  WidgetTester tester, {
  required GlobalKey boundary,
  required ScrollController controller,
  VoidCallback? onScrollBuild,
  VoidCallback? onHeaderBuild,
  Widget? content,
  PageStorageBucket? bucket,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 240,
            height: 300,
            child: RepaintBoundary(
              key: boundary,
              child: PageStorage(
                bucket: bucket ?? PageStorageBucket(),
                child: HomeScrollUnderHeader(
                  scrollable: _BuildCounter(
                    onBuild: onScrollBuild ?? () {},
                    child: ListView(
                      key: const PageStorageKey('fixture_scroll'),
                      controller: controller,
                      padding: EdgeInsets.zero,
                      children: [
                        content ??
                            const SizedBox(
                              height: 1200,
                              child: ColoredBox(color: _underlying),
                            ),
                      ],
                    ),
                  ),
                  header: Positioned(
                    top: 14,
                    left: 16,
                    child: _BuildCounter(
                      onBuild: onHeaderBuild ?? () {},
                      child: const SizedBox(width: 20, height: 47),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

Future<Color> _pixel(
  WidgetTester tester,
  GlobalKey boundary,
  int x,
  int y,
) async {
  return (await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final offset = (y * image.width + x) * 4;
    final bytes = data!.buffer.asUint8List();
    final color = Color.fromARGB(
      bytes[offset + 3],
      bytes[offset],
      bytes[offset + 1],
      bytes[offset + 2],
    );
    image.dispose();
    return color;
  }))!;
}

void main() {
  tearDown(Get.reset);

  testWidgets(
    'top and scrolled chrome leave artwork visible outside local lenses',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final boundary = GlobalKey();
      await _mountMaterialFixture(
        tester,
        boundary: boundary,
        controller: controller,
      );
      for (final offset in [0.0, 6.0, 12.0, 24.0, 180.0, 12.0, 0.0]) {
        controller.jumpTo(offset);
        await tester.pump();
        for (final y in [0, 30, 63, 76, 89]) {
          expect(await _pixel(tester, boundary, 120, y), _underlying);
        }
      }
    },
  );

  testWidgets(
    'scroll keeps the fixed header and body independent of chrome rebuilds',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      var scrollBuilds = 0;
      var headerBuilds = 0;
      await _mountMaterialFixture(
        tester,
        boundary: GlobalKey(),
        controller: controller,
        onScrollBuild: () => scrollBuilds++,
        onHeaderBuild: () => headerBuilds++,
      );
      final beforeScroll = scrollBuilds;
      final beforeHeader = headerBuilds;
      for (final offset in [3.0, 8.0, 18.0, 180.0, 12.0, 0.0]) {
        controller.jumpTo(offset);
        await tester.pump();
      }
      expect(scrollBuilds, beforeScroll);
      expect(headerBuilds, beforeHeader);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'nested shelf gestures preserve the transparent surrounding header',
    (tester) async {
      final outer = ScrollController();
      final horizontal = ScrollController();
      final vertical = ScrollController();
      addTearDown(outer.dispose);
      addTearDown(horizontal.dispose);
      addTearDown(vertical.dispose);
      final boundary = GlobalKey();
      await _mountMaterialFixture(
        tester,
        boundary: boundary,
        controller: outer,
        content: SizedBox(
          height: 1200,
          child: ColoredBox(
            color: _underlying,
            child: Column(
              children: [
                SizedBox(
                  height: 100,
                  child: SingleChildScrollView(
                    controller: horizontal,
                    scrollDirection: Axis.horizontal,
                    child: const SizedBox(width: 1000, height: 100),
                  ),
                ),
                SizedBox(
                  height: 100,
                  child: ListView(
                    controller: vertical,
                    children: const [SizedBox(height: 1000)],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      horizontal.jumpTo(70);
      vertical.jumpTo(70);
      await tester.pump();
      expect(await _pixel(tester, boundary, 120, 30), _underlying);
      outer.jumpTo(24);
      await tester.pump();
      horizontal.jumpTo(0);
      vertical.jumpTo(0);
      await tester.pump();
      expect(await _pixel(tester, boundary, 120, 30), _underlying);
    },
  );

  testWidgets(
    'initial restored scroll position keeps the surrounding header clear',
    (tester) async {
      final bucket = PageStorageBucket();
      final first = ScrollController();
      final boundary = GlobalKey();
      await _mountMaterialFixture(
        tester,
        boundary: boundary,
        controller: first,
        bucket: bucket,
      );
      first.jumpTo(180);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      first.dispose();
      final restored = ScrollController();
      addTearDown(restored.dispose);
      await _mountMaterialFixture(
        tester,
        boundary: boundary,
        controller: restored,
        bucket: bucket,
        settle: false,
      );
      expect(restored.offset, 180);
      expect(await _pixel(tester, boundary, 120, 30), _underlying);
      expect(tester.takeException(), isNull);
    },
  );

  for (final palette in AppColorTheme.values) {
    for (final dark in [false, true]) {
      for (final locale in LanguageService.supported) {
        testWidgets(
          '${palette.name} ${dark ? "dark" : "light"} ${locale.languageCode} '
          'compact large-text logo and trigger stay fixed while content scrolls',
          (tester) async {
            await _mountHome(
              tester,
              width: 320,
              height: 740,
              safeTop: 24,
              textScale: 2,
              dark: dark,
              palette: palette,
              locale: locale,
            );
            final header = _key('home_brand_header');
            final row = tester.widget<Row>(header);
            expect(row.children.first, isA<IgnorePointer>());
            expect(
              (row.children.first as IgnorePointer).child,
              isA<LiquidNavigationGlass>(),
            );
            expect(row.children[1], isA<Spacer>());
            final logo = find.descendant(
              of: header,
              matching: find.byType(BalnaduWordmark),
            );
            final beforeLogo = tester.getRect(logo);
            final trigger = _key('home_utility_menu_button');
            final beforeTrigger = tester.getRect(trigger);
            final beforeNav = tester.getRect(find.byType(GlassNavCluster));
            expect(beforeLogo.height, 47);
            expect(beforeLogo.width, closeTo(47 * 1942 / 809, .000001));
            expect(beforeLogo.left, 24);
            expect(beforeLogo.top, closeTo(24 + 14.5, .000001));
            expect(beforeTrigger.size, const Size(48, 48));
            final identityLens = find.byKey(const ValueKey('home_brand_lens'));
            expect(
              find.descendant(
                of: identityLens,
                matching: find.byType(BackdropFilter),
              ),
              findsOneWidget,
            );
            _homeScroll(tester).position.jumpTo(360);
            await tester.pump();
            expect(tester.getRect(logo), beforeLogo);
            expect(tester.getRect(trigger), beforeTrigger);
            expect(tester.getRect(find.byType(GlassNavCluster)), beforeNav);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  for (final width in [360.0, 390.0, 768.0, 1440.0]) {
    testWidgets(
      '$width dp pinned header and menu anchor preserve responsive bounds',
      (tester) async {
        await _mountHome(tester, width: width, height: 900, safeTop: 24);
        final header = _key('home_brand_header');
        final before = tester.getRect(header);
        final menuBefore = tester.getRect(_key('home_utility_menu_button'));
        final navigation = width >= 1080
            ? find.byType(NavigationRail)
            : find.byType(GlassNavCluster);
        final navigationBefore = tester.getRect(navigation);
        _homeScroll(tester).position.jumpTo(240);
        await tester.pump();
        expect(tester.getRect(header), before);
        expect(tester.getRect(_key('home_utility_menu_button')), menuBefore);
        expect(tester.getRect(navigation), navigationBefore);
        expect(before.width, lessThanOrEqualTo(900 - 44));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('dragging over the wordmark scrolls the underlying Home body', (
    tester,
  ) async {
    await _mountHome(tester, safeTop: 24);
    final lens = _key('home_brand_lens');
    final menu = tester.getRect(_key('home_utility_menu_button'));
    final viewport = find
        .descendant(of: _key('home_scroll'), matching: find.byType(Viewport))
        .first;
    expect(tester.getTopLeft(viewport).dy, 24);
    expect(
      tester.getTopLeft(find.text('home_choose_journey'.tr)).dy,
      greaterThan(menu.bottom),
    );
    await tester.dragFrom(tester.getCenter(lens), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(_homeScroll(tester).position.pixels, greaterThan(0));
    expect(tester.getRect(_key('home_utility_menu_button')), menu);
    final position = _homeScroll(tester).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final lastCard = _key('home_story_${allStories().last.id}');
    final dock = _key('nav_home_profile_glass');
    expect(lastCard.hitTestable(), findsOneWidget);
    expect(tester.getRect(lastCard).bottom, lessThan(tester.getRect(dock).top));
    expect(tester.getRect(_key('home_utility_menu_button')), menu);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visible story cards retain their spring, taps and real navigation',
    (tester) async {
      await _mountHome(tester);
      final story = _key('home_story_parshvanath');
      await tester.ensureVisible(story);
      await tester.pumpAndSettle();
      final position = _homeScroll(tester).position;
      expect(position.pixels, greaterThan(24));
      final feedback = find
          .ancestor(of: story, matching: find.byType(SpringPressFeedback))
          .first;
      final transform = find
          .descendant(of: feedback, matching: find.byType(Transform))
          .first;
      final bounds = tester.getRect(story);
      final press = await tester.startGesture(tester.getCenter(story));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.widget<Transform>(transform).transform.storage[0],
        inExclusiveRange(.97, 1),
      );
      await press.up();
      await tester.pumpAndSettle();
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      expect(
        tester
            .widget<BahubaliDetailScreen>(find.byType(BahubaliDetailScreen))
            .storyOverride!
            .id,
        'parshvanath',
      );
      Get.back();
      await tester.pumpAndSettle();
      expect(tester.getRect(story), bounds);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home Profile navigation restores scrolling and pinned-header geometry',
    (tester) async {
      await _mountHome(tester);
      final headerBefore = tester.getRect(_key('home_brand_header'));
      _homeScroll(tester).position.jumpTo(180);
      await tester.pump();
      Get.find<HomeController>().changeTab(2);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileTab), findsOneWidget);
      Get.find<HomeController>().changeTab(0);
      await tester.pumpAndSettle();
      expect(_homeScroll(tester).position.pixels, 180);
      expect(tester.getRect(_key('home_brand_header')), headerBefore);
      expect(tester.takeException(), isNull);
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'menu while scrolled keeps exact trigger and native modal behavior '
      '(reduced motion $reduced)',
      (tester) async {
        await _mountHome(tester, safeTop: 24, reducedMotion: reduced);
        final trigger = _key('home_utility_menu_button');
        final before = tester.getRect(trigger);
        final position = _homeScroll(tester).position;
        position.jumpTo(400);
        await tester.pump();
        expect(tester.getRect(trigger), before);
        await tester.tap(trigger);
        await tester.pump();
        final route =
            ModalRoute.of(tester.element(_key('home_menu_morph_surface')))!
                as HomeUtilityMenuRoute<dynamic>;
        expect(route.triggerRect, before);
        await tester.pumpAndSettle();
        await tester.dragFrom(const Offset(5, 500), const Offset(0, -150));
        await tester.pumpAndSettle();
        // The native modal barrier never lets a drag scroll the underlying Home.
        expect(position.pixels, 400);
        if (_key('home_utility_menu').evaluate().isNotEmpty) {
          await tester.tap(_key('home_menu_close'));
          await tester.pumpAndSettle();
        }
        expect(_key('home_utility_menu'), findsNothing);
        expect(tester.getRect(trigger), before);
        position.jumpTo(0);
        await tester.pump();
        expect(tester.getRect(_key('home_brand_header')).top, 24 + 14);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'fast/reverse drags keep existing scroll physics and no late paint work',
    (tester) async {
      await _mountHome(tester);
      final scrollable = _homeScroll(tester);
      final physics = scrollable.position.physics;
      final header = tester.getRect(_key('home_brand_header'));
      await tester.fling(_key('home_scroll'), const Offset(0, -500), 1800);
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(24));
      expect(scrollable.position.physics, same(physics));
      expect(tester.getRect(_key('home_brand_header')), header);
      await tester.fling(_key('home_scroll'), const Offset(0, 1000), 2200);
      await tester.pumpAndSettle();
      scrollable.position.jumpTo(0);
      await tester.pump();
      expect(scrollable.position.pixels, 0);
      expect(tester.getRect(_key('home_brand_header')), header);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    },
  );
}
