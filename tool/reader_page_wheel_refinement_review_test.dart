// Still captures of the production readers for the footer visual refinement.
// Run before and after with --dart-define=READER_WHEEL_STAGE=before|after.
// The before stage must run against the baseline reader sources; the define
// selects the output folder, not a different implementation.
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
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/reader_page_wheel_readers_test.dart' show settleReader;
import 'comic_floating_review_test.dart' show loadFonts;
import 'layered_manuscript_review_test.dart' show warm;

const stage = String.fromEnvironment(
  'READER_WHEEL_STAGE',
  defaultValue: 'after',
);
const output = '.codex-review/page_wheel_refinement';

void main() {
  setUp(loadFonts);
  setUp(() => debugDisableShadows = false);
  tearDown(() => debugDisableShadows = true);
  tearDown(Get.reset);
  for (final comic in [false, true]) {
    for (final config in [
      ('kn', true, 390.0, AppColorTheme.peacock, ReaderStyle.pageFlip),
      ('hi', false, 320.0, AppColorTheme.peacock, ReaderStyle.verticalFlow),
      ('en', false, 320.0, AppColorTheme.signature, ReaderStyle.pageFlip),
    ]) {
      final stem =
          '${comic ? 'comic' : 'story'}_${config.$1}_${config.$2 ? 'dark' : 'light'}_${config.$3.toInt()}_${config.$4.name}';
      testWidgets('$stage $stem', (tester) async {
        final theme = await initialize();
        final locale = Locale(config.$1);
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.find<SettingsService>().setReaderStyle(config.$5);
        theme.setColorTheme(config.$4);
        theme.setMode(config.$2 ? AppThemeMode.dark : AppThemeMode.light);
        final progress = Get.find<ProgressService>();
        progress.saveReaderPosition('chanakya_muni', 19);
        progress.saveComicPosition('chanakya_muni', 19);
        tester.view.physicalSize = Size(config.$3, 844);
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
                  ? ComicReaderScreen(storyId: 'chanakya_muni')
                  : StoryReaderScreen(storyId: 'chanakya_muni'),
            ),
          ),
        );
        if (comic || find.byType(Image).evaluate().isNotEmpty) {
          await warm(tester);
        }
        await settleReader(tester);
        final current = comic
            ? Get.find<ComicController>().currentPage.value
            : Get.find<ReaderController>().currentPage.value;
        expect(current, 19);
        expect(tester.takeException(), isNull);
        final wheel = tester.getRect(find.byType(ReaderPageWheel));
        final viewport = tester.getRect(
          find.byKey(const ValueKey('reader_page_wheel_scroll')),
        );
        final caption = tester.widget<Text>(
          find.byKey(
            ValueKey(comic ? 'comic_page_number' : 'reader_page_wheel_caption'),
          ),
        );
        if (stage == 'after') {
          final selection = tester.getRect(
            find.byKey(const ValueKey('reader_page_wheel_selection')),
          );
          final counter = tester.getRect(
            find.byKey(const ValueKey('reader_page_wheel_counter')),
          );
          expect(viewport.width, inInclusiveRange(150, 180));
          expect(viewport.height, 48);
          expect(selection.height, 42);
          expect(selection.center.dx, closeTo(viewport.center.dx, .001));
          expect(counter.height, inInclusiveRange(34, 40));
          expect(counter.top - viewport.bottom, closeTo(8, .001));
        }
        await tester.runAsync(() async {
          final directory = Directory('$output/$stage');
          await directory.create(recursive: true);
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          await File(
            '${directory.path}/$stem.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          await File('${directory.path}/$stem.json').writeAsString(
            const JsonEncoder.withIndent('  ').convert({
              'reader': comic ? 'comic' : 'story',
              'language': config.$1,
              'theme': config.$4.name,
              'brightness': config.$2 ? 'dark' : 'light',
              'width': config.$3,
              'currentPage': current + 1,
              'caption': caption.data,
              'wheel': {'width': viewport.width, 'height': viewport.height},
              'footer': {'top': wheel.top, 'bottom': wheel.bottom},
            }),
          );
        });
        debugDisableShadows = true;
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
