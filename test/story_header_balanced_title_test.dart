import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;

const _storyIds = [
  'shravanabelagola',
  'bahubali',
  'parshvanath',
  'sukumaraswami',
  'chanakya_muni',
  'gajakumara_muni',
  'chilataputra',
  'vidyucchora',
];

void main() {
  setUp(loadFonts);
  testWidgets('localized story headers fit without orphaned title fragments', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(Get.reset);
    Get.testMode = true;

    for (final width in [320.0, 360.0, 390.0, 412.0, 430.0, 800.0]) {
      tester.view.physicalSize = Size(width, 844);
      for (final locale in LanguageService.supported) {
        for (final scale in [1.0, 1.4]) {
          for (final storyId in _storyIds) {
            Get.locale = locale;
            final story = storyForId(storyId);
            await tester.pumpWidget(
              GetMaterialApp(
                translations: AppTranslations(),
                locale: locale,
                fallbackLocale: LanguageService.english,
                theme: AppTheme.forLocale(locale, AppPalette.light),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: FloatingPageHeader(
                        title: story.title,
                        balanceStoryTitle: true,
                        titleKey: const ValueKey('measured_title'),
                        backKey: const ValueKey('measured_back'),
                        trailing: const SizedBox(
                          key: ValueKey('measured_action'),
                          width: 50,
                          height: 50,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            final title = tester.widget<Text>(
              find.byKey(const ValueKey('measured_title')),
            );
            final bounds = tester.getRect(
              find.byKey(const ValueKey('measured_title')),
            );
            final back = tester.getRect(
              find.byKey(const ValueKey('measured_back')),
            );
            final action = tester.getRect(
              find.byKey(const ValueKey('measured_action')),
            );
            final caseName =
                '$storyId ${locale.languageCode} ${width}dp ${scale}x';
            expect(title.data, story.title, reason: caseName);
            expect(bounds.center.dx, closeTo(width / 2, .1), reason: caseName);
            expect(bounds.left, greaterThan(back.right), reason: caseName);
            expect(bounds.right, lessThan(action.left), reason: caseName);
            expect(
              bounds.height,
              lessThanOrEqualTo(68),
              reason: '$caseName font=${title.style?.fontSize} bounds=$bounds',
            );

            // Check the laid-out localized glyphs, not just widget data. A
            // non-null overflow property alone does not prove that text fits.
            final paragraph = tester.renderObject<RenderParagraph>(
              find.byKey(const ValueKey('measured_title')),
            );
            final painter = TextPainter(
              text: TextSpan(text: title.data, style: title.style),
              textDirection: TextDirection.ltr,
              textScaler: TextScaler.linear(scale),
              maxLines: title.maxLines,
              ellipsis: '…',
            )..layout(maxWidth: paragraph.size.width);
            final lines = painter.computeLineMetrics();
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason:
                  '$caseName titleRect=$bounds font=${title.style?.fontSize}',
            );
            expect(lines.length, lessThanOrEqualTo(2), reason: caseName);
            if (storyId == 'shravanabelagola' && lines.length == 2) {
              final shorter = lines[0].width < lines[1].width
                  ? lines[0].width
                  : lines[1].width;
              final longer = lines[0].width > lines[1].width
                  ? lines[0].width
                  : lines[1].width;
              expect(
                shorter / longer,
                greaterThanOrEqualTo(.42),
                reason:
                    'Shravanabelagola has a stranded final syllable: $caseName',
              );
            }
            painter.dispose();
            expect(tester.takeException(), isNull, reason: caseName);
          }
        }
      }
    }
  });
}
