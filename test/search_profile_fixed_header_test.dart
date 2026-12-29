import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

Future<void> _checkScrollPositions(
  WidgetTester tester, {
  required Finder scrollView,
  required Finder header,
  required Finder viewport,
  required List<Finder> controls,
  bool underlaps = false,
}) async {
  final scroll = tester.state<ScrollableState>(
    find.descendant(of: scrollView, matching: find.byType(Scrollable)).first,
  );
  final baseline = [for (final control in controls) tester.getRect(control)];
  final headerBounds = tester.getRect(header);
  if (underlaps) {
    expect(tester.getRect(viewport).top, lessThan(headerBounds.top));
    final overview = find.byType(ProfileOverview);
    expect(tester.getRect(overview).top, greaterThan(headerBounds.bottom));
    scroll.position.jumpTo(50);
    await tester.pump();
    expect(tester.getRect(overview).overlaps(headerBounds), isTrue);
  } else {
    expect(tester.getRect(viewport).top, lessThanOrEqualTo(headerBounds.top));
    expect(tester.widget<ClipRect>(viewport).clipBehavior, Clip.hardEdge);
    final field = find.byKey(const ValueKey('discover_search_field'));
    expect(tester.getRect(field).top, greaterThan(headerBounds.bottom));
    scroll.position.jumpTo(50);
    await tester.pump();
    expect(tester.getRect(field).overlaps(headerBounds), isFalse);
  }

  final maximum = scroll.position.maxScrollExtent;
  for (final offset in [
    0.0,
    50.0,
    150.0,
    maximum / 2,
    math.max(0.0, maximum - 50),
    maximum,
    0.0,
  ]) {
    scroll.position.jumpTo(offset.clamp(0.0, maximum));
    await tester.pump();
    for (var index = 0; index < controls.length; index++) {
      expect(
        tester.getRect(controls[index]),
        baseline[index],
        reason: 'Header bounds moved at scroll offset $offset of $maximum',
      );
    }
    expect(tester.getRect(header), headerBounds);
    expect(tester.takeException(), isNull);
  }
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  const cases = [
    (320.0, LanguageService.english, 1.7),
    (360.0, LanguageService.hindi, 1.5),
    (390.0, LanguageService.kannada, 1.5),
    (390.0, LanguageService.hindi, 1.0),
    (412.0, LanguageService.english, 1.0),
    (430.0, LanguageService.hindi, 2.0),
    (600.0, LanguageService.kannada, 1.3),
    (800.0, LanguageService.english, 1.7),
    (1024.0, LanguageService.kannada, 2.0),
    (1440.0, LanguageService.english, 1.0),
  ];
  for (final (width, locale, scale) in cases) {
    for (final dark in [false, true]) {
      testWidgets('Search and Profile headers stay pinned at ${width.toInt()} '
          '${locale.languageCode} scale$scale ${dark ? 'dark' : 'light'}', (
        tester,
      ) async {
        await mount(
          tester,
          GlobalKey(),
          const SearchTab(),
          dark: dark,
          width: width,
          height: 700,
          locale: locale,
          textScale: scale,
        );
        await _checkScrollPositions(
          tester,
          scrollView: find.byKey(const ValueKey('discover_scroll_view')),
          header: find.byKey(const ValueKey('discover_fixed_header')),
          viewport: find.byKey(const ValueKey('discover_scroll_viewport')),
          controls: [
            find.byKey(const ValueKey('discover_search_field')),
            find.byKey(const ValueKey('discover_filter')),
            find.byKey(const ValueKey('discover_wordmark')),
            find.byKey(const ValueKey('discover_language_selector')),
          ],
        );
        // Search remains an independent retained controller/focus owner.
        final controller = Get.find<SearchTabController>();
        controller.textController.text = 'peace';
        controller.query.value = 'peace';
        await tester.pump();
        expect(controller.query.value, 'peace');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        tester.view.padding = const FakeViewPadding(top: 28);
        addTearDown(tester.view.resetPadding);
        await mount(
          tester,
          GlobalKey(),
          const ProfileTab(),
          dark: dark,
          width: width,
          height: 700,
          locale: locale,
          textScale: scale,
        );
        final title = find.byKey(const ValueKey('profile_header_title'));
        final header = find.byKey(const ValueKey('profile_compact_header'));
        expect(tester.getTopLeft(header).dy, greaterThanOrEqualTo(28));
        final titleBounds = tester.getRect(title);
        final headerBounds = tester.getRect(header);
        final dock = find.byKey(const ValueKey('profile_action_dock'));
        expect(
          find.descendant(of: dock, matching: find.byType(Text)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: dock,
            matching: find.byIcon(Icons.shield_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dock,
            matching: find.byIcon(Icons.person_rounded),
          ),
          findsOneWidget,
        );
        final dockBounds = tester.getRect(dock);
        expect(titleBounds.left, closeTo(headerBounds.left, .1));
        expect(dockBounds.right, closeTo(headerBounds.right, .1));
        expect(tester.widget<GlassSurface>(dock).blurSigma, greaterThan(0));
        expect(titleBounds.center.dy, closeTo(dockBounds.center.dy, .1));
        final profile = find.byType(ProfileTab);
        for (final subtitle in [
          'Your reading journey',
          'आपकी पढ़ने की यात्रा',
          'ನಿಮ್ಮ ಓದಿನ ಪಯಣ',
        ]) {
          expect(
            find.descendant(of: profile, matching: find.text(subtitle)),
            findsNothing,
          );
        }
        final viewport = find.byKey(const ValueKey('profile_scroll_viewport'));
        expect(
          find.ancestor(of: header, matching: find.byType(PinnedHeaderSliver)),
          findsOneWidget,
        );
        final glass = tester.widget<GlassSurface>(dock);
        // Profile has its own clear header treatment since acf1899.
        expect(glass.fill, AppColors.creamCard.withValues(alpha: .055));
        expect(glass.fill!.a, lessThan(.3));
        expect(
          find.descendant(of: dock, matching: find.byType(SpringPressFeedback)),
          findsNWidgets(3),
        );
        expect(
          find.descendant(
            of: header,
            matching: find.byType(RoundGlassBackButton),
          ),
          findsNothing,
        );
        final titleSemantics = find.ancestor(
          of: title,
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.header == true,
          ),
        );
        expect(titleSemantics, findsOneWidget);
        final labels = [
          'profile_switch_title'.tr,
          'profile_parent_control'.tr,
          'settings_title'.tr,
        ];
        final controls = labels.map(find.byTooltip).toList();
        final semantics = tester.ensureSemantics();
        try {
          for (final label in labels) {
            expect(
              tester
                  .getSemantics(find.byTooltip(label))
                  .getSemanticsData()
                  .tooltip,
              label,
            );
          }
        } finally {
          semantics.dispose();
        }
        final background = Theme.of(
          tester.element(header),
        ).scaffoldBackgroundColor.computeLuminance();
        final foreground = tester
            .widget<Text>(title)
            .style!
            .color!
            .computeLuminance();
        final contrast =
            (math.max(background, foreground) + .05) /
            (math.min(background, foreground) + .05);
        expect(contrast, greaterThanOrEqualTo(4.5));
        expect(
          tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
          isFalse,
        );
        final actionBounds = [
          for (final action in controls) tester.getRect(action),
        ];
        expect(
          actionBounds.map((bounds) => bounds.width).toSet(),
          hasLength(1),
        );
        final scrollView = find.byKey(const ValueKey('profile_main_scroll'));
        expect(
          tester
              .widget<SliverPadding>(
                find
                    .descendant(
                      of: scrollView,
                      matching: find.byType(SliverPadding),
                    )
                    .first,
              )
              .padding,
          const EdgeInsets.fromLTRB(16, 0, 16, kGlassNavContentUnderlapPadding),
        );
        expect(dockBounds.left, greaterThan(titleBounds.right));
        expect(
          actionBounds[1].left,
          greaterThanOrEqualTo(actionBounds[0].right),
        );
        expect(
          find.descendant(of: dock, matching: find.byType(VerticalDivider)),
          findsNWidgets(2),
        );
        expect(
          actionBounds[2].left,
          greaterThanOrEqualTo(actionBounds[1].right),
        );
        for (final bounds in actionBounds) {
          expect(dockBounds.contains(bounds.center), isTrue);
          expect(bounds.width, greaterThanOrEqualTo(48));
          expect(bounds.height, greaterThanOrEqualTo(48));
          expect(bounds.overlaps(titleBounds), isFalse);
        }
        await _checkScrollPositions(
          tester,
          scrollView: scrollView,
          header: header,
          viewport: viewport,
          controls: [title, dock, ...controls],
          underlaps: true,
        );
      });
    }
  }

  testWidgets(
    'Profile chrome is stationary during drags, flings and overscroll',
    (tester) async {
      await mount(
        tester,
        GlobalKey(),
        const ProfileTab(),
        dark: false,
        height: 700,
      );
      final profiles = Get.find<ProfileService>();
      final originalProfile = profiles.activeProfileId.value;
      final second = await profiles.createProfile(
        name: 'Second Reader',
        avatarId: 'lion',
      );
      await profiles.switchProfile(originalProfile);
      await tester.pumpAndSettle();
      final viewport = find.byKey(const ValueKey('profile_scroll_viewport'));
      final scroll = tester.state<ScrollableState>(
        find.descendant(of: viewport, matching: find.byType(Scrollable)).first,
      );
      final fixed = [
        find.byKey(const ValueKey('profile_header_title')),
        find.byKey(const ValueKey('profile_action_dock')),
        find.byTooltip('profile_switch_title'.tr),
        find.byTooltip('profile_parent_control'.tr),
        find.byTooltip('settings_title'.tr),
      ];
      final baseline = fixed.map(tester.getRect).toList();
      void expectFixed() =>
          expect(fixed.map(tester.getRect), orderedEquals(baseline));

      final drag = await tester.startGesture(tester.getCenter(viewport));
      for (var step = 0; step < 12; step++) {
        await drag.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 20));
        expectFixed();
      }
      await drag.up();
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));

      for (final dy in [-300.0, 360.0, 360.0]) {
        await tester.fling(viewport, Offset(0, dy), 2400);
        for (var frame = 0; frame < 12; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expectFixed();
        }
        await tester.pumpAndSettle();
        expectFixed();
      }
      expect(scroll.position.pixels, 0);
      await tester.tap(fixed[2]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second Reader'));
      await tester.pumpAndSettle();
      expect(profiles.activeProfileId.value, second!.id);
      expectFixed();

      final theme = Get.find<AppThemeService>();
      theme.setMode(AppThemeMode.dark);
      Get.changeTheme(theme.themeData);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(fixed.first)).brightness,
        Brightness.light,
      );
      expectFixed();

      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(fixed.first).dx, baseline.first.left);
      expect(tester.getTopRight(fixed[1]).dx, 304);
      final resizedBounds = fixed.map(tester.getRect).toList();
      await tester.drag(viewport, const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(fixed.map(tester.getRect), orderedEquals(resizedBounds));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Profile header actions open their routes after maximum scrolling',
    (tester) async {
      await mount(tester, GlobalKey(), const ProfileTab(), dark: false);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('profile_switch_title'.tr));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile_switcher_glass')),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.byType(ProfileTab))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('profile_parent_control'.tr));
      await tester.pumpAndSettle();
      expect(find.byType(FamilyDashboardScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(FamilyDashboardScreen))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('settings_title'.tr));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
