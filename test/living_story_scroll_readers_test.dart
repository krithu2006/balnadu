import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/glossary_text.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';

import 'color_theme_test.dart' show initialize;
import 'comic_text_magnifier_test.dart' as magnifier;
import 'vertical_flow_readers_test.dart' show settleReader;
import 'reader_artwork_test_utils.dart' show decodeComicFixture;

void main() {
  tearDown(Get.reset);
  for (final comic in [false, true]) {
    for (final config in [
      ('en', const Size(320, 740), false, 1.4, false),
      ('kn', const Size(430, 900), true, 1.4, false),
      ('hi', const Size(800, 1100), true, 1.6, false),
      ('en', const Size(360, 780), false, 1.0, true),
    ]) {
      testWidgets(
        '${comic ? 'comic' : 'story'} living scroll ${config.$1} ${config.$2} reduced=${config.$5}',
        (tester) async {
          final theme = await initialize();
          final locale = Locale(config.$1);
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
          theme.setMode(config.$3 ? AppThemeMode.dark : AppThemeMode.light);
          final progress = Get.find<ProgressService>();
          final initial = comic ? 1 : 3;
          if (comic) {
            progress.saveComicPosition('bahubali', initial);
            final book = comicPagesForStory('bahubali');
            for (final index in [initial, initial + 1, initial + 2]) {
              await decodeComicFixture(
                tester,
                book[index].imagePath,
                config.$2.width.round(),
              );
            }
          } else {
            progress.saveReaderPosition('bahubali', initial);
          }
          tester.view.physicalSize = config.$2;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            GetMaterialApp(
              locale: locale,
              translations: AppTranslations(),
              theme: theme.themeData,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(config.$4),
                  disableAnimations: config.$5,
                ),
                child: child!,
              ),
              home: comic
                  ? ComicReaderScreen()
                  : StoryReaderScreen(storyId: 'bahubali'),
            ),
          );
          await settleReader(tester);
          expect(find.byType(PageFlipView), findsNothing);
          final flow = find.byType(VerticalFlowView);
          final layout = tester.getRect(flow);
          final controller = tester.widget<VerticalFlowView>(flow).controller;
          int current() => comic
              ? Get.find<ComicController>().currentPage.value
              : Get.find<ReaderController>().currentPage.value;
          int saved() => comic
              ? progress.comicPosition('bahubali')
              : progress.readerPosition('bahubali');
          expect(current(), initial);
          expect(
            find.byKey(const ValueKey('living_story_scroll_edge')),
            findsNothing,
          );
          controller.next();
          await tester.pump();
          if (!config.$5) {
            await tester.pump(const Duration(milliseconds: 220));
            expect(current(), initial);
            expect(saved(), initial);
          }
          await settleReader(tester);
          expect(current(), initial + 1);
          expect(saved(), initial + 1);
          expect(tester.getRect(flow), layout);
          expect(
            tester
                .widget<Transform>(
                  find.byKey(ValueKey('vertical_flow_scale_${initial + 1}')),
                )
                .transform,
            Matrix4.identity(),
          );
          if (comic) {
            final backup = progress.exportBackupData();
            final button = find.byKey(magnifier.handle);
            final dock = tester.getRect(button);
            await tester.tap(button);
            await settleReader(tester);
            expect(tester.widget<VerticalFlowView>(flow).turnsEnabled, isFalse);
            controller.next();
            await settleReader(tester);
            expect(current(), initial + 1);
            await tester.tap(button);
            await settleReader(tester);
            expect(tester.getRect(button), dock);
            final source = magnifier.target(ComicTextKind.dialogue);
            final original = tester.getRect(source);
            final finger = await magnifier.dragTo(tester, source);
            await settleReader(tester);
            expect(find.byType(ComicLiquidLens), findsOneWidget);
            expect(tester.widget<VerticalFlowView>(flow).turnsEnabled, isFalse);
            expect(tester.getRect(source), original);
            expect(tester.getRect(flow), layout);
            await finger.up();
            await settleReader(tester);
            expect(find.byType(ComicLiquidLens), findsNothing);
            expect(progress.exportBackupData(), backup);
            if (!config.$5) {
              // A handle can be acquired while a button-driven turn is still
              // moving. Its source geometry must freeze, not just its physics.
              controller.next();
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 180));
              final pages = tester
                  .widget<ManuscriptPageView>(
                    find.descendant(
                      of: flow,
                      matching: find.byType(ManuscriptPageView),
                    ),
                  )
                  .controller;
              final paused = pages.page;
              final entering = find.byKey(
                ValueKey('vertical_flow_scale_${initial + 2}'),
              );
              final transform = tester
                  .widget<Transform>(entering)
                  .transform
                  .clone();
              final owner = await tester.startGesture(tester.getCenter(button));
              await owner.moveBy(const Offset(-32, 20));
              await tester.pump();
              await tester.pump(const Duration(seconds: 1));
              expect(pages.page, paused);
              expect(tester.widget<Transform>(entering).transform, transform);
              expect(current(), initial + 1);
              await owner.up();
              await settleReader(tester);
              expect(current(), initial + 1);
              expect(progress.exportBackupData(), backup);
            }
          } else {
            final text = tester
                .widget<GlossaryText>(find.byType(GlossaryText).first)
                .text;
            expect(text.trim(), isNotEmpty);
            final prose = find.byType(SingleChildScrollView).first;
            await tester.drag(prose, const Offset(0, -60));
            await settleReader(tester);
            expect(current(), initial + 1);
            expect(
              tester.widget<GlossaryText>(find.byType(GlossaryText).first).text,
              text,
            );
          }
          controller.previous();
          await settleReader(tester);
          expect(current(), initial);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }
}
