import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

Future<void> _checkScrollPositions(
  WidgetTester tester, {
  required Finder scrollView,
  required Finder header,
  required Finder viewport,
  required List<Finder> controls,
}) async {
  final scroll = tester.state<ScrollableState>(
    find.descendant(of: scrollView, matching: find.byType(Scrollable)).first,
  );
  final baseline = [for (final control in controls) tester.getRect(control)];
  final headerBounds = tester.getRect(header);
  expect(
    tester.getRect(viewport).top,
    greaterThanOrEqualTo(headerBounds.bottom),
  );
  expect(tester.widget<ClipRect>(viewport).clipBehavior, Clip.hardEdge);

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
    (412.0, LanguageService.english, 1.0),
    (430.0, LanguageService.hindi, 2.0),
    (600.0, LanguageService.kannada, 1.5),
    (800.0, LanguageService.english, 1.7),
    (1024.0, LanguageService.kannada, 2.0),
  ];
  for (final (width, locale, scale) in cases) {
    for (final dark in [false, true]) {
      testWidgets('Search and Profile headers stay fixed at ${width.toInt()} '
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
        final titleBounds = tester.getRect(title);
        final headerBounds = tester.getRect(header);
        expect(titleBounds.center.dx, closeTo(width / 2, .1));
        expect(titleBounds.left, greaterThanOrEqualTo(headerBounds.left + 104));
        expect(titleBounds.right, lessThanOrEqualTo(headerBounds.right - 104));
        final titleSemantics = find.ancestor(
          of: title,
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.header == true,
          ),
        );
        expect(titleSemantics, findsOneWidget);
        await _checkScrollPositions(
          tester,
          scrollView: find.byKey(const ValueKey('profile_main_scroll')),
          header: header,
          viewport: find.byKey(const ValueKey('profile_scroll_viewport')),
          controls: [
            title,
            find.byTooltip('profile_switch_title'.tr),
            find.byTooltip('parent_zone'.tr),
            find.byTooltip('settings_title'.tr),
          ],
        );
      });
    }
  }

  testWidgets('Profile switch action remains usable after maximum scrolling', (
    tester,
  ) async {
    await mount(tester, GlobalKey(), const ProfileTab(), dark: false);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('profile_switch_title'.tr));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile_switcher_glass')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
