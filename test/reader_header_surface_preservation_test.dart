// Real reader geometry, preserved while only the floating header material changes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;
import 'reader_page_wheel_readers_test.dart' show settleReader;

const _phase = String.fromEnvironment(
  'READER_HEADER_PHASE',
  defaultValue: 'after',
);
const _fixture = 'test/fixtures/reader_header_surface_geometry.json';
final _traces = <String, Object?>{};

List<double> _bounds(WidgetTester tester, Finder finder) {
  final r = tester.getRect(finder);
  return [r.left, r.top, r.width, r.height];
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final width in [320.0, 390.0, 800.0]) {
    for (final style in ReaderStyle.values) {
      for (final comic in [false, true]) {
        for (final dark in [false, true]) {
          final id =
              '${comic ? 'comic' : 'story'}_${style.name}_${width.toInt()}_${dark ? 'dark' : 'light'}';
          testWidgets('reader surface geometry $id', (tester) async {
            final theme = await initialize();
            theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
            Get.find<SettingsService>().setReaderStyle(style);
            Get.locale = LanguageService.english;
            Get.find<LanguageService>().currentLocale.value =
                LanguageService.english;
            tester.view.physicalSize = Size(width, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await tester.pumpWidget(
              GetMaterialApp(
                theme: theme.themeData,
                locale: LanguageService.english,
                translations: AppTranslations(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(top: 24, bottom: 16),
                  ),
                  child: child!,
                ),
                home: comic ? ComicReaderScreen() : StoryReaderScreen(),
              ),
            );
            await settleReader(tester);
            final header = find.byType(FloatingPageHeader);
            final back = find
                .descendant(
                  of: header,
                  matching: find.byType(RoundGlassBackButton),
                )
                .first;
            final title = find.byKey(
              ValueKey(
                comic ? 'comic_header_title' : 'story_reader_header_title',
              ),
            );
            final engine = find.byType(
              style == ReaderStyle.pageFlip ? PageFlipView : VerticalFlowView,
            );
            final wheel = find.byType(ReaderPageWheel);
            final next = find.bySemanticsLabel('Next').last;
            final previous = find.bySemanticsLabel('Previous');
            final geometry = <String, Object?>{
              'engine': _bounds(tester, engine),
              'wheel': _bounds(tester, wheel),
              'back': _bounds(tester, back),
              'next': _bounds(tester, next),
              'previous_initially_available': previous.evaluate().isNotEmpty,
              if (previous.evaluate().isNotEmpty)
                'previous': _bounds(tester, previous.last),
              if (comic)
                'art_frame': _bounds(
                  tester,
                  find.byKey(const ValueKey('comic_page_frame')),
                ),
              if (comic)
                'magnifier_viewport': _bounds(
                  tester,
                  find.byType(ComicMagnifierViewingArea),
                ),
              if (comic)
                'magnifier_handle': _bounds(
                  tester,
                  find.byKey(const ValueKey('comic_magnifier_button')),
                ),
            };
            expect(tester.getSize(back), const Size(50, 50));
            expect(tester.getRect(back).top, greaterThanOrEqualTo(24));
            expect(
              tester.getRect(title).overlaps(tester.getRect(back)),
              isFalse,
            );
            expect(tester.getCenter(title).dx, closeTo(width / 2, .01));
            expect(
              tester.getRect(wheel).top,
              greaterThanOrEqualTo(tester.getRect(engine).bottom),
            );
            expect(find.byType(AppBar), findsNothing);
            expect(tester.widget<ReaderPageWheel>(wheel).currentPage, 0);
            _traces[id] = geometry;
            await tester.tap(next);
            await settleReader(tester);
            expect(tester.widget<ReaderPageWheel>(wheel).currentPage, 1);
            expect(previous, findsOneWidget);
            geometry['previous_on_second_page'] = _bounds(
              tester,
              previous.last,
            );
            await tester.tap(previous.last);
            await settleReader(tester);
            expect(tester.widget<ReaderPageWheel>(wheel).currentPage, 0);
            expect(_bounds(tester, engine), geometry['engine']);
            expect(_bounds(tester, wheel), geometry['wheel']);
            if (comic) {
              await tester.tap(find.byKey(const ValueKey('comic_header_more')));
              await settleReader(tester);
              expect(
                find.byKey(const ValueKey('comic_more_menu')),
                findsOneWidget,
              );
              await tester.binding.handlePopRoute();
              await settleReader(tester);
              expect(
                find.byKey(const ValueKey('comic_more_menu')),
                findsNothing,
              );
            }
            if (_phase != 'before') {
              final baseline =
                  jsonDecode(File(_fixture).readAsStringSync())
                      as Map<String, dynamic>;
              expect(
                geometry,
                baseline[id],
                reason:
                    'Header material must not move the reader, wheel, artwork or magnifier.',
              );
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          });
        }
      }
    }
  }
  tearDownAll(() {
    if (_phase == 'before') {
      File(
        _fixture,
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(_traces));
    }
    final output = File(
      '.codex-review/liquid_glass_top_headers/reader_geometry_$_phase.json',
    );
    output.parent.createSync(recursive: true);
    output.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(_traces),
    );
  });
}
