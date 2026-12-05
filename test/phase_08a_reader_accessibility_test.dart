import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/layered_manuscript_review_test.dart' show warm;
import '../tool/phase_03a_reader_review_test.dart' show capture, root;
import 'color_theme_test.dart' show initialize;
import 'reader_page_wheel_readers_test.dart' show settleReader;

const before = bool.fromEnvironment('BALNADU_READER_CHROME_BASELINE');

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final (locale, width, scale) in [
    (LanguageService.hindi, 320.0, 2.3),
    (LanguageService.kannada, 360.0, 2.0),
    (LanguageService.english, 390.0, 1.0),
  ]) {
    for (final comic in [false, true]) {
      final medium = comic ? 'comic' : 'storybook';
      final label = '${locale.languageCode}-$medium';
      testWidgets('$medium reader chrome fits at $width and $scale text', (
        tester,
      ) async {
        final theme = await initialize();
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        if (!comic) {
          Get.find<ProgressService>().saveReaderPosition('bahubali', 3);
        }
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 844);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          GetMaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            translations: AppTranslations(),
            theme: AppTheme.forLocale(locale, theme.activePalette),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
            home: RepaintBoundary(
              key: boundary,
              child: comic ? ComicReaderScreen() : StoryReaderScreen(),
            ),
          ),
        );
        if (root.isNotEmpty) await warm(tester);
        await settleReader(tester);
        if (root.isNotEmpty) {
          await capture(tester, boundary, 'screenshots/$label.png');
        }

        final header = find.byType(FloatingPageHeader);
        final back = find
            .descendant(of: header, matching: find.byType(RoundGlassBackButton))
            .first;
        final title = find.byKey(
          ValueKey(comic ? 'comic_header_title' : 'story_reader_header_title'),
        );
        final titleParagraph = tester.renderObject<RenderParagraph>(title);
        final wheel = find.byType(ReaderPageWheel);
        final view = comic
            ? find.byType(ComicMagnifierViewingArea)
            : find.byType(PageFlipView);
        final viewRect = tester.getRect(view);
        final titleRect = tester.getRect(title);
        final wheelRect = tester.getRect(wheel);
        final pageGap = wheelRect.top - viewRect.bottom;
        final titleScale = titleParagraph.getTransformTo(null).entry(0, 0);
        if (before) {
          debugPrint(
            '$label title $titleRect, scale $titleScale, page gap $pageGap',
          );
        } else {
          expect(
            titleParagraph.text.toPlainText(),
            storyForId('bahubali').displayTitle,
          );
          expect(titleRect.bottom, lessThanOrEqualTo(viewRect.top));
          expect(pageGap, inInclusiveRange(0, 35));
          if (scale >= 2) {
            expect(titleRect.width, greaterThan(width - 45));
            expect(titleScale, closeTo(1, .001));
            expect(titleParagraph.didExceedMaxLines, isFalse);
          }
        }
        expect(tester.getSize(back), const Size(50, 50));
        final next = find.bySemanticsLabel('next'.tr).last;
        expect(tester.getSize(next).shortestSide, greaterThanOrEqualTo(48));
        await tester.tap(next);
        await settleReader(tester);
        expect(
          tester.widget<ReaderPageWheel>(wheel).currentPage,
          comic ? 1 : 4,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
