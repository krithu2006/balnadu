// Production-reader pointer captures. These are host-rendered evidence,
// not a substitute for physical Android acceptance.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/manuscript_page_view.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_artwork_loading_test.dart'
    show DelayedComicBundle, artworkReady;
import '../test/comic_text_magnifier_test.dart' as magnifier;
import '../test/reader_page_wheel_readers_test.dart' show settleReader;
import 'comic_floating_review_test.dart' show loadFonts;
import 'layered_manuscript_review_test.dart' show warm;

const phase = String.fromEnvironment(
  'READER_RECORDING_PHASE',
  defaultValue: 'after',
);
const root = '.codex-review/android_recording_repair';

Future<void> capture(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1.5);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$root/$phase/$path.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final comic in [false, true]) {
    testWidgets('$phase production ${comic ? 'comic' : 'story'} gestures', (
      tester,
    ) async {
      final theme = await initialize();
      Get.locale = const Locale('en');
      Get.find<LanguageService>().currentLocale.value = const Locale('en');
      Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
      Get.find<SettingsService>().setTextSize(ReaderTextSize.large);
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali', 2);
      progress.saveComicPosition('bahubali', 2);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('en'),
          translations: AppTranslations(),
          theme: theme.themeData,
          home: RepaintBoundary(
            key: key,
            child: comic ? ComicReaderScreen() : StoryReaderScreen(),
          ),
        ),
      );
      if (comic) await warm(tester);
      await settleReader(tester);
      final flow = find.byType(VerticalFlowView);
      final viewport = tester.getRect(flow);
      final pages = tester
          .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
          .controller;
      final name = comic ? 'comic' : 'story';
      final trace = <Map<String, Object?>>[];
      var frame = 0;
      int current() => comic
          ? Get.find<ComicController>().currentPage.value
          : Get.find<ReaderController>().currentPage.value;
      void jump(int index) => comic
          ? Get.find<ComicController>().jumpToPage(index)
          : Get.find<ReaderController>().jumpToPage(index);
      Finder prose() => find.descendant(
        of: find.byKey(ValueKey('living_story_scroll_surface_${current()}')),
        matching: find.byType(SingleChildScrollView),
      );
      Future<void> snap(String action) async {
        final record = <String, Object?>{
          'frame': frame,
          'action': action,
          'position': pages.page,
          'committed': current(),
          'edge': find
              .byKey(const ValueKey('living_story_scroll_edge'))
              .evaluate()
              .isNotEmpty,
        };
        for (var i = 1; i < 5; i++) {
          final scale = find.byKey(ValueKey('vertical_flow_scale_$i'));
          if (scale.evaluate().isEmpty) continue;
          final rect = tester.getRect(
            find
                .descendant(of: scale, matching: find.byType(RepaintBoundary))
                .first,
          );
          record['page_$i'] = {
            'rect': [rect.left, rect.top, rect.width, rect.height],
            'scale': tester.widget<Transform>(scale).transform.entry(0, 0),
          };
        }
        if (!comic && prose().evaluate().isNotEmpty) {
          final position = tester
              .widget<SingleChildScrollView>(prose().first)
              .controller!
              .position;
          record['prosePixels'] = position.pixels;
          record['proseMax'] = position.maxScrollExtent;
        }
        trace.add(record);
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1.5);
          try {
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final file = File(
              '$root/$phase/$name/${(frame++).toString().padLeft(4, '0')}.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(data!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }

      Future<void> frames(String action, [int count = 12]) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await snap(action);
        }
      }

      await snap('initial');
      if (!comic) {
        final scroll = tester
            .widget<SingleChildScrollView>(prose().first)
            .controller!;
        final max = scroll.position.maxScrollExtent;
        if (max > 0) {
          final finger = await tester.startGesture(
            tester.getCenter(prose().first),
          );
          await finger.moveBy(const Offset(0, -20));
          await tester.pump();
          await finger.moveBy(Offset(0, -(max * .35).clamp(10.0, 80.0)));
          await tester.pump(const Duration(milliseconds: 50));
          await snap('internal_prose');
          expect(pages.page, 2);
          expect(
            find.byKey(const ValueKey('living_story_scroll_edge')),
            findsNothing,
          );
          await finger.up();
          await settleReader(tester);
        }
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
      }
      await snap('forward_0');
      final start = comic ? viewport.center : tester.getCenter(prose().first);
      final finger = await tester.startGesture(start);
      await finger.moveBy(const Offset(0, -25));
      await tester.pump();
      for (var i = 1; i <= 15; i++) {
        await finger.moveBy(Offset(0, -viewport.height * .05));
        await tester.pump(const Duration(milliseconds: 50));
        await snap('forward_${i * 5}');
      }
      await finger.moveBy(Offset(0, viewport.height * .25));
      await tester.pump(const Duration(milliseconds: 50));
      await snap('reversal_50');
      await finger.moveBy(Offset(0, -viewport.height * .3));
      await tester.pump(const Duration(milliseconds: 50));
      await snap('reversal_80');
      await finger.up();
      await frames('forward_settle');
      await settleReader(tester);
      await snap('forward_100');
      if (!comic) {
        final scroll = tester
            .widget<SingleChildScrollView>(prose().first)
            .controller!;
        scroll.jumpTo(0);
        await tester.pump();
      }
      final back = await tester.startGesture(
        comic ? viewport.center : tester.getCenter(prose().first),
      );
      await back.moveBy(const Offset(0, 25));
      await tester.pump();
      for (var i = 1; i <= 15; i++) {
        await back.moveBy(Offset(0, viewport.height * .05));
        await tester.pump(const Duration(milliseconds: 50));
        await snap('backward_${i * 5}');
      }
      await back.up();
      await frames('backward_settle');
      await settleReader(tester);
      await tester.tap(find.bySemanticsLabel('Next').last);
      await tester.pump();
      await frames('next_button');
      await settleReader(tester);
      await tester.tap(find.bySemanticsLabel('Previous').last);
      await tester.pump();
      await frames('previous_button');
      await settleReader(tester);
      if (!comic) {
        final scroll = tester
            .widget<SingleChildScrollView>(prose().first)
            .controller!;
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
      }
      await tester.fling(
        comic ? flow : prose().first,
        const Offset(0, -350),
        4500,
      );
      await frames('fast_swipe');
      await settleReader(tester);
      final wheel = tester.widget<ReaderPageWheel>(
        find.byType(ReaderPageWheel),
      );
      final destination = comic ? 10 : 17;
      wheel.onSelected(destination);
      await settleReader(tester);
      await snap('direct_wheel');
      expect(current(), destination);
      expect(pages.page, destination);
      jump(2);
      await settleReader(tester);
      await tester.runAsync(
        () => File(
          '$root/$phase/${name}_trace.json',
        ).writeAsString(jsonEncode(trace)),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('$phase production long prose and illustrated transitions', (
    tester,
  ) async {
    final theme = await initialize();
    Get.locale = const Locale('en');
    Get.find<LanguageService>().currentLocale.value = const Locale('en');
    Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
    Get.find<SettingsService>().setTextSize(ReaderTextSize.large);
    Get.find<ProgressService>().saveReaderPosition('bahubali', 3);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      GetMaterialApp(
        debugShowCheckedModeBanner: false,
        translations: AppTranslations(),
        locale: const Locale('en'),
        theme: theme.themeData,
        home: RepaintBoundary(key: key, child: StoryReaderScreen()),
      ),
    );
    await settleReader(tester);
    final controller = Get.find<ReaderController>();
    final pages = tester
        .widget<ManuscriptPageView>(find.byType(ManuscriptPageView))
        .controller;
    Finder prose() => find.descendant(
      of: find.byKey(
        ValueKey('living_story_scroll_surface_${controller.currentPage.value}'),
      ),
      matching: find.byType(SingleChildScrollView),
    );
    final scroll = tester.widget<SingleChildScrollView>(prose()).controller!;
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    final finger = await tester.startGesture(tester.getCenter(prose()));
    await finger.moveBy(const Offset(0, -25));
    await tester.pump();
    await finger.moveBy(const Offset(0, -40));
    await tester.pump(const Duration(milliseconds: 50));
    await capture(tester, key, 'prose_internal');
    expect(scroll.offset, greaterThan(0));
    expect(pages.page, 3);
    expect(
      find.byKey(const ValueKey('living_story_scroll_edge')),
      findsNothing,
    );
    await finger.up();
    await settleReader(tester);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    final trace = <Map<String, Object?>>[];
    var frame = 0;
    Future<void> snap(String action) async {
      trace.add({
        'frame': frame,
        'action': action,
        'page': pages.page,
        'committed': controller.currentPage.value,
        'edge': find
            .byKey(const ValueKey('living_story_scroll_edge'))
            .evaluate()
            .isNotEmpty,
      });
      await capture(
        tester,
        key,
        'prose_forward/${(frame++).toString().padLeft(4, '0')}',
      );
    }

    await snap('forward_0');
    final next = await tester.startGesture(tester.getCenter(prose()));
    await next.moveBy(const Offset(0, -25));
    await tester.pump();
    for (var i = 1; i <= 15; i++) {
      await next.moveBy(
        Offset(0, -tester.getSize(find.byType(VerticalFlowView)).height * .05),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await snap('forward_${i * 5}');
    }
    expect(pages.page, greaterThan(3.7));
    expect(controller.currentPage.value, 3);
    await next.up();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await snap('settle');
    }
    await settleReader(tester);
    expect(controller.currentPage.value, 4);
    controller.jumpToPage(13);
    await settleReader(tester);
    await warm(tester);
    await capture(tester, key, 'illustrated_0');
    final artGesture = await tester.startGesture(
      tester.getCenter(
        find.byKey(const ValueKey('story_illustration_frame')).first,
      ),
    );
    await artGesture.moveBy(const Offset(0, -25));
    await tester.pump();
    for (final target in [13.25, 13.5, 13.75]) {
      await artGesture.moveBy(
        Offset(
          0,
          -(target - pages.page!) *
              tester.getSize(find.byType(VerticalFlowView)).height,
        ),
      );
      await tester.pump();
      await capture(
        tester,
        key,
        'illustrated_${((target - 13) * 100).round()}',
      );
      expect(
        find.byKey(const ValueKey('living_story_scroll_edge')),
        findsOneWidget,
      );
    }
    await artGesture.up();
    await settleReader(tester);
    await capture(tester, key, 'illustrated_100');
    await tester.runAsync(
      () => File(
        '$root/$phase/prose_trace.json',
      ).writeAsString(jsonEncode(trace)),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('$phase production slow artwork, distant wheel and readiness', (
    tester,
  ) async {
    final theme = await initialize();
    Get.locale = const Locale('en');
    Get.find<LanguageService>().currentLocale.value = const Locale('en');
    Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bundle = DelayedComicBundle();
    final key = GlobalKey();
    await tester.pumpWidget(
      GetMaterialApp(
        debugShowCheckedModeBanner: false,
        translations: AppTranslations(),
        locale: const Locale('en'),
        theme: theme.themeData,
        home: RepaintBoundary(
          key: key,
          child: DefaultAssetBundle(
            bundle: bundle,
            child: ComicReaderScreen(storyId: 'chanakya_muni'),
          ),
        ),
      ),
    );
    await settleReader(tester);
    final controller = Get.find<ComicController>();
    final book = comicPagesForStory('chanakya_muni');
    final trace = <Map<String, Object?>>[];
    var frame = 0;
    Future<void> snap(String action) async {
      trace.add({
        'frame': frame,
        'action': action,
        'committed': controller.currentPage.value,
        'targets': tester
            .widgetList<ComicMagnifierTarget>(find.byType(ComicMagnifierTarget))
            .map((t) => t.pageId)
            .toSet()
            .toList(),
        'ready': find
            .byKey(const ValueKey('comic-art-ready'))
            .evaluate()
            .isNotEmpty,
      });
      await capture(
        tester,
        key,
        'loading/${(frame++).toString().padLeft(4, '0')}',
      );
    }

    for (final page in [20, 5, 32, 12, 30]) {
      tester
          .widget<ReaderPageWheel>(find.byType(ReaderPageWheel))
          .onSelected(page);
      await tester.pump();
      await snap('jump_$page');
      expect(find.byType(ComicMagnifierTarget), findsNothing);
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await snap('decode_pending');
    }
    await tester.runAsync(() => bundle.release(book[20].imagePath));
    await settleReader(tester);
    await snap('obsolete_decode');
    expect(find.byType(ComicMagnifierTarget), findsNothing);
    await tester.runAsync(() => bundle.release(book[30].imagePath));
    await artworkReady(tester);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await snap('ready_together');
    }
    expect(
      tester
          .widgetList<ComicMagnifierTarget>(find.byType(ComicMagnifierTarget))
          .every((t) => t.pageId == book[30].imagePath),
      isTrue,
    );
    await tester.tap(find.bySemanticsLabel('Next').last);
    await settleReader(tester);
    await snap('next_loading');
    expect(controller.currentPage.value, 31);
    expect(find.byType(ComicMagnifierTarget), findsNothing);
    await tester.tap(find.bySemanticsLabel('Previous').last);
    await settleReader(tester);
    await snap('previous_cached');
    expect(controller.currentPage.value, 30);
    expect(find.byType(ComicMagnifierTarget), findsWidgets);
    await tester.runAsync(
      () => File(
        '$root/$phase/loading_trace.json',
      ).writeAsString(jsonEncode(trace)),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final locale in ['en', 'kn', 'hi']) {
    testWidgets('$phase protected magnifier and curl $locale', (tester) async {
      final theme = await initialize();
      Get.locale = Locale(locale);
      Get.find<LanguageService>().currentLocale.value = Locale(locale);
      Get.find<ProgressService>().saveComicPosition('bahubali', 1);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: Locale(locale),
          theme: theme.themeData,
          home: RepaintBoundary(key: key, child: ComicReaderScreen()),
        ),
      );
      await warm(tester);
      await settleReader(tester);
      final frame = tester.getRect(
        find.byKey(const ValueKey('comic_page_frame')),
      );
      final gesture = await magnifier.dragTo(
        tester,
        magnifier.target(ComicTextKind.dialogue),
      );
      await settleReader(tester);
      final popup = tester.getRect(find.byKey(magnifier.lens));
      expect(frame.contains(popup.topLeft), isTrue);
      expect(frame.contains(popup.bottomRight), isTrue);
      await capture(tester, key, 'magnifier_${locale}_inside');
      await gesture.up();
      await settleReader(tester);
      expect(find.byKey(magnifier.lens), findsNothing);
      final dock = tester.getRect(find.byKey(magnifier.handle));
      await tester.tap(find.byKey(magnifier.handle));
      await settleReader(tester);
      expect(magnifier.artworkViewer(tester).scaleEnabled, isTrue);
      final area = tester.getRect(find.byType(ComicMagnifierViewingArea));
      final a = await tester.startGesture(
        area.center - const Offset(30, 0),
        pointer: 2,
      );
      final b = await tester.startGesture(
        area.center + const Offset(30, 0),
        pointer: 3,
      );
      await a.moveBy(const Offset(-50, 0));
      await b.moveBy(const Offset(50, 0));
      await tester.pump();
      await a.up();
      await b.up();
      await settleReader(tester);
      await capture(tester, key, 'magnifier_${locale}_zoom');
      await tester.tap(find.byKey(magnifier.handle));
      await settleReader(tester);
      expect(
        magnifier.artworkViewer(tester).transformationController!.value,
        Matrix4.identity(),
      );
      expect(tester.getRect(find.byKey(magnifier.handle)), dock);
      final engine = tester.widget<PageFlipView>(find.byType(PageFlipView));
      engine.controller!.flipNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      await capture(tester, key, 'curl_${locale}_moving');
      await settleReader(tester);
      await capture(tester, key, 'curl_${locale}_settled');
      expect(Get.find<ComicController>().currentPage.value, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
