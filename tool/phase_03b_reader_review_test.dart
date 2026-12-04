import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root, phase;

Finder key(String value) => find.byKey(ValueKey(value));

Finder textTarget(ComicTextKind kind) =>
    find.byWidgetPredicate((w) => w is ComicMagnifierTarget && w.kind == kind);

Future<void> settleArtwork(WidgetTester tester) async {
  await tester.pump();
  await waitAssets(tester);
  await tester.pump(const Duration(milliseconds: 380));
}

void main() {
  if (root.isEmpty || !{'before', 'after'}.contains(phase)) {
    throw StateError('Set BALNADU review flags.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final name in [
    'dialogue',
    'long-dialogue',
    'kannada-dark',
    'hindi',
    'story-completion',
    'comic-completion',
    'reduced-completion',
  ]) {
    testWidgets('$phase production reader $name', (tester) async {
      final theme = await initialize();
      final locale = switch (name) {
        'kannada-dark' => LanguageService.kannada,
        'hindi' || 'reduced-completion' => LanguageService.hindi,
        _ => LanguageService.english,
      };
      final long = name == 'long-dialogue';
      final reduced = name == 'reduced-completion';
      final completion = name.endsWith('completion');
      final comic = !completion || name == 'comic-completion';
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(
        name == 'kannada-dark' ? AppThemeMode.dark : AppThemeMode.light,
      );
      final progress = Get.find<ProgressService>();
      progress.earnedBadgeIds.add('first_comic');
      if (long) {
        await Get.find<SettingsService>().saveComicMagnifierDock(
          const ComicMagnifierDock(normalizedY: .9),
        );
      }
      final boundary = GlobalKey();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(long || reduced ? 320 : 390, 810);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      if (comic) {
        progress.saveComicPosition(
          'bahubali',
          completion
              ? 13
              : long
              ? 5
              : 1,
        );
      }
      final reader = comic ? ComicReaderScreen() : StoryReaderScreen();
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                long
                    ? 2.3
                    : reduced
                    ? 1.7
                    : 1,
              ),
              accessibleNavigation: reduced,
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: reader,
        ),
      );
      if (completion && !comic) {
        final controller = Get.find<ReaderController>();
        controller.jumpToPage(controller.pageCount - 1);
      }
      await settleArtwork(tester);

      Future<void> picture(String path) => capture(tester, boundary, path);
      Future<void> frames(String sequence, List<int> steps) async {
        for (final (index, milliseconds) in steps.indexed) {
          await tester.pump(Duration(milliseconds: milliseconds));
          await picture(
            'frames/$sequence/${index.toString().padLeft(2, '0')}.png',
          );
        }
      }

      if (completion) {
        await tester.tap(
          find.byIcon(Icons.auto_awesome_rounded).hitTestable().last,
        );
        await tester.pump();
        if (phase == 'after' && name == 'story-completion') {
          await frames('completion', [0, 80, 100, 120, 160, 200, 210, 240]);
        }
        await tester.pump(const Duration(milliseconds: 1150));
        if (phase == 'before') {
          await tester.pump(const Duration(milliseconds: 500));
        }
        if (phase == 'after') {
          expect(find.text('reader_completion_title'.tr), findsOneWidget);
        }
        await picture('screenshots/$phase/$name.png');
      } else {
        final dialogue = textTarget(ComicTextKind.dialogue).first;
        final original = tester.widget<ComicMagnifierTarget>(dialogue);
        if (name == 'dialogue') {
          await picture('screenshots/$phase/full-comic.png');
        }
        if (phase == 'before') {
          final gesture = await tester.startGesture(
            tester.getCenter(key('comic_magnifier_button')),
          );
          await gesture.moveTo(tester.getCenter(dialogue));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 430));
          if (!long) expect(key('comic_liquid_lens'), findsOneWidget);
          await picture('screenshots/$phase/$name.png');
          await gesture.up();
        } else {
          await tester.tap(dialogue);
          if (name == 'dialogue') {
            await frames('magnifier-open', [0, 32, 44, 48, 48, 48]);
          }
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
          final card = key('comic_reading_passage');
          expect(
            find.descendant(of: card, matching: find.text(original.text)),
            findsOneWidget,
          );
          await picture('screenshots/$phase/$name.png');
          if (name == 'dialogue') {
            final second = textTarget(ComicTextKind.dialogue).last;
            await frames('magnifier-switch', [0]);
            await tester.tap(second);
            for (final (index, delay) in [0, 100, 150, 250].indexed) {
              await tester.pump(Duration(milliseconds: delay));
              await picture('frames/magnifier-switch/0${index + 1}.png');
            }
            final switched = tester.widget<ComicMagnifierTarget>(second);
            expect(
              find.descendant(of: card, matching: find.text(switched.text)),
              findsOneWidget,
            );
            await tester.tap(key('comic_reading_close'));
            await frames('magnifier-dismiss', [0, 32, 36, 36, 36, 36]);
            await settleArtwork(tester);
            expect(card, findsNothing);
            await picture(
              'screenshots/regression/full-comic-after-dismiss.png',
            );
          } else if (long) {
            final scroll = find.descendant(
              of: card,
              matching: find.byType(Scrollable),
            );
            final position = tester.state<ScrollableState>(scroll).position;
            expect(position.maxScrollExtent, greaterThan(0));
            await tester.drag(scroll, const Offset(0, -110));
            await tester.pump(const Duration(milliseconds: 300));
            expect(position.pixels, greaterThan(0));
            await picture('screenshots/regression/long-dialogue-scrolled.png');
          }
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
