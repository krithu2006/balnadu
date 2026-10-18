import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'color_theme_test.dart' show initialize;

Future<void> settleReader(WidgetTester tester) async {
  // Comic placeholders shimmer while test assets load; do not wait for those
  // unrelated repeating animations to stop.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  tearDown(Get.reset);
  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? 'comic' : 'story'} flow: resume, language, progress, completion at 320dp',
      (tester) async {
        final theme = await initialize();
        await Get.find<LanguageService>().init();
        final settings = Get.find<SettingsService>();
        settings.setReaderStyle(ReaderStyle.verticalFlow);
        settings.setTextSize(ReaderTextSize.large);
        final progress = Get.find<ProgressService>();
        if (comic) {
          progress.saveComicPosition('bahubali', 2);
        } else {
          progress.saveReaderPosition('bahubali', 2);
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
                ? ComicReaderScreen()
                : StoryReaderScreen(storyId: 'bahubali'),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        for (var i = 0; i < 6; i++) {
          final close = find.text('close'.tr);
          if (close.evaluate().isEmpty) break;
          await tester.tap(close.first);
          await tester.pump(const Duration(seconds: 1));
        }
        await settleReader(tester);
        final flow = find.byType(VerticalFlowView);
        expect(flow, findsOneWidget);
        expect(find.byType(PageFlipView), findsNothing);
        int current() => comic
            ? Get.find<ComicController>().currentPage.value
            : Get.find<ReaderController>().currentPage.value;
        expect(current(), 2);
        final controller = tester.widget<VerticalFlowView>(flow).controller;
        final swipe = await tester.startGesture(
          tester.getTopLeft(flow) + Offset(comic ? 150 : 8, 70),
        );
        await swipe.moveBy(const Offset(0, -30));
        await tester.pump();
        await swipe.moveBy(const Offset(0, -320));
        await tester.pump();
        expect(current(), 2);
        await swipe.up();
        await tester.pump();
        expect(current(), 2);
        await settleReader(tester);
        expect(current(), 3);
        expect(
          comic
              ? progress.comicPosition('bahubali')
              : progress.readerPosition('bahubali'),
          3,
        );
        for (final locale in LanguageService.supported) {
          Get.find<LanguageService>().setLanguage(locale);
          await settleReader(tester);
          expect(current(), 3);
          expect(find.byType(VerticalFlowView), findsOneWidget);
        }
        settings.setReaderStyle(ReaderStyle.pageFlip);
        await settleReader(tester);
        expect(find.byType(VerticalFlowView), findsOneWidget);
        if (comic) {
          final magnifierDrag = await tester.startGesture(
            tester.getCenter(
              find.byKey(const ValueKey('comic_magnifier_button')),
            ),
          );
          await settleReader(tester);
          expect(tester.widget<VerticalFlowView>(flow).turnsEnabled, isFalse);
          controller.next();
          await tester.fling(
            flow,
            const Offset(0, -600),
            5000,
            warnIfMissed: false,
          );
          await settleReader(tester);
          expect(current(), 3);
          await magnifierDrag.up();
          await settleReader(tester);
          expect(tester.widget<VerticalFlowView>(flow).turnsEnabled, isTrue);
        }
        controller.previous();
        await settleReader(tester);
        expect(current(), 2);
        final count = tester.widget<VerticalFlowView>(flow).itemCount;
        for (var page = 2; page < count; page++) {
          controller.next();
          await settleReader(tester);
        }
        expect(find.byType(QuizIntroScreen), findsOneWidget);
        expect(
          comic
              ? progress.comicPosition('bahubali')
              : progress.readerPosition('bahubali'),
          0,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await settleReader(tester);
      },
    );
  }

  testWidgets(
    'story narration stops and restarts once at commit, never on cancelled drag',
    (tester) async {
      await initialize();
      final calls = <String>[];
      const channel = MethodChannel('flutter_tts');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call.method);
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
      settings.setReaderStyle(ReaderStyle.verticalFlow);
      settings.setAudioNarrationEnabled(true);
      settings.setAutoplayNarration(true);
      final reader = Get.put(ReaderController('bahubali'));
      await tester.pumpWidget(
        MaterialApp(
          home: VerticalFlowView(
            controller: reader.verticalController,
            currentPage: 0,
            itemCount: 4,
            onPageChanged: reader.onPageChanged,
            onPastLastPage: reader.finishStory,
            itemBuilder: (_, index) =>
                ColoredBox(color: Colors.amber, child: Text('$index')),
          ),
        ),
      );
      await settleReader(tester);
      calls.clear();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ManuscriptPageView)),
      );
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await settleReader(tester);
      expect(
        calls.where((method) => method == 'stop' || method == 'speak'),
        isEmpty,
      );
      reader.verticalController.next();
      await settleReader(tester);
      // Existing narration stops once to cancel and once before speaking.
      expect(calls.where((method) => method == 'stop'), hasLength(2));
      expect(calls.where((method) => method == 'speak'), hasLength(1));
      expect(reader.currentPage.value, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
