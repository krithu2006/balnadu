// Opt-in captures of both production readers with bundled art and review fonts.
// flutter test tool/namokara_reader_review_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/reader_page_wheel_readers_test.dart' show settleReader;
import 'comic_floating_review_test.dart' show loadFonts;

const _id = 'namokara_mantra_mahime';
const _output = '.codex-review/namokara_mantra_mahime';
const _viewports = [
  Size(320, 700),
  Size(360, 800),
  Size(390, 844),
  Size(430, 932),
  Size(768, 1024),
  Size(1280, 900),
];

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final locale in LanguageService.supported) {
    for (final size in _viewports) {
      testWidgets('${locale.languageCode} at ${size.width.toInt()} dp', (
        tester,
      ) async {
        final theme = await initialize();
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final story = storyForId(_id);
        final comic = comicPagesForStory(_id);
        final mainDir = '$_output/${locale.languageCode}-${size.width.toInt()}';
        final progress = Get.find<ProgressService>();

        for (final isComic in [false, true]) {
          final key = GlobalKey();
          await tester.pumpWidget(
            GetMaterialApp(
              debugShowCheckedModeBanner: false,
              locale: locale,
              translations: AppTranslations(),
              theme: theme.themeData,
              home: RepaintBoundary(
                key: key,
                child: isComic
                    ? ComicReaderScreen(storyId: _id)
                    : StoryReaderScreen(storyId: _id),
              ),
            ),
          );
          await settleReader(tester);
          final header = find.byKey(
            ValueKey(
              isComic ? 'comic_header_title' : 'story_reader_header_title',
            ),
          );
          expect(
            tester.renderObject<RenderParagraph>(header).didExceedMaxLines,
            isFalse,
          );
          final pageCount = isComic ? comic.length : story.pages.length;
          for (var index = 0; index < pageCount; index++) {
            final label = '${isComic ? 'comic' : 'story'}-${index + 1}';
            if (isComic) {
              Get.find<ComicController>().jumpToPage(index);
            } else {
              Get.find<ReaderController>().jumpToPage(index);
            }
            await settleReader(tester);
            expect(
              isComic
                  ? progress.comicPosition(_id)
                  : progress.readerPosition(_id),
              index,
              reason: label,
            );
            final path = isComic
                ? comic[index].imagePath
                : story.pages[index].imagePath;
            if (path.isNotEmpty) await _waitForArt(tester, path);
            if (isComic && index > 0) {
              for (final panel in comic[index].panels) {
                final text =
                    panel.speechBubbles.singleOrNull?.line ??
                    panel.captions.single;
                expect(find.text(text), findsAtLeastNWidgets(1), reason: label);
              }
            }
            expect(tester.takeException(), isNull, reason: label);
            if (isComic || index == 0 || size.width == 390) {
              await _capture(tester, key, '$mainDir/$label.png');
            }
            if (!isComic &&
                index == 1 &&
                size.width == 320 &&
                locale.languageCode == 'en') {
              final prose = find.byKey(
                const ValueKey('living_story_scroll_surface_1'),
              );
              final scroll = tester.state<ScrollableState>(
                find.descendant(of: prose, matching: find.byType(Scrollable)),
              );
              expect(scroll.position.maxScrollExtent, greaterThan(0));
              await tester.drag(prose, const Offset(0, -180));
              await tester.pumpAndSettle();
              expect(scroll.position.pixels, greaterThan(0));
              expect(progress.readerPosition(_id), 1);
            }
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });
    }
  }
}

Future<void> _waitForArt(WidgetTester tester, String path) async {
  final images = find.byWidgetPredicate((widget) {
    if (widget is! Image) return false;
    final provider = widget.image;
    return switch (provider) {
      AssetImage(:final assetName) => assetName == path,
      ResizeImage(imageProvider: AssetImage(:final assetName)) =>
        assetName == path,
      _ => false,
    };
  });
  for (var attempt = 0; attempt < 30; attempt++) {
    final raw = find.descendant(of: images, matching: find.byType(RawImage));
    if (tester
        .widgetList<RawImage>(raw)
        .any((widget) => widget.image != null)) {
      return;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 70)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  fail('Decoded artwork was not visible for $path');
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final repaint =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final frame = await repaint.toImage();
    final data = await frame.toByteData(format: ui.ImageByteFormat.png);
    frame.dispose();
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}
