import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'color_theme_test.dart' show initialize;
import '../tool/comic_floating_review_test.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
  });

  testWidgets('one title tracks scroll from centered to compact and back', (
    tester,
  ) async {
    final theme = await initialize();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var backTaps = 0;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme.themeData,
        home: Scaffold(
          body: FloatingPageOverlay(
            collapseOnScroll: true,
            header: FloatingPageHeader(
              title: 'Settings',
              titleKey: const ValueKey('collapse_title'),
              backKey: const ValueKey('collapse_back'),
              onBack: () => backTaps++,
            ),
            child: FloatingPageScrollView(
              controller: scroll,
              children: [
                for (var index = 0; index < 24; index++)
                  SizedBox(height: 80, child: Text('Section $index')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Rect titleRect() =>
        tester.getRect(find.byKey(const ValueKey('collapse_title')));
    double titleSize() => tester
        .widget<Text>(find.byKey(const ValueKey('collapse_title')))
        .style!
        .fontSize!;
    final initialBack = tester.getRect(
      find.byKey(const ValueKey('collapse_back')),
    );
    final screenCenter = tester.view.physicalSize.width / 2;
    expect((titleRect().center.dx - screenCenter).abs(), lessThan(1));
    expect(titleRect().top, lessThan(70));
    expect(tester.getTopLeft(find.text('Section 0')).dy, lessThan(130));
    expect(titleSize(), 32);
    expect(find.byKey(const ValueKey('collapse_title')), findsOneWidget);

    scroll.jumpTo(52);
    await tester.pump();
    final middle = titleRect();
    final middleSize = titleSize();
    expect(middle.center.dx, lessThan(screenCenter));
    expect(middle.center.dx, greaterThan(initialBack.right));
    expect(middleSize, inExclusiveRange(22, 32));
    expect(
      tester.getRect(find.byKey(const ValueKey('collapse_back'))),
      initialBack,
    );

    scroll.jumpTo(104);
    await tester.pump();
    final collapsed = titleRect();
    expect(titleSize(), 22);
    expect(collapsed.left, greaterThan(initialBack.right));
    expect(find.byKey(const ValueKey('collapse_title')), findsOneWidget);

    scroll.jumpTo(0);
    await tester.pump();
    expect((titleRect().center.dx - screenCenter).abs(), lessThan(1));
    expect(titleSize(), 32);
    await tester.dragFrom(titleRect().center, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(titleSize(), lessThan(32));
    scroll.jumpTo(0);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('collapse_back')));
    expect(backTaps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restored scroll initializes collapse and title clears action', (
    tester,
  ) async {
    final theme = await initialize();
    final scroll = ScrollController(initialScrollOffset: 104);
    addTearDown(scroll.dispose);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme.themeData,
        home: Scaffold(
          body: FloatingPageOverlay(
            collapseOnScroll: true,
            header: FloatingPageHeader(
              title: 'ಕುಟುಂಬದ ಓದುವ ಪ್ರಗತಿ',
              titleKey: const ValueKey('restored_title'),
              backKey: const ValueKey('restored_back'),
              trailing: const SizedBox(
                key: ValueKey('restored_action'),
                width: 50,
                height: 50,
              ),
            ),
            child: FloatingPageScrollView(
              controller: scroll,
              children: [
                for (var index = 0; index < 24; index++)
                  SizedBox(height: 80, child: Text('Section $index')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = find.byKey(const ValueKey('restored_title'));
    final back = tester.getRect(find.byKey(const ValueKey('restored_back')));
    final action = tester.getRect(
      find.byKey(const ValueKey('restored_action')),
    );
    final titleRect = tester.getRect(title);
    expect(titleRect.left, greaterThan(back.right));
    expect(titleRect.right, lessThan(action.left));
    expect(tester.widget<Text>(title).overflow, TextOverflow.ellipsis);
    expect(find.byType(LiquidNavigationGlass), findsNWidgets(2));
    scroll.jumpTo(52);
    await tester.pump();
    final middleTitle = tester.getRect(title);
    final middleAction = tester.getRect(
      find.byKey(const ValueKey('restored_action')),
    );
    expect(middleTitle.overlaps(middleAction), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion keeps the expanded title stationary', (
    tester,
  ) async {
    final theme = await initialize();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: FloatingPageOverlay(
            collapseOnScroll: true,
            header: const FloatingPageHeader(title: 'Settings'),
            child: FloatingPageScrollView(
              controller: scroll,
              children: [
                for (var index = 0; index < 12; index++)
                  SizedBox(height: 80, child: Text('Section $index')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Settings');
    final initial = tester.getRect(title);
    scroll.jumpTo(120);
    await tester.pump();
    expect(tester.getRect(title), initial);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'raised titles clear fixed actions throughout localized collapse',
    (tester) async {
      final theme = await initialize();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final width in [320.0, 390.0]) {
        tester.view.physicalSize = Size(width, 844);
        for (final scale in [1.0, 1.8, 2.5]) {
          for (final title in [
            'Family reading progress',
            'परिवार की पढ़ने की प्रगति',
            'ಕುಟುಂಬದ ಓದುವ ಪ್ರಗತಿ',
          ]) {
            for (final root in [false, true]) {
              final progress = ValueNotifier(0.0);
              await tester.pumpWidget(
                GetMaterialApp(
                  key: UniqueKey(),
                  theme: theme.themeData,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(scale),
                      padding: const EdgeInsets.only(top: 24, bottom: 16),
                    ),
                    child: child!,
                  ),
                  home: Scaffold(
                    body: SafeArea(
                      child: FloatingPageOverlay(
                        collapseOnScroll: true,
                        header: FloatingPageHeader(
                          title: title,
                          showBack: !root,
                          scrollProgress: progress,
                          titleKey: const ValueKey('sweep_title'),
                          backKey: const ValueKey('sweep_back'),
                          trailingWidth: root ? 160 : 50,
                          trailing: const SizedBox(
                            key: ValueKey('sweep_action'),
                          ),
                        ),
                        child: FloatingPageScrollView(
                          children: const [SizedBox(height: 1500)],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              final text = find.byKey(const ValueKey('sweep_title'));
              final action = find.byKey(const ValueKey('sweep_action'));
              final actionBounds = tester.getRect(action);
              final back = root
                  ? null
                  : tester.getRect(find.byKey(const ValueKey('sweep_back')));
              final initial = tester.getRect(text);
              expect((initial.center.dx - width / 2).abs(), lessThan(1));
              for (final value in [
                .0,
                .04,
                .08,
                .12,
                .18,
                .24,
                .36,
                .5,
                .75,
                1.0,
                .5,
                .0,
              ]) {
                progress.value = value;
                await tester.pump();
                final bounds = tester.getRect(text);
                final reason =
                    '$width dp, $scale scale, root=$root, $title, $value';
                expect(bounds.overlaps(actionBounds), isFalse, reason: reason);
                if (back != null) {
                  expect(bounds.overlaps(back), isFalse, reason: reason);
                  expect(
                    tester.getRect(find.byKey(const ValueKey('sweep_back'))),
                    back,
                  );
                }
                expect(tester.getRect(action), actionBounds);
                expect(text, findsOneWidget);
                if (value == 0) expect(bounds, initial);
                if (value == 1 && root) expect(bounds.left, 18);
                expect(tester.takeException(), isNull, reason: reason);
              }
              await tester.pumpWidget(const SizedBox());
              progress.dispose();
            }
          }
        }
      }
    },
  );
}
