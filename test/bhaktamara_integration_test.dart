import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/bhaktamara_story.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/models/comic_page.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/home_all_stories_spring_review_test.dart' show waitAssets;
import '../tool/phase_03a_reader_review_test.dart' show capture, root;
import 'phase_06a_notifications_ui_test.dart' show mount;
import 'reader_page_wheel_readers_test.dart' show settleReader;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  test('the pending Comic quiz uses the visible Namamala fact', () {
    for (final (code, book, fact) in [
      ('kn', 'ನಾಮಮಾಲೆ', 'ಕಂಠಪಾಠ'),
      ('en', 'Namamala', 'by heart'),
      ('hi', 'नाममाला', 'याद थे'),
    ]) {
      Get.locale = Locale(code);
      final captions = bhaktamaraComicPages().first.bottom!.captions.join(' ');
      final questions = phase09cReviewQuizForStory(
        bhaktamaraId,
        variant: QuizVariant.comic,
        language: code,
      );
      expect(questions, hasLength(8));
      expect(questions.every((question) => question.isPreview), isTrue);
      final matching = questions.singleWhere(
        (question) => question.type == QuizQuestionType.matching,
      );
      expect(matching.correctPairs['child'], 'book');
      for (final copy in [captions, matching.rightItems['book']!]) {
        expect(copy, contains(book));
        expect(copy, contains(fact));
      }
    }
  });

  test(
    'catalogue and localized readers agree on all supplied asset identities',
    () {
      expect(
        allStories().where((story) => story.id == bhaktamaraId),
        hasLength(1),
      );
      final baseline = bhaktamaraStory();
      final paths = baseline.pages.map((page) => page.imagePath).toList();
      expect(paths, hasLength(17));
      expect(
        paths[12],
        isEmpty,
      ); // Ahimsa instruction has no dedicated illustration.
      expect(
        paths[13],
        endsWith('/story/12.jpg'),
      ); // The illustrated royal apology.
      expect(paths[14], endsWith('/story/13.jpg'));
      expect(paths[15], isEmpty); // Moral.
      expect(quizForStory(bhaktamaraId), isEmpty);
      for (final locale in LanguageService.supported) {
        Get.locale = locale;
        final story = storyForId(bhaktamaraId);
        expect(story.language, locale.languageCode);
        expect(story.pages.map((p) => p.imagePath), paths);
        expect(story.pages.every((p) => p.text.isNotEmpty), isTrue);
        final comics = comicPagesForStory(story.id);
        expect(comics, hasLength(story.comicPageCount));
        expect(comics, hasLength(7));
        for (final page in comics) {
          expect(page.integratedLettering, isTrue);
          expect(page.panels, hasLength(2));
          expect(
            page.panels.first.heightWeight + page.panels.last.heightWeight,
            1000,
          );
          expect(
            page.panels.every(
              (p) =>
                  p.captions.length + p.speechBubbles.length >= 1 &&
                  p.captionZones.length == p.captions.length &&
                  p.captions.every((text) => text.trim().isNotEmpty) &&
                  p.speechBubbles.every(
                    (bubble) => bubble.line.trim().isNotEmpty,
                  ),
            ),
            isTrue,
          );
        }
        expect(
          comics
              .expand((page) => page.panels)
              .expand((panel) => panel.speechBubbles),
          hasLength(2),
        );
      }
    },
  );

  for (final (locale, width, dark) in [
    ('kn', 320.0, false),
    ('en', 360.0, false),
    ('hi', 430.0, true),
  ]) {
    testWidgets('readers and in-panel lettering at $locale ${width.toInt()} dp', (
      tester,
    ) async {
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary: boundary,
        code: locale,
        width: width,
        dark: dark,
      );
      final name = '$locale-${width.toInt()}';
      Future<void> screenshot(String suffix) async {
        if (root.isNotEmpty) {
          await capture(tester, boundary, 'screenshots/$name-$suffix.png');
        }
      }

      final story = storyForId(bhaktamaraId);
      final progress = Get.find<ProgressService>();
      Get.to<void>(
        () => Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: HomeLandscapeStoryCard(
              story: story,
              started: false,
              onTap: () {},
            ),
          ),
        ),
      );
      await settleReader(tester);
      await waitAssets(tester);
      await screenshot('explore');
      Get.back<void>();
      await settleReader(tester);

      final search = Get.isRegistered<SearchTabController>()
          ? Get.find<SearchTabController>()
          : Get.put(SearchTabController());
      search.query.value = story.shortTitle!;
      search.selectedTags.add('Manatunga');
      Get.to<void>(() => const Scaffold(body: SearchTab()));
      await settleReader(tester);
      expect(find.text(story.displayTitle), findsWidgets);
      Get.back<void>();
      await settleReader(tester);

      Get.to<void>(() => BahubaliDetailScreen(storyOverride: story));
      await settleReader(tester);
      final dock = tester.getRect(find.byType(GlassNavCluster));
      for (final key in [
        'story_detail_read_story',
        'story_detail_read_comic',
      ]) {
        expect(
          tester.getRect(find.byKey(ValueKey(key))).bottom,
          lessThanOrEqualTo(dock.top),
        );
      }
      await waitAssets(tester);
      await screenshot('detail');
      await tester.tap(find.byKey(const ValueKey('story_detail_read_story')));
      await settleReader(tester);
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      final prose = Get.find<ReaderController>();
      for (final i in [0, 7, 12, 13, 15, 16]) {
        prose.jumpToPage(i);
        await settleReader(tester);
        expect(progress.readerPosition(bhaktamaraId), i);
        if (story.pages[i].imagePath.isNotEmpty) await waitAssets(tester);
        await screenshot('story-$i');
      }
      Get.back<void>();
      await settleReader(tester);
      await tester.tap(find.byKey(const ValueKey('story_detail_read_comic')));
      await settleReader(tester);
      final controller = Get.find<ComicController>();
      final pages = comicPagesForStory(bhaktamaraId);
      final undersized = <String>[];
      for (var index = 0; index < pages.length; index++) {
        controller.jumpToPage(index);
        await settleReader(tester);
        expect(progress.comicPosition(bhaktamaraId), index);
        expect(progress.readerPosition(bhaktamaraId), 16);
        await waitAssets(tester);
        final page = pages[index];
        Finder targetFor(int panelIndex) => find
            .byWidgetPredicate(
              (widget) =>
                  widget is ComicMagnifierTarget &&
                  widget.pageId == page.imagePath &&
                  widget.id.toString().startsWith(
                    '${page.imagePath}:$panelIndex:',
                  ),
            )
            .hitTestable();
        final painted = find.byKey(ValueKey(page.imagePath)).hitTestable();
        expect(painted, findsOneWidget);
        final image = tester.getRect(painted);
        expect(image.width / image.height, closeTo(page.aspectRatio, .01));
        final handle = find.byKey(const ValueKey('comic_magnifier_button'));
        final lensBounds = tester.getRect(handle);
        for (final (panelIndex, panel) in page.panels.indexed) {
          final pockets = <String, ComicOverlayZone>{
            for (final (i, zone) in panel.captionZones.indexed)
              'caption:$i': zone,
            for (final (i, bubble) in panel.speechBubbles.indexed)
              'dialogue:$i': bubble.safeZone!,
          };
          expect(targetFor(panelIndex), findsNWidgets(pockets.length));
          final boxes = <Rect>[];
          for (final entry in pockets.entries) {
            final id = '${page.imagePath}:$panelIndex:${entry.key}';
            final text = find
                .byWidgetPredicate(
                  (widget) => widget is ComicMagnifierTarget && widget.id == id,
                )
                .hitTestable();
            final zone = entry.value;
            final panelFinder = find.ancestor(
              of: text,
              matching: find.byType(ComicMagnifierPanel),
            );
            final bounds = tester.getRect(panelFinder);
            final pocket = Rect.fromLTWH(
              bounds.left + bounds.width * zone.left,
              bounds.top + bounds.height * zone.top,
              bounds.width * zone.width,
              bounds.height * zone.height,
            ).inflate(.75);
            final lettered = tester.getRect(text);
            expect(
              pocket.contains(lettered.topLeft) &&
                  pocket.contains(lettered.bottomRight),
              isTrue,
              reason: id,
            );
            expect(
              boxes.any((box) => box.overlaps(lettered)),
              isFalse,
              reason: 'Overlapping lettering: $id',
            );
            expect(
              lensBounds.overlaps(lettered),
              isFalse,
              reason: 'The lens control obscures lettering: $id',
            );
            boxes.add(lettered);
            final paragraph = find
                .descendant(of: text, matching: find.byType(RichText))
                .last;
            final render = tester.renderObject<RenderParagraph>(paragraph);
            expect(render.didExceedMaxLines, isFalse, reason: id);
            final glyphs = render.getBoxesForSelection(
              TextSelection(
                baseOffset: 0,
                extentOffset: render.text.toPlainText().length,
              ),
            );
            expect(
              glyphs.every(
                (line) =>
                    tester.getRect(paragraph).top + line.bottom <=
                    lettered.bottom + .5,
              ),
              isTrue,
              reason:
                  'Clipped lettering: $id (${render.size}, $lettered, $glyphs)',
            );
            final displayed =
                tester.getRect(paragraph).height /
                render.size.height *
                render.text.style!.fontSize!;
            if (displayed < 10) {
              undersized.add('$id: ${displayed.toStringAsFixed(1)} dp');
            }
          }
        }
        await screenshot('comic-${index + 1}');
        if (index == 0) {
          await tester.tap(handle);
          await settleReader(tester);
          await tester.tap(targetFor(0).first);
          await settleReader(tester);
          expect(
            find.byKey(const ValueKey('comic_reading_passage')),
            findsOneWidget,
          );
          await screenshot('lettering-magnifier');
          await tester.tap(find.byKey(const ValueKey('comic_reading_close')));
          await settleReader(tester);
          expect(find.byType(InteractiveViewer), findsOneWidget);
          expect(
            tester
                .widget<InteractiveViewer>(find.byType(InteractiveViewer))
                .scaleEnabled,
            isTrue,
          );
          final viewer = tester.widget<InteractiveViewer>(
            find.byType(InteractiveViewer),
          );
          final target = targetFor(0).first;
          final panel = find.ancestor(
            of: target,
            matching: find.byType(ComicMagnifierPanel),
          );
          double relativeTop() {
            final art = tester.getRect(panel);
            return (tester.getRect(target).top - art.top) / art.height;
          }

          final originalTop = relativeTop();
          viewer.transformationController!.value = Matrix4.diagonal3Values(
            1.12,
            1.12,
            1,
          );
          await settleReader(tester);
          expect(relativeTop(), closeTo(originalTop, .005));
          await screenshot('art-zoom');
          await tester.tap(handle);
          await settleReader(tester);
        }
        if (index == 0) {
          await tester.tap(find.byKey(const ValueKey('comic_header_more')));
          await settleReader(tester);
          final details = find.byKey(const ValueKey('comic_options_details'));
          expect(details, findsOneWidget);
          expect(
            find.byKey(const ValueKey('comic_options_panel_text')),
            findsNothing,
          );
          Navigator.of(tester.element(details)).pop();
          await settleReader(tester);
        }
        expect(tester.takeException(), isNull);
      }
      final completed = progress.comicsCompleted.value;
      controller.finishComic();
      await settleReader(tester);
      expect(progress.comicsCompleted.value, completed + 1);
      expect(progress.comicPosition(bhaktamaraId), 0);
      expect(progress.readerPosition(bhaktamaraId), 16);
      expect(
        undersized,
        isEmpty,
        reason: 'Visible lettering below 10 dp\n${undersized.join('\n')}',
      );
    });
  }

  for (final (id, index, name) in [
    ('namokara_mantra_mahime', 4, 'navkar-reference'),
    (bhaktamaraId, 1, 'bhaktamara-comparison'),
  ]) {
    testWidgets('$name at 390 dp', (tester) async {
      final boundary = GlobalKey();
      await mount(tester, boundary: boundary, code: 'en', width: 390);
      final progress = Get.find<ProgressService>();
      progress.saveComicPosition(id, index);
      Get.to<void>(() => ComicReaderScreen(storyId: id));
      await settleReader(tester);
      await waitAssets(tester);
      final controller = Get.find<ComicController>();
      expect(controller.currentPage.value, index);
      final target = find
          .byWidgetPredicate(
            (widget) =>
                widget is ComicMagnifierTarget &&
                widget.pageId == comicPagesForStory(id)[index].imagePath,
          )
          .hitTestable();
      expect(target, findsAtLeastNWidgets(1));
      if (root.isNotEmpty) {
        await capture(tester, boundary, 'screenshots/$name.png');
      }
    });
  }
}
