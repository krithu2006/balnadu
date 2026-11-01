import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  Future<void> showProfile(WidgetTester tester, {double width = 390}) => mount(
    tester,
    GlobalKey(),
    const ProfileTab(),
    dark: false,
    width: width,
    height: 844,
  );

  Future<void> openByText(WidgetTester tester, String label) async {
    final target = find.text(label).first;
    await tester.scrollUntilVisible(
      target,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Rect expectCenteredDialog(WidgetTester tester, double width) {
    final panel = find.byKey(const ValueKey('profile-glass-dialog')).last;
    final rect = tester.getRect(panel);
    expect((rect.center.dx - width / 2).abs(), lessThan(2));
    expect((rect.center.dy - 422).abs(), lessThan(2));
    expect(rect.left, greaterThanOrEqualTo(20));
    expect(rect.right, lessThanOrEqualTo(width - 20));
    expect(rect.top, greaterThan(24));
    expect(rect.bottom, lessThan(820));
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(tester.takeException(), isNull);
    return rect;
  }

  testWidgets('All Badges is centered and its grid scrolls inside the panel', (
    tester,
  ) async {
    await showProfile(tester);
    await tester.scrollUntilVisible(
      find.byTooltip('View All'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();
    final panel = expectCenteredDialog(tester, 390);
    expect(panel.height, greaterThan(400));
    final grid = find.descendant(
      of: find.byKey(const ValueKey('profile-all-badges-content')),
      matching: find.byType(GridView),
    );
    expect(grid, findsOneWidget);
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: grid, matching: find.byType(Scrollable)).first,
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(grid, const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsNothing);
  });

  testWidgets('badge detail and Edit Name are compact centered dialogs', (
    tester,
  ) async {
    await showProfile(tester);
    await tester.scrollUntilVisible(
      find.byTooltip('View All'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();
    await tester.longPress(
      find.byKey(const ValueKey('all_badges_tile_first_story')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('badge_detail_glass')), findsOneWidget);
    expect(expectCenteredDialog(tester, 390).height, lessThan(380));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-edit-name-action')),
    );
    // Revealing from a restored scroll offset schedules viewport layout.
    // Let that frame finish before testing the action's physical hit target.
    await tester.pumpAndSettle();
    final actionBounds = tester.getRect(
      find.byKey(const ValueKey('profile-edit-name-action')),
    );
    final viewport = tester.getRect(
      find.byKey(const ValueKey('profile_scroll_viewport')),
    );
    expect(actionBounds.top, greaterThanOrEqualTo(viewport.top));
    await tester.tap(find.byKey(const ValueKey('profile-edit-name-action')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-edit-name-glass')),
      findsOneWidget,
    );
    expect(expectCenteredDialog(tester, 390).height, lessThan(380));
    await tester.tap(find.text('cancel'.tr));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsNothing);
  });

  testWidgets('Words and History stay compact and centered on a phone', (
    tester,
  ) async {
    await showProfile(tester);
    await openByText(tester, 'words_learned_title'.tr);
    expect(find.byKey(const ValueKey('profile-words-content')), findsOneWidget);
    expect(expectCenteredDialog(tester, 390).height, lessThan(300));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsNothing);

    await openByText(tester, 'profile_history_title'.tr);
    expect(
      find.byKey(const ValueKey('profile-history-content')),
      findsOneWidget,
    );
    expect(expectCenteredDialog(tester, 390).height, lessThan(300));
  });

  testWidgets('All Badges keeps bounded centered geometry on tablet', (
    tester,
  ) async {
    await showProfile(tester, width: 1024);
    await tester.scrollUntilVisible(
      find.byTooltip('View All'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();
    final panel = expectCenteredDialog(tester, 1024);
    expect(panel.width, lessThanOrEqualTo(680));
    expect(panel.height, lessThan(700));
  });

  testWidgets('a long Words collection scrolls inside its centered dialog', (
    tester,
  ) async {
    await showProfile(tester);
    Get.find<ProgressService>().wordsLearned.assignAll(
      List<String>.generate(48, (index) => 'term_$index'),
    );
    await tester.pumpAndSettle();
    await openByText(tester, 'words_learned_title'.tr);
    final scrollable = find.descendant(
      of: find.byKey(const ValueKey('profile-words-scroll')),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(scrollable, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expectCenteredDialog(tester, 390);
  });

  for (final locale in LanguageService.supported) {
    testWidgets(
      '${locale.languageCode} Profile dialogs fit 320x568 at 1.4x text',
      (tester) async {
        await mount(
          tester,
          GlobalKey(),
          const ProfileTab(),
          dark: false,
          width: 320,
          height: 568,
          textScale: 1.4,
          locale: locale,
        );
        await tester.scrollUntilVisible(
          find.byTooltip('view_all'.tr),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byTooltip('view_all'.tr));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('view_all'.tr));
        await tester.pumpAndSettle();
        final badge = tester.getRect(
          find.byKey(const ValueKey('profile-glass-dialog')),
        );
        expect((badge.center.dx - 160).abs(), lessThan(2));
        expect((badge.center.dy - 284).abs(), lessThan(2));
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await openByText(tester, 'words_learned_title'.tr);
        expect(
          find.byKey(const ValueKey('profile-words-content')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await openByText(tester, 'profile_history_title'.tr);
        expect(
          find.byKey(const ValueKey('profile-history-content')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
