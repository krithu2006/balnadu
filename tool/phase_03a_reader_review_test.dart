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
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const root = String.fromEnvironment('BALNADU_REVIEW_ROOT');
const phase = String.fromEnvironment('BALNADU_REVIEW_PHASE');
Finder key(String value) => find.byKey(ValueKey(value));

void main() {
  if (root.isEmpty || !{'before', 'after'}.contains(phase)) {
    throw StateError('Set BALNADU review flags.');
  }
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final name in [
    'bahubali-featured',
    'shravanabelagola-featured',
    'landscape-featured',
    'detail',
    'detail-portrait',
    'storybook-four-three',
    'storybook',
    'comic',
    'hindi-large',
    'kannada-dark',
  ]) {
    testWidgets('reader $phase $name', (tester) async {
      final theme = await initialize();
      final locale = name == 'hindi-large'
          ? LanguageService.hindi
          : name == 'kannada-dark'
          ? LanguageService.kannada
          : LanguageService.english;
      Get.find<LanguageService>().currentLocale.value = locale;
      theme.setMode(
        name == 'kannada-dark' ? AppThemeMode.dark : AppThemeMode.light,
      );
      final progress = Get.find<ProgressService>();
      final story = storyForId(
        name == 'storybook-four-three' ? 'parshvanath' : 'bahubali',
      );
      final illustrated = story.pages.indexWhere(
        (page) => name == 'storybook-four-three'
            ? page.imagePath.endsWith('/page_09.jpg')
            : page.imagePath.isNotEmpty,
      );
      if (name == 'shravanabelagola-featured' || name == 'detail') {
        progress.saveComicPosition('bahubali', 4);
      }
      if (name == 'storybook' ||
          name == 'hindi-large' ||
          name == 'storybook-four-three') {
        progress.saveReaderPosition(story.id, illustrated);
      }
      if (name == 'comic' || name == 'kannada-dark') {
        progress.saveComicPosition(story.id, 1);
      }
      final boundary = GlobalKey();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(name == 'hindi-large' ? 320 : 390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: AppTheme.forLocale(locale, theme.activePalette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(name == 'hindi-large' ? 1.6 : 1),
              disableAnimations: name == 'hindi-large',
              accessibleNavigation: name == 'hindi-large',
            ),
            child: RepaintBoundary(key: boundary, child: child!),
          ),
          home: switch (name) {
            'detail' => const BahubaliDetailScreen(),
            'detail-portrait' => BahubaliDetailScreen(
              storyOverride: storyForId('shravanabelagola'),
            ),
            'storybook-four-three' => StoryReaderScreen(storyId: story.id),
            'storybook' || 'hindi-large' => StoryReaderScreen(),
            'comic' || 'kannada-dark' => ComicReaderScreen(),
            'landscape-featured' => HomeScreen(
              storyCatalog: () => [storyForId('bhaktamara_stotra')],
            ),
            _ => HomeScreen(),
          },
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 90));
      }
      await waitAssets(tester);
      await capture(tester, boundary, 'screenshots/$phase/$name.png');
      if (name == 'bahubali-featured') {
        final scroll = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        scroll.jumpTo(535);
        await tester.pumpAndSettle();
        await waitAssets(tester);
        await capture(tester, boundary, 'screenshots/$phase/explore.png');
        Get.find<HomeController>().changeTab(1);
        await tester.pumpAndSettle();
        await waitAssets(tester);
        await capture(tester, boundary, 'screenshots/$phase/search.png');
      }
      if (name == 'storybook') {
        final wheel = key('reader_page_wheel');
        final gesture = await tester.startGesture(tester.getCenter(wheel));
        await gesture.moveBy(const Offset(-50, 0));
        await tester.pump(const Duration(milliseconds: 32));
        await capture(tester, boundary, 'screenshots/$phase/page-selector.png');
        await gesture.cancel();
        await tester.pumpAndSettle();
        final area = tester.getRect(find.byType(StoryReaderScreen));
        final turn = await tester.startGesture(
          Offset(area.right - 32, area.height * .35),
        );
        for (var i = 0; i < 8; i++) {
          await turn.moveBy(const Offset(-14, 0));
          await tester.pump(const Duration(milliseconds: 40));
          if (phase == 'after') {
            await capture(
              tester,
              boundary,
              'frames/story/${i.toString().padLeft(3, '0')}.png',
            );
          }
        }
        await capture(tester, boundary, 'screenshots/$phase/page-turn.png');
        await turn.cancel();
        await tester.pumpAndSettle();
      }
      if (name == 'comic') {
        final lens = key('comic_magnifier_button');
        final dialogue = find
            .byWidgetPredicate(
              (w) =>
                  w is ComicMagnifierTarget && w.kind == ComicTextKind.dialogue,
            )
            .first;
        if (dialogue.evaluate().isNotEmpty) {
          final gesture = await tester.startGesture(tester.getCenter(lens));
          await gesture.moveBy(const Offset(-55, 45));
          await tester.pump(const Duration(milliseconds: 90));
          await gesture.moveTo(tester.getCenter(dialogue));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 420));
          await capture(tester, boundary, 'screenshots/$phase/magnifier.png');
          await gesture.up();
          await tester.pump(const Duration(milliseconds: 350));
        }
        final art = tester.getRect(key('comic_page_frame'));
        final turn = await tester.startGesture(
          Offset(art.right - 14, art.center.dy),
        );
        for (var i = 0; i < 8; i++) {
          await turn.moveBy(const Offset(-14, 0));
          await tester.pump(const Duration(milliseconds: 40));
          if (phase == 'after') {
            await capture(
              tester,
              boundary,
              'frames/comic/${i.toString().padLeft(3, '0')}.png',
            );
          }
        }
        await capture(tester, boundary, 'screenshots/$phase/comic-turn.png');
        await turn.cancel();
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$root/$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
