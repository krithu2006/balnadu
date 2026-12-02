import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

/// Drives [GlassNavCluster] directly rather than through the whole app: it
/// takes its labels as plain strings, so none of this needs LanguageService
/// (whose `init()` trips a pre-existing, unrelated `'inTest'` assertion under
/// the test binding — see take_a_break_fix_test.dart for the same detour).
///
/// Deliberately no golden files: the repo has no golden infrastructure, and
/// glass here is blur plus translucency plus a font-dependent label, which
/// makes byte-exact images differ across platforms for reasons that have
/// nothing to do with this control. What actually needs guarding is where the
/// thumb *is* — that is asserted directly below.
Widget _harness({
  required int selectedIndex,
  required ValueChanged<int> onSelected,
  required AppPalette palette,
}) {
  // The widgets read colours through AppColors, which is a static — it has to
  // agree with the ThemeData or the glass would be painted for the wrong mode.
  AppColors.palette = palette;
  return MaterialApp(
    theme: AppTheme.forLocale(const Locale('en', 'US'), palette),
    home: Scaffold(
      backgroundColor: palette.cream,
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: ListView(
              padding: const EdgeInsets.only(
                bottom: kGlassNavContentUnderlapPadding,
              ),
              children: [
                for (var index = 0; index < 12; index++)
                  Container(
                    height: 96,
                    color: index.isEven ? palette.goldTint : palette.creamWarm,
                    alignment: Alignment.center,
                    child: Text('Scrolling card $index'),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassNavCluster(
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelected,
              homeLabel: 'Home',
              searchLabel: 'Search',
              profileLabel: 'Profile',
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  tearDown(() => AppColors.palette = AppPalette.light);

  testWidgets(
    'Android dock clears gestures without adding to SafeArea padding',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.systemGestureInsets = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetSystemGestureInsets);
      addTearDown(tester.view.resetPadding);
      final glass = find.byKey(const ValueKey('nav_home_profile_glass'));

      Future<double> dockBottom(TargetPlatform platform) async {
        debugDefaultTargetPlatformOverride = platform;
        await tester.pumpWidget(
          _harness(
            selectedIndex: 0,
            onSelected: (_) {},
            palette: AppPalette.light,
          ),
        );
        await tester.pumpAndSettle();
        return tester.getBottomLeft(glass).dy;
      }

      try {
        expect(await dockBottom(TargetPlatform.iOS), 844 - GlassNavCluster.gap);
        expect(
          await dockBottom(TargetPlatform.android),
          844 - GlassNavCluster.gap - 24,
        );
        tester.view.padding = const FakeViewPadding(bottom: 36);
        expect(
          await dockBottom(TargetPlatform.android),
          844 - GlassNavCluster.gap - 36,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('taps route to the right tab from every zone', (tester) async {
    final taps = <int>[];
    var index = 0;

    await tester.pumpWidget(
      _harness(
        selectedIndex: index,
        onSelected: taps.add,
        palette: AppPalette.light,
      ),
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(taps, [2]);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(taps, [2, 0]);

    // Search is a separate control; verify it can be found the
    // way a screen reader would find it rather than by text.
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    expect(taps, [2, 0, 1]);

    // Tapping the already-active half must still fire: Profile's
    // double-tap-to-quick-switch depends on the second tap arriving.
    index = 2;
    await tester.pumpWidget(
      _harness(
        selectedIndex: index,
        onSelected: taps.add,
        palette: AppPalette.light,
      ),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(taps, [2, 0, 1, 2]);
  });

  testWidgets('the thumb slides across instead of jumping', (tester) async {
    await tester.pumpWidget(
      _harness(selectedIndex: 0, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pumpAndSettle();
    final homeX = tester.getTopLeft(find.byKey(navToggleThumbKey)).dx;
    final restingWidth = tester.getSize(find.byKey(navToggleThumbKey)).width;

    // Rebuild as if the tap had switched the tab, then watch it travel.
    await tester.pumpWidget(
      _harness(selectedIndex: 2, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midX = tester.getTopLeft(find.byKey(navToggleThumbKey)).dx;
    expect(
      tester.getSize(find.byKey(navToggleThumbKey)).width,
      greaterThan(restingWidth),
    );

    await tester.pumpAndSettle();
    final profileX = tester.getTopLeft(find.byKey(navToggleThumbKey)).dx;

    expect(profileX, greaterThan(homeX), reason: 'ends on the Profile half');
    expect(
      midX,
      greaterThan(homeX),
      reason: 'has already left Home mid-flight',
    );
    expect(
      midX,
      lessThan(profileX),
      reason: 'is still in transit, not snapped to the end',
    );

    // And back again, so the slide is not one-way.
    await tester.pumpWidget(
      _harness(selectedIndex: 0, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final backX = tester.getTopLeft(find.byKey(navToggleThumbKey)).dx;
    expect(backX, lessThan(profileX));

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(navToggleThumbKey)).dx, homeX);
  });

  testWidgets('the stretching lens stays inside the shared capsule', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(selectedIndex: 0, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pumpAndSettle();
    final pill = tester.getRect(
      find.byKey(const ValueKey('nav_home_profile_glass')),
    );

    await tester.pumpWidget(
      _harness(selectedIndex: 2, onSelected: (_) {}, palette: AppPalette.light),
    );
    // Step through the stretch and settle, checking the actual capsule bounds.
    for (var elapsed = 0; elapsed <= 360; elapsed += 20) {
      await tester.pump(const Duration(milliseconds: 20));
      final thumb = tester.getRect(find.byKey(navToggleThumbKey));
      expect(thumb.left, greaterThanOrEqualTo(pill.left));
      expect(
        thumb.right,
        lessThanOrEqualTo(pill.right),
        reason: 'overshoot escaped the pill at ${elapsed}ms',
      );
    }
  });

  testWidgets('both themes render without overflow or exceptions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final palette in [
      AppPalette.light,
      AppPalette.dark,
      AppColorTheme.peacock.palette(false),
      AppColorTheme.peacock.palette(true),
    ]) {
      for (final index in [0, 1, 2]) {
        await tester.pumpWidget(
          _harness(selectedIndex: index, onSelected: (_) {}, palette: palette),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'Home/Profile share a capsule; Search remains separate in every state',
    (tester) async {
      for (final index in [0, 2, 1]) {
        await tester.pumpWidget(
          _harness(
            selectedIndex: index,
            onSelected: (_) {},
            palette: AppPalette.light,
          ),
        );
        await tester.pumpAndSettle();
        final group = find.byKey(const ValueKey('nav_home_profile_glass'));
        final search = find.byKey(const ValueKey('nav_search_glass'));
        expect(
          find.descendant(of: group, matching: find.bySemanticsLabel('Home')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: group,
            matching: find.bySemanticsLabel('Profile'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: group, matching: find.bySemanticsLabel('Search')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: search,
            matching: find.bySemanticsLabel('Search'),
          ),
          findsOneWidget,
        );
        final searchRect = tester.getRect(search);
        expect(searchRect.width, searchRect.height);
        expect(searchRect.left - tester.getRect(group).right, 12);
        final label = ['Home', 'Search', 'Profile'][index];
        if (index == 1) {
          expect(find.byKey(navToggleThumbKey), findsNothing);
        } else {
          final selected = tester.getRect(find.bySemanticsLabel(label));
          final thumb = tester.getRect(find.byKey(navToggleThumbKey));
          expect(thumb.center.dx, closeTo(selected.center.dx, .01));
          expect(thumb.width, closeTo(selected.width, .01));
        }
        for (final name in ['Home', 'Search', 'Profile']) {
          expect(
            tester
                .widget<Semantics>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.label == name &&
                        widget.properties.button == true,
                  ),
                )
                .properties
                .selected,
            name == label,
          );
        }
      }
    },
  );

  testWidgets('reduced motion settles immediately without lens stretching', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      _harness(selectedIndex: 0, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pumpWidget(
      _harness(selectedIndex: 2, onSelected: (_) {}, palette: AppPalette.light),
    );
    await tester.pump();
    final target = tester.getRect(find.bySemanticsLabel('Profile'));
    final lens = tester.getRect(find.byKey(navToggleThumbKey));
    expect(lens.center.dx, closeTo(target.center.dx, .01));
    expect(lens.width, target.width);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'shared nav uses translucent backdrop blur over scrolling content',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final viewport in [
        for (final width in [320.0, 360.0, 390.0, 430.0, 900.0])
          Size(width, 1100),
      ]) {
        tester.view.physicalSize = viewport;
        for (final palette in [
          AppPalette.light,
          AppPalette.dark,
          AppColorTheme.peacock.palette(false),
          AppColorTheme.peacock.palette(true),
        ]) {
          await tester.pumpWidget(
            _harness(selectedIndex: 0, onSelected: (_) {}, palette: palette),
          );
          await tester.pumpAndSettle();

          final glass = tester.widgetList<GlassSurface>(
            find.descendant(
              of: find.byType(GlassNavCluster),
              matching: find.byType(GlassSurface),
            ),
          );
          expect(glass, hasLength(2));
          for (final pane in glass) {
            expect(pane.blurSigma, GlassNavCluster.frostedBlur);
            expect(
              pane.fill!.a,
              closeTo(palette.brightness == Brightness.dark ? .22 : .14, .01),
            );
          }
          expect(
            find.descendant(
              of: find.byType(GlassNavCluster),
              matching: find.byType(BackdropFilter),
            ),
            findsNWidgets(2),
          );

          final nav = tester.getRect(find.byType(GlassNavCluster));
          await tester.drag(find.byType(ListView), const Offset(0, -1600));
          await tester.pumpAndSettle();
          final settledCard = tester.getRect(find.text('Scrolling card 11'));
          // At the absolute end, the shared tail reveals the complete card
          // above the controls instead of leaving it permanently hidden.
          expect(settledCard.bottom, lessThanOrEqualTo(nav.top - 20));

          // Move slightly back from the end: that same card is now beneath
          // the frosted nav, demonstrating real underlap while scrolling.
          final scrollable = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          final revealDelta = nav.top + 20 - settledCard.bottom;
          scrollable.position.jumpTo(
            (scrollable.position.maxScrollExtent - revealDelta)
                .clamp(0.0, scrollable.position.maxScrollExtent)
                .toDouble(),
          );
          await tester.pump();
          final underlappingCard = tester.getRect(
            find.text('Scrolling card 11'),
          );
          expect(underlappingCard.bottom, greaterThan(nav.top));
          expect(underlappingCard.top, lessThan(nav.bottom));
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'shared floating light glass caps dense fills without changing cards or dark glass',
    (tester) async {
      for (final dark in [false, true]) {
        AppColors.palette = dark ? AppPalette.dark : AppPalette.light;
        for (final blur in [0.0, 16.0, 20.0]) {
          final authored = AppColors.creamCard.withValues(alpha: .96);
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? ThemeData.dark() : ThemeData.light(),
              home: Center(
                child: GlassSurface(
                  fill: authored,
                  blurSigma: blur,
                  child: const SizedBox(width: 100, height: 80),
                ),
              ),
            ),
          );
          final colors = tester
              .widgetList<DecoratedBox>(
                find.descendant(
                  of: find.byType(GlassSurface),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .map((box) => box.decoration)
              .whereType<BoxDecoration>()
              .map((decoration) => decoration.color)
              .whereType<Color>();
          expect(colors.single.a, closeTo(!dark && blur > 0 ? .38 : .96, .01));
          expect(
            find.byType(BackdropFilter),
            blur > 0 ? findsOneWidget : findsNothing,
          );
        }
      }
    },
  );
}
