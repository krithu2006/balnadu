import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import 'color_theme_test.dart' show initialize;
import 'comic_text_magnifier_test.dart' as magnifier;
import 'reader_page_wheel_test.dart' show wheelScroll, number;
import 'reader_artwork_test_utils.dart' show decodeComicFixture;
import 'vertical_flow_readers_test.dart' as flow_tests;

Future<void> settleReader(WidgetTester tester) async {
  await flow_tests.settleReader(tester);
  // The reader commits at the end of its own transition; wheel synchronization
  // starts in that frame and has a separate, shorter 230ms animation.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  tearDown(Get.reset);

  for (final comic in [false, true]) {
    for (final locale in ['kn', 'hi', 'en']) {
      testWidgets(
        'compact ${comic ? 'comic' : 'story'} $locale at 200% text scale clears the artwork',
        (tester) async {
          final theme = await initialize();
          Get.locale = Locale(locale);
          Get.find<LanguageService>().currentLocale.value = Locale(locale);
          Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
          tester.view.physicalSize = const Size(320, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            GetMaterialApp(
              locale: Locale(locale),
              translations: AppTranslations(),
              theme: theme.themeData,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: comic ? ComicReaderScreen() : StoryReaderScreen(),
            ),
          );
          await settleReader(tester);
          final wheel = tester.getRect(find.byType(ReaderPageWheel));
          final page = tester.getRect(
            find.byType(comic ? ComicMagnifierViewingArea : VerticalFlowView),
          );
          expect(wheel.top, greaterThanOrEqualTo(page.bottom));
          expect(wheel.bottom, lessThanOrEqualTo(740));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  for (final comic in [false, true]) {
    for (final style in ReaderStyle.values) {
      testWidgets(
        '${comic ? 'comic' : 'story'} $style wheel, engines, moral, progress and resume at 320dp',
        (tester) async {
          final theme = await initialize();
          Get.locale = const Locale('en');
          Get.find<LanguageService>().currentLocale.value = const Locale('en');
          Get.find<SettingsService>().setReaderStyle(style);
          final progress = Get.find<ProgressService>();
          progress.saveReaderPosition('chanakya_muni', comic ? 4 : 1);
          progress.saveComicPosition('chanakya_muni', comic ? 1 : 4);
          if (comic) {
            await decodeComicFixture(
              tester,
              comicPagesForStory('chanakya_muni')[2].imagePath,
              320,
            );
          }
          tester.view.physicalSize = const Size(320, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en'),
              theme: theme.themeData,
              home: comic
                  ? ComicReaderScreen(storyId: 'chanakya_muni')
                  : StoryReaderScreen(storyId: 'chanakya_muni'),
            ),
          );
          await settleReader(tester);
          int current() => comic
              ? Get.find<ComicController>().currentPage.value
              : Get.find<ReaderController>().currentPage.value;
          int saved() => comic
              ? progress.comicPosition('chanakya_muni')
              : progress.readerPosition('chanakya_muni');
          final count = comic ? 41 : 42;
          void agree(int index) {
            expect(current(), index);
            expect(
              tester
                  .widget<ReaderPageWheel>(find.byType(ReaderPageWheel))
                  .currentPage,
              index,
            );
            expect(find.text('Page ${index + 1} of $count'), findsOneWidget);
            expect(
              tester.getCenter(number(index + 1)).dx,
              closeTo(tester.getCenter(wheelScroll).dx, .1),
            );
          }

          agree(1);
          final navigationViewport = tester.getRect(
            find.byType(comic ? ComicMagnifierViewingArea : ReaderPageWheel),
          );
          final drag = await tester.startGesture(tester.getCenter(wheelScroll));
          await drag.moveBy(const Offset(-20, 0));
          await tester.pump();
          final view = tester.widget<PageView>(wheelScroll);
          final extent =
              tester.getSize(wheelScroll).width *
              view.controller!.viewportFraction;
          await drag.moveBy(Offset(-extent * 18, 0));
          await tester.pump(const Duration(milliseconds: 200));
          expect(current(), 1);
          expect(saved(), 1);
          await drag.up();
          await settleReader(tester);
          agree(19);
          expect(saved(), 19);
          expect(
            comic
                ? progress.readerPosition('chanakya_muni')
                : progress.comicPosition('chanakya_muni'),
            4,
          );
          expect(
            tester.getRect(
              find.byType(comic ? ComicMagnifierViewingArea : ReaderPageWheel),
            ),
            navigationViewport,
          );

          await tester.tap(find.bySemanticsLabel('Next').last);
          await settleReader(tester);
          agree(20);
          await tester.tap(find.bySemanticsLabel('Previous').last);
          await settleReader(tester);
          agree(19);
          expect(
            saved(),
            20,
          ); // Preserve existing furthest-reached bookmark semantics.

          if (style == ReaderStyle.verticalFlow) {
            final flow = find.byType(VerticalFlowView);
            final manuscript = find.descendant(
              of: flow,
              matching: find.byType(ManuscriptPageView),
            );
            final start = tester.getTopLeft(manuscript) + const Offset(8, 100);
            final finger = await tester.startGesture(start);
            await finger.moveBy(const Offset(0, -25));
            await tester.pump();
            await finger.moveBy(const Offset(0, -300));
            await tester.pump(const Duration(milliseconds: 100));
            expect(current(), 19);
            await finger.up();
            await settleReader(tester);
            agree(20);
          } else {
            final flip = find.byType(PageFlipView);
            final bounds = tester.getRect(flip);
            final finger = await tester.startGesture(
              Offset(bounds.right - 12, bounds.center.dy),
            );
            await finger.moveBy(const Offset(-25, 0));
            await tester.pump();
            await finger.moveBy(Offset(-bounds.width * .72, 0));
            await tester.pump(const Duration(milliseconds: 100));
            expect(current(), 19);
            await finger.up();
            await settleReader(tester);
            agree(20);
          }

          if (comic) {
            final button = find.byKey(magnifier.handle);
            await tester.tap(button);
            await settleReader(tester);
            expect(magnifier.artworkViewer(tester).scaleEnabled, isTrue);
            Get.find<ComicController>().jumpToPage(2);
            await settleReader(tester);
            agree(2);
            expect(
              magnifier.artworkViewer(tester).transformationController!.value,
              Matrix4.identity(),
            );
            final finger = await magnifier.dragTo(
              tester,
              magnifier.target(ComicTextKind.dialogue),
            );
            await settleReader(tester);
            expect(
              tester
                  .widget<ReaderPageWheel>(find.byType(ReaderPageWheel))
                  .enabled,
              isFalse,
            );
            Get.find<ComicController>().jumpToPage(10);
            await settleReader(tester);
            agree(10);
            expect(find.byType(ComicLiquidLens), findsNothing);
            await finger.up();
            await settleReader(tester);
            expect(
              tester
                  .widget<ReaderPageWheel>(find.byType(ReaderPageWheel))
                  .enabled,
              isTrue,
            );
          }

          final wheel = tester.widget<ReaderPageWheel>(
            find.byType(ReaderPageWheel),
          );
          wheel.onSelected(count - 1);
          await settleReader(tester);
          agree(count - 1);
          expect(find.bySemanticsLabel('finish'.tr), findsOneWidget);
          if (!comic) {
            expect(
              storyForId('chanakya_muni').pages.last.imagePath,
              endsWith('/moral.jpg'),
            );
          }
          wheel.onSelected(-1);
          wheel.onSelected(count);
          await settleReader(tester);
          agree(count - 1);
          var completed = 0;
          if (comic) {
            Get.find<ComicController>().onComicFinished = () => completed++;
          } else {
            Get.find<ReaderController>().onStoryFinished = () => completed++;
          }
          await tester.tap(find.bySemanticsLabel('finish'.tr));
          await settleReader(tester);
          expect(completed, 1);
          expect(saved(), 0);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }

  testWidgets(
    'wheel narration restarts only once after settlement, duplicate commands are silent',
    (tester) async {
      final theme = await initialize();
      final calls = <MethodCall>[];
      const channel = MethodChannel('flutter_tts');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        if (call.method == 'getVoices') {
          return [
            {'name': 'English male', 'locale': 'en-US'},
          ];
        }
        if (call.method == 'isLanguageAvailable') return true;
        return 1;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final settings = Get.find<SettingsService>();
      settings.setAudioNarrationEnabled(true);
      settings.setAutoplayNarration(true);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme.themeData,
          locale: const Locale('en'),
          translations: AppTranslations(),
          home: StoryReaderScreen(),
        ),
      );
      await settleReader(tester);
      calls.clear();
      await tester.tap(number(2));
      await settleReader(tester);
      expect(calls.where((call) => call.method == 'speak'), hasLength(1));
      final reader = Get.find<ReaderController>();
      expect(reader.currentPage.value, 1);
      calls.clear();
      reader.jumpToPage(1);
      await settleReader(tester);
      expect(calls, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'outdated saved positions clamp to each modes actual final page',
    (tester) async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('chanakya_muni', 999);
      progress.saveComicPosition('chanakya_muni', 999);
      final reader = Get.put(ReaderController('chanakya_muni'));
      final comic = Get.put(ComicController('chanakya_muni'));
      expect(reader.currentPage.value, 41);
      expect(comic.currentPage.value, 40);
      await tester.pump();
    },
  );
}
