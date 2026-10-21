import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import 'color_theme_test.dart' show initialize;
import 'reader_page_wheel_readers_test.dart' show settleReader;

void main() {
  tearDown(Get.reset);
  Future<ReaderController> mount(
    WidgetTester tester, {
    String locale = 'en',
    int page = 3,
    bool reduced = false,
    ReaderStyle style = ReaderStyle.verticalFlow,
  }) async {
    final theme = await initialize();
    Get.locale = Locale(locale);
    Get.find<LanguageService>().currentLocale.value = Locale(locale);
    Get.find<SettingsService>().setReaderStyle(style);
    Get.find<SettingsService>().setTextSize(ReaderTextSize.large);
    Get.find<ProgressService>().saveReaderPosition('bahubali', page);
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: Locale(locale),
        theme: theme.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: StoryReaderScreen(),
      ),
    );
    await settleReader(tester);
    return Get.find<ReaderController>();
  }

  Finder prose(int page) => find.descendant(
    of: find.byKey(ValueKey('living_story_scroll_surface_$page')),
    matching: find.byType(SingleChildScrollView),
  );
  PageController pages(WidgetTester tester) => tester
      .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
      .controller;

  for (final locale in ['en', 'kn', 'hi']) {
    for (final direction in [-1, 1]) {
      testWidgets(
        '$locale prose edge hands off continuously, direction $direction',
        (tester) async {
          final controller = await mount(tester, locale: locale);
          final inner = tester
              .widget<SingleChildScrollView>(prose(3))
              .controller!;
          expect(inner.position.maxScrollExtent, greaterThan(0));
          inner.jumpTo(direction > 0 ? inner.position.maxScrollExtent : 0);
          await tester.pump();
          final view = find.byType(VerticalFlowView);
          final height = tester.getSize(view).height;
          final finger = await tester.startGesture(tester.getCenter(prose(3)));
          await finger.moveBy(Offset(0, -25.0 * direction));
          await tester.pump();
          for (final fraction in [.25, .5, .75, .5, .25, .8]) {
            final target = 3 + direction * fraction;
            for (var i = 0; i < 2; i++) {
              await finger.moveBy(
                Offset(0, -(target - pages(tester).page!) * height),
              );
              await tester.pump(const Duration(milliseconds: 30));
            }
            expect(pages(tester).page, closeTo(target, .001));
            expect(controller.currentPage.value, 3);
            expect(
              find.byKey(const ValueKey('living_story_scroll_edge')),
              findsOneWidget,
            );
            Rect sheet(int page) => tester.getRect(
              find
                  .descendant(
                    of: find.byKey(ValueKey('vertical_flow_scale_$page')),
                    matching: find.byType(RepaintBoundary),
                  )
                  .first,
            );
            expect(
              sheet(3).intersect(sheet(3 + direction)).height,
              greaterThan(10),
            );
          }
          await finger.up();
          await settleReader(tester);
          expect(controller.currentPage.value, 3 + direction);
          expect(pages(tester).page, 3.0 + direction);
          expect(
            find.byKey(const ValueKey('living_story_scroll_edge')),
            findsNothing,
          );
          final scale = tester.widget<Transform>(
            find.byKey(ValueKey('vertical_flow_scale_${3 + direction}')),
          );
          expect(scale.transform.entry(0, 0), 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'ordinary prose movement and narration scrolling do not turn pages',
    (tester) async {
      final controller = await mount(tester);
      final inner = tester.widget<SingleChildScrollView>(prose(3)).controller!;
      final finger = await tester.startGesture(tester.getCenter(prose(3)));
      await finger.moveBy(const Offset(0, -25));
      await tester.pump();
      await finger.moveBy(const Offset(0, -35));
      await tester.pump();
      expect(inner.offset, greaterThan(0));
      expect(pages(tester).page, 3);
      expect(
        find.byKey(const ValueKey('living_story_scroll_edge')),
        findsNothing,
      );
      await finger.up();
      await settleReader(tester);
      final follow = inner.animateTo(
        inner.position.maxScrollExtent,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOut,
      );
      await settleReader(tester);
      await follow;
      expect(controller.currentPage.value, 3);
      expect(pages(tester).page, 3);
    },
  );
  testWidgets('wheel jump cancels a prose handoff without a late commit', (
    tester,
  ) async {
    final controller = await mount(tester);
    final inner = tester.widget<SingleChildScrollView>(prose(3)).controller!;
    inner.jumpTo(inner.position.maxScrollExtent);
    await tester.pump();
    final finger = await tester.startGesture(tester.getCenter(prose(3)));
    await finger.moveBy(const Offset(0, -25));
    await tester.pump();
    await finger.moveBy(const Offset(0, -160));
    await tester.pump();
    expect(pages(tester).page, greaterThan(3));
    controller.jumpToPage(17);
    await tester.pump();
    await finger.moveBy(const Offset(0, -80));
    await finger.up();
    await settleReader(tester);
    expect(controller.currentPage.value, 17);
    expect(pages(tester).page, 17);
    expect(Get.find<ProgressService>().readerPosition('bahubali'), 17);
    expect(tester.takeException(), isNull);
  });
  testWidgets('reduced motion keeps calm geometry during prose handoff', (
    tester,
  ) async {
    await mount(tester, reduced: true);
    final finger = await tester.startGesture(tester.getCenter(prose(3)));
    await finger.moveBy(const Offset(0, 25));
    await tester.pump();
    await finger.moveBy(const Offset(0, 150));
    await tester.pump();
    expect(pages(tester).page, lessThan(3));
    expect(
      tester
          .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
          .layered,
      isFalse,
    );
    expect(
      find.byKey(const ValueKey('living_story_scroll_edge')),
      findsNothing,
    );
    await finger.cancel();
    await settleReader(tester);
  });
  testWidgets('Page Curl retains the ordinary prose controller path', (
    tester,
  ) async {
    await mount(tester, style: ReaderStyle.pageFlip);
    expect(find.byType(VerticalFlowView), findsNothing);
    expect(find.byType(PageFlipView), findsOneWidget);
    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView).first,
    );
    expect(scroll.physics, isNull);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(SingleChildScrollView).first),
    );
    await finger.moveBy(const Offset(0, -100));
    await tester.pump();
    await finger.up();
    await settleReader(tester);
    expect(Get.find<ReaderController>().currentPage.value, 3);
    expect(tester.takeException(), isNull);
  });
}
