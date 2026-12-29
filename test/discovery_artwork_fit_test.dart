import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';
import 'package:jain_stories_app/widgets/story_list_card.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  testWidgets('the favorite cover fits inside its round Profile medallion', (
    tester,
  ) async {
    final theme = await initialize();
    final story = storyForId('shravanabelagola');
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.forLocale(LanguageService.english, theme.activePalette),
        translations: AppTranslations(),
        locale: LanguageService.english,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileOverview(
              avatarId: 'rabbit',
              avatarPhotoPath: '',
              profileId: 'profile_1',
              name: 'Review child',
              rankKey: 'level_beginner_seeker',
              streak: 0,
              bestStreak: 0,
              totalPoints: 0,
              favoriteStory: story.displayTitle,
              favoriteThumbnail: story.coverImagePath,
              onAvatarTap: () {},
              onEditAvatar: () {},
              onAvatarDoubleTap: () {},
              onAvatarLongPress: () {},
              onEditName: () {},
            ),
          ),
        ),
      ),
    );
    final cover = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == story.coverImagePath,
    );
    expect(tester.widget<Image>(cover).fit, BoxFit.contain);
    expect(tester.getSize(cover), const Size.square(30));
  });

  testWidgets('an empty Search result can grow with large translated text', (
    tester,
  ) async {
    final theme = await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final locale = LanguageService.hindi;
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.forLocale(locale, theme.activePalette),
        translations: AppTranslations(),
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.5),
            accessibleNavigation: true,
          ),
          child: child!,
        ),
        home: const Scaffold(body: SearchTab()),
      ),
    );
    final search = Get.find<SearchTabController>();
    search.query.value = 'zxq-empty-search';
    await tester.pumpAndSettle();
    final message = find.text(DiscoveryText.empty.label);
    await tester.ensureVisible(message);
    await tester.pumpAndSettle();
    expect(message, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog portrait keeps its frame, asset, and full illustration',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 300,
                child: StoryListCard(
                  story: storyForId('shravanabelagola'),
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final cover = find.byKey(
        const ValueKey('story_thumbnail_shravanabelagola'),
      );
      expect(tester.widget<Image>(cover).fit, BoxFit.contain);
      expect(tester.getSize(cover), const Size.square(68));
    },
  );

  testWidgets('failed cover keeps the native frame, title and card action', (
    tester,
  ) async {
    final base = storyForId('shravanabelagola');
    final fixture = Story.fromJson({
      ...base.toJson(),
      'coverImagePath': 'assets/fixture-does-not-exist.png',
    });
    var openings = 0;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: StoryListCard(story: fixture, onTap: () => openings++),
            ),
          ),
        ),
      ),
    );
    final cover = find.byKey(
      const ValueKey('story_thumbnail_shravanabelagola'),
    );
    expect(tester.getSize(cover), const Size.square(68));
    await tester.runAsync(() async {
      await precacheImage(
        AssetImage(fixture.coverImagePath),
        tester.element(cover),
        onError: (_, _) {},
      );
    });
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
    expect(find.text(fixture.displayTitle), findsOneWidget);
    await tester.tap(find.byType(StoryListCard));
    expect(openings, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search keeps both reader modes and dismisses focus on open', (
    tester,
  ) async {
    final theme = await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.forLocale(LanguageService.english, theme.activePalette),
        translations: AppTranslations(),
        locale: LanguageService.english,
        home: const Scaffold(body: SearchTab()),
      ),
    );
    await tester.pumpAndSettle();
    final controller = Get.find<SearchTabController>();
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.enterText(field, 'Bahubali');
    await tester.pump();
    expect(controller.searchFocusNode.hasFocus, isTrue);
    final cover = find.byKey(const ValueKey('discover_cover_bahubali'));
    expect(tester.widget<Image>(cover).fit, BoxFit.contain);
    final story = find.byKey(const ValueKey('discover_story_bahubali'));
    final storyAction = tester
        .widget<InkWell>(
          find.descendant(of: story, matching: find.byType(InkWell)).first,
        )
        .onTap!;
    final comicControl = find.byKey(const ValueKey('discover_comic_bahubali'));
    expect(comicControl, findsNothing);
    storyAction();
    storyAction();
    await tester.pumpAndSettle();
    expect(controller.searchFocusNode.hasFocus, isFalse);
    expect(find.byKey(const ValueKey('story_detail_heading')), findsOneWidget);
    final readAction = find.byKey(const ValueKey('story_detail_read_story'));
    await tester.ensureVisible(readAction);
    await tester.pumpAndSettle();
    await tester.tap(readAction);
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    expect(find.byType(ComicReaderScreen), findsNothing);
    Get.back<void>();
    await tester.pumpAndSettle();
    expect(controller.query.value, 'Bahubali');
    final comicAction = find.byKey(const ValueKey('story_detail_read_comic'));
    await tester.ensureVisible(comicAction);
    await tester.pumpAndSettle();
    await tester.tap(comicAction);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
  });
}
