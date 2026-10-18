import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/glossary_text.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/story_image.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  testWidgets(
    'glass selector is compact, themed, localized, and persists both choices',
    (tester) async {
      final theme = await initialize();
      final settings = Get.find<SettingsService>();
      for (final size in [const Size(320, 740), const Size(800, 1000)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            await tester.pumpWidget(
              GetMaterialApp(
                translations: AppTranslations(),
                locale: locale,
                theme: theme.themeData,
                home: SettingsScreen(
                  key: ValueKey(
                    '${size.width}-${mode.name}-${locale.languageCode}',
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              (tester
                          .widget<ListTile>(
                            find.byKey(const ValueKey('settings_reader_style')),
                          )
                          .leading
                      as Icon)
                  .icon,
              Icons.auto_stories_outlined,
            );
            await tester.tap(
              find.byKey(const ValueKey('settings_reader_style')),
            );
            await tester.pumpAndSettle();
            final glass = tester.widget<GlassSurface>(
              find.byKey(const ValueKey('reader_style_glass_sheet')),
            );
            expect(glass.blurSigma, AppColors.glassBlurOverlay);
            expect(glass.fill!.a, lessThan(1));
            expect(
              tester
                  .widget<BottomSheet>(find.byType(BottomSheet))
                  .backgroundColor,
              Colors.transparent,
            );
            expect(
              tester
                  .getSize(
                    find.byKey(const ValueKey('reader_style_glass_sheet')),
                  )
                  .width,
              lessThanOrEqualTo(560),
            );
            expect(
              find.byKey(const ValueKey('reader_style_handle')),
              findsOneWidget,
            );
            expect(find.text('reader_style_pageFlip_hint'.tr), findsOneWidget);
            expect(
              find.text('reader_style_verticalFlow_hint'.tr),
              findsOneWidget,
            );
            expect(find.byIcon(Icons.check_rounded), findsOneWidget);
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('reader_style_pageFlip')),
                matching: find.byIcon(Icons.auto_stories_outlined),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('reader_style_verticalFlow')),
                matching: find.byIcon(Icons.vertical_align_top_rounded),
              ),
              findsOneWidget,
            );
            await tester.tap(
              find.byKey(const ValueKey('reader_style_verticalFlow')),
            );
            await tester.pumpAndSettle();
            expect(settings.readerStyle.value, ReaderStyle.verticalFlow);
            expect(
              (tester
                          .widget<ListTile>(
                            find.byKey(const ValueKey('settings_reader_style')),
                          )
                          .leading
                      as Icon)
                  .icon,
              Icons.vertical_align_top_rounded,
            );
            expect(
              find.byKey(const ValueKey('reader_style_glass_sheet')),
              findsNothing,
            );
            await tester.tap(
              find.byKey(const ValueKey('settings_reader_style')),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const ValueKey('reader_style_pageFlip')),
            );
            await tester.pumpAndSettle();
            expect(settings.readerStyle.value, ReaderStyle.pageFlip);
            expect(tester.takeException(), isNull);
          }
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'page surfaces transform during drag, reverse on cancel, and respect reduced motion',
    (tester) async {
      final controller = VerticalFlowController();
      final committed = <int>[];
      var reduced = false;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: VerticalFlowView(
                  controller: controller,
                  currentPage: 0,
                  itemCount: 3,
                  onPageChanged: committed.add,
                  onPastLastPage: () {},
                  itemBuilder: (_, index) => ColoredBox(
                    color: Colors.amber,
                    child: Text('Page $index'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      double scale(int index) => tester
          .widget<Transform>(find.byKey(ValueKey('vertical_flow_scale_$index')))
          .transform
          .entry(0, 0);
      double opacity(int index) => tester
          .widget<Opacity>(find.byKey(ValueKey('vertical_flow_opacity_$index')))
          .opacity;
      double offset(int index) => tester
          .widget<Transform>(find.byKey(ValueKey('vertical_flow_page_$index')))
          .transform
          .getTranslation()
          .y;
      expect(scale(0), closeTo(1, .001));
      expect(opacity(0), closeTo(1, .001));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ManuscriptPageView)),
      );
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -300));
      await tester.pump();
      expect(scale(0), inExclusiveRange(.975, 1));
      expect(opacity(0), 1);
      expect(offset(0), lessThan(0));
      expect(scale(1), inExclusiveRange(.93, 1));
      expect(opacity(1), 1);
      expect(offset(1), greaterThan(0));
      expect(committed, isEmpty);
      await gesture.moveBy(const Offset(0, 330));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(committed, isEmpty);
      expect(scale(0), closeTo(1, .001));
      expect(opacity(0), closeTo(1, .001));
      rebuild(() => reduced = true);
      await tester.pump();
      final reducedDrag = await tester.startGesture(
        tester.getCenter(find.byType(ManuscriptPageView)),
      );
      await reducedDrag.moveBy(const Offset(0, -30));
      await tester.pump();
      await reducedDrag.moveBy(const Offset(0, -300));
      await tester.pump();
      expect(scale(0), closeTo(1, .001));
      expect(opacity(0), closeTo(1, .001));
      expect(offset(0), closeTo(0, .001));
      await reducedDrag.up();
      await tester.pumpAndSettle();
      expect(committed, [1]);
    },
  );

  for (final style in ReaderStyle.values) {
    testWidgets('illustrated story stays landscape and stacked in $style', (
      tester,
    ) async {
      final theme = await initialize();
      final settings = Get.find<SettingsService>();
      settings.setReaderStyle(style);
      settings.setTextSize(ReaderTextSize.large);
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali', 3);
      progress.earlyBirdAchieved.value = true;
      progress.nightOwlAchieved.value = true;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final size in [
        const Size(320, 740),
        const Size(360, 780),
        const Size(600, 900),
        const Size(1100, 1400),
        const Size(844, 390),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en'),
            theme: theme.themeData,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child!,
            ),
            home: StoryReaderScreen(storyId: 'bahubali'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 900));
        final frame = tester.getRect(
          find.byKey(const ValueKey('story_illustration_frame')),
        );
        expect(
          frame.width / frame.height,
          closeTo(16 / 9, .02),
          reason: '$size $style',
        );
        expect(frame.width, lessThanOrEqualTo(800));
        expect(frame.center.dx, closeTo(size.width / 2, 10));
        expect(
          tester.widget<StoryImage>(find.byType(StoryImage)).fit,
          BoxFit.contain,
        );
        expect(
          tester.getTopLeft(find.byType(GlossaryText).first).dy,
          greaterThan(frame.bottom),
        );
        expect(
          find.byType(PageFlipView),
          style == ReaderStyle.pageFlip ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(VerticalFlowView),
          style == ReaderStyle.verticalFlow ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull, reason: '$size $style');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
