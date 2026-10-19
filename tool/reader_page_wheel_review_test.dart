// Production Flutter captures driven by real test pointer events. The host
// renderer is used: these are not Android device recordings or static mockups.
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
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/comic_text_magnifier_test.dart' as magnifier;
import '../test/reader_page_wheel_test.dart' show wheelScroll, number;
import '../test/vertical_flow_readers_test.dart' show settleReader;
import 'comic_floating_review_test.dart' show loadFonts;
import 'layered_manuscript_review_test.dart' show warm;

const output = '.codex-review/page_wheel';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final config in [
    (false, ReaderStyle.pageFlip, 'en', true, 390.0),
    (true, ReaderStyle.pageFlip, 'en', true, 390.0),
    (false, ReaderStyle.verticalFlow, 'kn', false, 390.0),
    (true, ReaderStyle.verticalFlow, 'kn', false, 390.0),
    (false, ReaderStyle.verticalFlow, 'hi', false, 320.0),
    (true, ReaderStyle.verticalFlow, 'en', true, 320.0),
  ]) {
    final comic = config.$1;
    final style = config.$2;
    final stem =
        '${comic ? 'comic' : 'story'}_${style.name}_${config.$3}_${config.$4 ? 'dark' : 'light'}_${config.$5.toInt()}';
    testWidgets(stem, (tester) async {
      final theme = await initialize();
      final locale = Locale(config.$3);
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.find<SettingsService>().setReaderStyle(style);
      theme.setMode(config.$4 ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = Size(config.$5, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          locale: locale,
          translations: AppTranslations(),
          theme: theme.themeData,
          home: RepaintBoundary(
            key: boundaryKey,
            child: comic
                ? ComicReaderScreen(storyId: 'vidyucchora')
                : StoryReaderScreen(storyId: 'vidyucchora'),
          ),
        ),
      );
      Future<void> warmReader() async {
        if (comic || find.byType(Image).evaluate().isNotEmpty) {
          await warm(tester);
        } else {
          // Some approved prose pages intentionally have no illustration.
          await settleReader(tester);
        }
      }

      await warmReader();
      await settleReader(tester);
      final directory = Directory('$output/frames/$stem');
      await tester.runAsync(() => directory.create(recursive: true));
      final records = <Map<String, Object>>[];
      int current() => comic
          ? Get.find<ComicController>().currentPage.value
          : Get.find<ReaderController>().currentPage.value;
      var frame = 0;
      Future<void> capture(String action, {String? screenshot}) async {
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final file = File(
            '${directory.path}/${(frame++).toString().padLeft(4, '0')}.png',
          );
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          if (screenshot != null) {
            await file.copy('$output/${stem}_$screenshot.png');
          }
        });
        final view = tester.widget<PageView>(wheelScroll);
        final caption = tester
            .widget<Text>(
              find.byKey(
                ValueKey(
                  comic ? 'comic_page_number' : 'reader_page_wheel_caption',
                ),
              ),
            )
            .data!;
        records.add({
          'frame': frame - 1,
          'action': action,
          'timeMicros':
              tester.binding.currentSystemFrameTimeStamp.inMicroseconds,
          'committedZeroBased': current(),
          'wheelPositionZeroBased': view.controller!.page!,
          'caption': caption,
        });
      }

      Future<void> frames(int count, String action) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await capture(action);
        }
      }

      void agree() {
        final view = tester.widget<PageView>(wheelScroll);
        expect(view.controller!.page, closeTo(current().toDouble(), .001));
        final label = 'comic_page_progress'.trParams({
          'n': '${current() + 1}',
          'total': '20',
        });
        expect(find.text(label), findsOneWidget);
      }

      agree();
      await capture('page 1', screenshot: 'page_1');
      await frames(8, 'before wheel drag');
      final extent =
          tester.getSize(wheelScroll).width *
          tester.widget<PageView>(wheelScroll).controller!.viewportFraction;
      final drag = await tester.startGesture(tester.getCenter(wheelScroll));
      await drag.moveBy(const Offset(-20, 0));
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await drag.moveBy(Offset(-extent * 4.3 / 12, 0));
        await frames(1, 'wheel drag (preview only)');
        expect(current(), 0);
      }
      await frames(4, 'holding preview');
      await drag.up();
      await frames(18, 'wheel magnetic settlement then page commit');
      agree();
      expect(current(), 4);
      await warmReader();
      await capture(
        'settled wheel and page agree',
        screenshot: 'wheel_settled',
      );
      await tester.tap(number(6));
      await frames(14, 'neighbor tap and page commit');
      agree();
      expect(current(), 5);
      await warmReader();
      await capture('middle selection', screenshot: 'middle');

      final engine = find.byType(
        style == ReaderStyle.pageFlip ? PageFlipView : VerticalFlowView,
      );
      final bounds = tester.getRect(engine);
      final start = style == ReaderStyle.pageFlip
          ? Offset(bounds.right - 12, bounds.center.dy)
          : bounds.topLeft + const Offset(8, 100);
      final finger = await tester.startGesture(start);
      await finger.moveBy(
        style == ReaderStyle.pageFlip
            ? const Offset(-24, 0)
            : const Offset(0, -24),
      );
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await finger.moveBy(
          style == ReaderStyle.pageFlip
              ? Offset(-bounds.width * .72 / 12, 0)
              : Offset(0, -bounds.height * .65 / 12),
        );
        await frames(1, '${style.name} gesture');
      }
      await finger.up();
      await frames(26, '${style.name} settlement updates wheel');
      agree();
      expect(current(), 6);
      await capture(
        'existing engine and wheel agree',
        screenshot: 'engine_settled',
      );

      if (comic) {
        final source = magnifier.target(ComicTextKind.caption);
        final sourceRect = tester.getRect(source);
        final lensFinger = await magnifier.dragTo(tester, source);
        await frames(10, 'floating magnifier reading caption');
        expect(find.byType(ComicLiquidLens), findsOneWidget);
        expect(tester.getRect(source), sourceRect);
        await capture(
          'magnifier works with wheel below artwork',
          screenshot: 'magnifier',
        );
        await lensFinger.up();
        await frames(6, 'magnifier released');
        await tester.tap(find.byKey(magnifier.handle));
        await frames(5, 'artwork zoom enabled');
        expect(magnifier.artworkViewer(tester).scaleEnabled, isTrue);
        await tester.tap(number(8));
        await frames(14, 'wheel selection safely exits artwork zoom');
        agree();
        expect(
          magnifier.artworkViewer(tester).transformationController!.value,
          Matrix4.identity(),
        );
      }
      expect(tester.takeException(), isNull);
      await tester.runAsync(
        () => File(
          '$output/${stem}_trace.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(records)),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }, timeout: const Timeout(Duration(minutes: 8)));
  }
}
