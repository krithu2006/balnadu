import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'color_theme_test.dart' show initialize;

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> openOptions(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('comic_header_more')));
  await settle(tester);
}

Future<void> mount(
  WidgetTester tester, {
  ReaderStyle style = ReaderStyle.pageFlip,
  double width = 390,
  Locale locale = const Locale('en', 'US'),
  bool dark = false,
  String storyId = 'bahubali',
}) async {
  final theme = await initialize();
  await Get.find<LanguageService>().init();
  Get.find<SettingsService>().setReaderStyle(style);
  Get.find<ProgressService>().saveComicPosition(storyId, 3);
  Get.find<LanguageService>().currentLocale.value = locale;
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: theme.themeData,
      locale: locale,
      translations: AppTranslations(),
      home: ComicReaderScreen(storyId: storyId),
    ),
  );
  await settle(tester);
}

void main() {
  tearDown(Get.reset);
  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    for (final locale in LanguageService.supported) {
      for (final dark in [false, true]) {
        testWidgets(
          'options and picker fit $width ${locale.languageCode} dark=$dark',
          (tester) async {
            await mount(tester, width: width, locale: locale, dark: dark);
            await openOptions(tester);
            expect(find.text('comic_reading_options'.tr), findsOneWidget);
            for (final key in [
              'settings_language',
              'settings_reader_style',
              'comic_jump_to_page',
              'comic_story_details',
            ]) {
              expect(find.text(key.tr), findsOneWidget);
            }
            expect(
              find.text(LanguageService.labels[locale.languageCode]!),
              findsOneWidget,
            );
            expect(find.text('reader_style_pageFlip'.tr), findsOneWidget);
            expect(
              find.text(
                'comic_page_progress'.trParams({'n': '4', 'total': '14'}),
              ),
              findsWidgets,
            );
            expect(
              find.descendant(
                of: find.byKey(const ValueKey('comic_more_menu')),
                matching: find.byType(GlassSurface),
              ),
              findsNothing,
            );
            final languageRow = tester.widget<ListTile>(
              find.descendant(
                of: find.byKey(const ValueKey('comic_options_language')),
                matching: find.byType(ListTile),
              ),
            );
            await tester.tap(
              find.byKey(const ValueKey('comic_options_language')),
            );
            // A queued second activation must not push another modal.
            languageRow.onTap!();
            await settle(tester);
            expect(find.byKey(const ValueKey('comic_more_menu')), findsNothing);
            expect(find.byType(PopupMenuButton<Locale>), findsNothing);
            expect(find.byType(BottomSheet), findsOneWidget);
            expect(
              find.byKey(const ValueKey('language_glass_sheet')),
              findsOneWidget,
            );
            final selected = find
                .ancestor(
                  of: find.byKey(
                    ValueKey('language_sheet_${locale.languageCode}'),
                  ),
                  matching: find.byType(Semantics),
                )
                .first;
            expect(
              tester.widget<Semantics>(selected).properties.selected,
              isTrue,
            );
            for (final label in LanguageService.labels.values) {
              expect(find.text(label), findsWidgets);
            }
            Get.back();
            await settle(tester);
            await openOptions(tester);
            await tester.tap(find.byKey(const ValueKey('comic_options_jump')));
            await settle(tester);
            expect(
              find.byKey(const ValueKey('comic_page_picker')),
              findsOneWidget,
            );
            final current = find
                .ancestor(
                  of: find.byKey(const ValueKey('comic_jump_page_4')),
                  matching: find.byType(Semantics),
                )
                .first;
            expect(
              tester.widget<Semantics>(current).properties.selected,
              isTrue,
            );
            expect(
              find.byKey(const ValueKey('comic_jump_page_14')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('language uses persisted selector and honors parent lock', (
    tester,
  ) async {
    await mount(tester);
    await openOptions(tester);
    await tester.tap(find.byKey(const ValueKey('comic_options_language')));
    await settle(tester);
    await tester.tap(find.text(LanguageService.labels['hi']!).last);
    await settle(tester);
    expect(Get.find<LanguageService>().currentLocale.value.languageCode, 'hi');
    expect(Get.find<ComicController>().currentPage.value, 3);
    await openOptions(tester);
    expect(find.text(LanguageService.labels['hi']!), findsOneWidget);
    await Get.find<ParentService>().setLanguageLocked(true);
    await settle(tester);
    final row = tester.widget<ListTile>(
      find.descendant(
        of: find.byKey(const ValueKey('comic_options_language')),
        matching: find.byType(ListTile),
      ),
    );
    expect(row.enabled, isFalse);
    await tester.tap(find.byKey(const ValueKey('comic_options_language')));
    await settle(tester);
    expect(find.byKey(const ValueKey('language_glass_sheet')), findsNothing);
    expect(find.text(LanguageService.labels['en']!), findsNothing);
    expect(Get.find<LanguageService>().currentLocale.value.languageCode, 'hi');
  });

  testWidgets('shared style selector persists for reopen without losing page', (
    tester,
  ) async {
    await mount(tester);
    final controller = Get.find<ComicController>();
    final progress = Get.find<ProgressService>();
    final turns = progress.comicPagesTurned.value;
    await openOptions(tester);
    await tester.tap(find.byKey(const ValueKey('comic_options_style')));
    await settle(tester);
    expect(
      find.byKey(const ValueKey('reader_style_glass_sheet')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('reader_style_verticalFlow')));
    await settle(tester);
    expect(
      Get.find<SettingsService>().readerStyle.value,
      ReaderStyle.verticalFlow,
    );
    expect(controller.readerStyle, ReaderStyle.pageFlip);
    expect(controller.currentPage.value, 3);
    expect(progress.comicPosition('bahubali'), 3);
    expect(progress.comicPagesTurned.value, turns);
    expect(
      find.text(
        'comic_style_on_reopen'.trParams({
          'style': 'reader_style_verticalFlow'.tr,
        }),
      ),
      findsOneWidget,
    );
    final reloaded = await SettingsService().init();
    expect(reloaded.readerStyle.value, ReaderStyle.verticalFlow);
    reloaded.onClose();
    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<ComicController>(force: true);
    final reopened = Get.put(ComicController('bahubali'));
    expect(reopened.readerStyle, ReaderStyle.verticalFlow);
    expect(reopened.currentPage.value, 3);
    await tester.pump();
  });

  for (final style in ReaderStyle.values) {
    testWidgets(
      '$style direct jump resets zoom saves once and next turn works',
      (tester) async {
        await mount(tester, style: style);
        final controller = Get.find<ComicController>();
        final progress = Get.find<ProgressService>();
        await tester.tap(find.byIcon(Icons.zoom_in_rounded));
        await settle(tester);
        tester
            .widget<InteractiveViewer>(find.byType(InteractiveViewer))
            .transformationController!
            .value = Matrix4.diagonal3Values(
          2,
          2,
          1,
        );
        final turns = progress.comicPagesTurned.value;
        await openOptions(tester);
        await tester.tap(find.byKey(const ValueKey('comic_options_jump')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('comic_jump_page_7')));
        await settle(tester);
        expect(controller.currentPage.value, 6);
        expect(progress.comicPosition('bahubali'), 6);
        expect(progress.comicPagesTurned.value, turns + 1);
        expect(find.byKey(const ValueKey('comic_page_picker')), findsNothing);
        final viewer = tester.widget<InteractiveViewer>(
          find.byType(InteractiveViewer),
        );
        expect(viewer.panEnabled, isFalse);
        expect(viewer.transformationController!.value, Matrix4.identity());
        if (style == ReaderStyle.pageFlip) {
          expect(
            tester.widget<PageFlipView>(find.byType(PageFlipView)).currentPage,
            6,
          );
          controller.flipController.flipNext();
        } else {
          expect(
            tester
                .widget<VerticalFlowView>(find.byType(VerticalFlowView))
                .currentPage,
            6,
          );
          controller.verticalController.next();
        }
        await settle(tester);
        expect(controller.currentPage.value, 7);
        expect(progress.comicPagesTurned.value, turns + 2);
        controller.jumpToPage(7);
        controller.jumpToPage(-1);
        controller.jumpToPage(999);
        await settle(tester);
        expect(progress.comicPagesTurned.value, turns + 2);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Story Details returns to the same reader page and controller', (
    tester,
  ) async {
    await mount(tester, storyId: 'parshvanath');
    final controller = Get.find<ComicController>();
    final progress = Get.find<ProgressService>();
    final turns = progress.comicPagesTurned.value;
    await openOptions(tester);
    await tester.tap(find.byKey(const ValueKey('comic_options_details')));
    await settle(tester);
    expect(find.byType(BahubaliDetailScreen), findsOneWidget);
    expect(
      tester
          .widget<BahubaliDetailScreen>(find.byType(BahubaliDetailScreen))
          .storyOverride!
          .id,
      'parshvanath',
    );
    Get.back();
    await settle(tester);
    expect(Get.find<ComicController>(), same(controller));
    expect(controller.currentPage.value, 3);
    expect(progress.comicPosition('parshvanath'), 3);
    expect(progress.comicPagesTurned.value, turns);
    expect(find.byKey(const ValueKey('comic_more_menu')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
