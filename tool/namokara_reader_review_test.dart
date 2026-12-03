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
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';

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
  _finalPageAndTitleReviews();
}

void _finalPageAndTitleReviews() {
  for (final locale in LanguageService.supported) {
    for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
      for (final size in _viewports.take(4)) {
        final folder =
            '.codex-review/namokara-page-8-and-titles/${locale.languageCode}-${mode.name}-${size.width.toInt()}';
        testWidgets(
          'page 8 and titles ${locale.languageCode} ${mode.name} ${size.width}',
          (tester) async {
            final theme = await initialize();
            Get.locale = locale;
            Get.find<LanguageService>().currentLocale.value = locale;
            theme.setMode(mode);
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final progress = Get.find<ProgressService>();
            final story = storyForId(_id);
            final pages = comicPagesForStory(_id);

            Future<GlobalKey> mount(Widget child) async {
              final key = GlobalKey();
              await tester.pumpWidget(
                GetMaterialApp(
                  debugShowCheckedModeBanner: false,
                  locale: locale,
                  translations: AppTranslations(),
                  theme: theme.themeData,
                  home: RepaintBoundary(key: key, child: child),
                ),
              );
              await settleReader(tester);
              return key;
            }

            progress.saveComicPosition(_id, 6);
            final comic = await mount(ComicReaderScreen(storyId: _id));
            _expectTitle(tester, 'comic_header_title', story.displayTitle);
            if (locale == LanguageService.kannada && size.width == 320) {
              expect(
                tester
                    .widget<Text>(
                      find.byKey(const ValueKey('comic_header_title')),
                    )
                    .softWrap,
                isFalse,
              );
            }
            expect(Get.find<ComicController>().currentPage.value, 6);
            await _waitForArt(tester, pages[6].imagePath);
            if (size.width == 390) {
              await _capture(tester, comic, '$folder/page-7.png');
            }
            await tester.tap(find.bySemanticsLabel('next'.tr));
            await settleReader(tester);
            expect(progress.comicPosition(_id), 7);
            await _waitForArt(tester, pages.last.imagePath);

            final art = tester.getRect(
              find.byKey(ValueKey(pages.last.imagePath)),
            );
            for (final (i, panel) in pages.last.panels.indexed) {
              final caption = find.text(panel.captions.single);
              expect(caption, findsOneWidget);
              final box = tester.getRect(caption);
              final zone = panel.captionSafeZone!;
              final height = art.height / 2;
              final pocket = Rect.fromLTWH(
                art.left + zone.left * art.width,
                art.top + (i + zone.top) * height,
                zone.width * art.width,
                zone.height * height,
              ).inflate(.2);
              expect(pocket.contains(box.topLeft), isTrue);
              expect(pocket.contains(box.bottomRight), isTrue);
              final paragraph = tester.renderObject<RenderParagraph>(caption);
              expect(paragraph.didExceedMaxLines, isFalse);
              final renderedFontSize =
                  paragraph.text.style!.fontSize! *
                  (paragraph.localToGlobal(const Offset(0, 1)) -
                          paragraph.localToGlobal(Offset.zero))
                      .distance;
              expect(
                renderedFontSize,
                greaterThanOrEqualTo(8.5),
                reason: 'Panel ${i + 1} should remain readable',
              );
            }
            expect(tester.takeException(), isNull);
            await _capture(tester, comic, '$folder/page-8.png');
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            Get.delete<ComicController>(force: true);

            if (size.width != 390) return;
            final hombucha = storyForId('padmavathi_hombucha');
            progress.saveReaderPosition(hombucha.id, 1);
            final home = await mount(HomeScreen());
            expect(
              find.widgetWithText(HomeContinuationCard, story.displayTitle),
              findsOneWidget,
            );
            expect(
              find.widgetWithText(HomeContinuationCard, hombucha.displayTitle),
              findsOneWidget,
            );
            final scroll = tester
                .state<ScrollableState>(
                  find
                      .descendant(
                        of: find.byKey(const ValueKey('home_scroll')),
                        matching: find.byType(Scrollable),
                      )
                      .first,
                )
                .position;
            scroll.jumpTo(scroll.maxScrollExtent);
            await tester.pumpAndSettle();
            for (final entry in [hombucha, story]) {
              expect(
                find.widgetWithText(HomeLandscapeStoryCard, entry.displayTitle),
                findsOneWidget,
              );
              await _waitForArt(tester, entry.coverImagePath);
            }
            await _capture(tester, home, '$folder/home.png');
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();

            for (final entry in [hombucha, story]) {
              final detail = await mount(
                BahubaliDetailScreen(storyOverride: entry),
              );
              _expectTitle(
                tester,
                'story_detail_appbar_title',
                entry.displayTitle,
              );
              _expectTitle(tester, 'story_detail_heading', entry.title);
              await _waitForArt(tester, storyDetailHeroPath(entry));
              await _capture(tester, detail, '$folder/${entry.id}-detail.png');
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              progress.clearReaderPosition(entry.id);
              final prose = await mount(StoryReaderScreen(storyId: entry.id));
              _expectTitle(
                tester,
                'story_reader_header_title',
                entry.displayTitle,
              );
              expect(find.text(entry.title), findsOneWidget);
              await _waitForArt(tester, entry.pages.first.imagePath);
              await _capture(
                tester,
                prose,
                '$folder/${entry.id}-story-cover.png',
              );
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              Get.delete<ReaderController>(force: true);
              progress.clearComicPosition(entry.id);
              final cover = await mount(ComicReaderScreen(storyId: entry.id));
              _expectTitle(tester, 'comic_header_title', entry.displayTitle);
              await _waitForArt(
                tester,
                comicPagesForStory(entry.id).first.imagePath,
              );
              expect(find.text(entry.title), findsOneWidget);
              await _capture(
                tester,
                cover,
                '$folder/${entry.id}-comic-cover.png',
              );
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              Get.delete<ComicController>(force: true);
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

void _expectTitle(WidgetTester tester, String key, String text) {
  final finder = find.byKey(ValueKey(key));
  expect(tester.widget<Text>(finder).data, text);
  expect(
    tester.renderObject<RenderParagraph>(finder).didExceedMaxLines,
    isFalse,
  );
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
