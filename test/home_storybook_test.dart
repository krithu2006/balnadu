import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/story_image.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

Finder _key(String value) => find.byKey(ValueKey(value));
final _feature = _key('home_featured_bahubali');
final _story = _key('home_continue_story_bahubali');
final _comic = _key('home_continue_comic_bahubali');

class _Routes extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

Future<void> _mount(
  WidgetTester tester, {
  AppThemeService? theme,
  Locale locale = LanguageService.english,
  AppColorTheme palette = AppColorTheme.signature,
  double width = 390,
  double scale = 1,
  bool dark = false,
  bool reduced = false,
  List<Story> Function() catalog = allStories,
  NavigatorObserver? observer,
}) async {
  final activeTheme = theme ?? await initialize();
  activeTheme.setColorTheme(palette);
  activeTheme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.find<LanguageService>().currentLocale.value = locale;
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      theme: AppTheme.forLocale(locale, activeTheme.activePalette),
      navigatorObservers: [?observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          accessibleNavigation: reduced,
        ),
        child: child!,
      ),
      home: HomeScreen(storyCatalog: catalog),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final (locale, width, scale, dark, palette) in [
    (LanguageService.english, 320.0, 1.6, false, AppColorTheme.signature),
    (LanguageService.kannada, 360.0, 2.0, true, AppColorTheme.signature),
    (LanguageService.hindi, 430.0, 1.6, false, AppColorTheme.peacock),
    (LanguageService.english, 1280.0, 1.0, true, AppColorTheme.signature),
  ]) {
    testWidgets(
      'full cover and localized action fit ${locale.languageCode}/$width',
      (tester) async {
        await _mount(
          tester,
          locale: locale,
          width: width,
          scale: scale,
          dark: dark,
          palette: palette,
        );
        final cover = _key('home_featured_cover_bahubali');
        final image = tester.widget<StoryImage>(cover);
        expect(image.fit, BoxFit.contain);
        expect(image.imagePath, storyForId('bahubali').coverImagePath);
        expect(tester.getSize(cover), const Size.square(65));
        final backdrop = _key('home_featured_banner_bahubali');
        expect(tester.getRect(backdrop), tester.getRect(_feature));
        expect(tester.widget<StoryImage>(backdrop).fit, BoxFit.cover);
        expect(tester.getRect(cover).right, lessThanOrEqualTo(width));
        final action = find.descendant(
          of: _feature,
          matching: find.text('home_explore_action'.tr),
        );
        expect(action, findsOneWidget);
        expect(tester.getRect(action).overlaps(tester.getRect(cover)), isFalse);
        expect(_key('home_continue_shelf'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('missing artwork gets a deliberate book fallback', (
    tester,
  ) async {
    const story = Story(
      id: 'missing',
      title: 'Sample',
      description: '',
      coverImagePath: '',
      pages: [],
    );
    await _mount(tester, catalog: () => [story]);
    expect(_key('home_featured_cover_missing'), findsOneWidget);
    expect(
      find.descendant(
        of: _key('home_featured_missing'),
        matching: find.byIcon(Icons.auto_stories_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('featured artwork frame stays fixed across palette rebuilds', (
    tester,
  ) async {
    final theme = await initialize();
    for (final story in allStories()) {
      for (final width in [320.0, 760.0]) {
        await _mount(
          tester,
          theme: theme,
          width: width,
          catalog: () => [story],
        );
        final cover = _key('home_featured_cover_${story.id}');
        final image = tester.widget<StoryImage>(cover);
        final frame = tester.getRect(cover);
        expect(image.fit, BoxFit.contain);
        expect(frame.width, greaterThan(0));
        expect(frame.height, greaterThan(0));
        expect(frame.right, lessThanOrEqualTo(width));
        if (story.id == 'bahubali') {
          expect(tester.getSize(cover).aspectRatio, 1);
          expect(image.borderRadius, isNotNull);
        }
        await _mount(
          tester,
          theme: theme,
          width: width,
          dark: true,
          palette: AppColorTheme.peacock,
          catalog: () => [story],
        );
        expect(tester.getRect(cover), frame, reason: story.id);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'rapid featured taps open one route and preserve scroll on return',
    (tester) async {
      final observer = _Routes();
      await _mount(tester, observer: observer);
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      scroll.jumpTo(32);
      await tester.pumpAndSettle();
      final offset = scroll.pixels;
      final initialPushes = observer.pushes;
      final featuredCenter = tester.getCenter(_feature);
      await tester.tap(_feature);
      // Repeat the physical tap after the first tap installs the new route.
      await tester.tapAt(featuredCenter);
      await tester.pumpAndSettle();
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      expect(observer.pushes, initialPushes + 1);
      Get.back();
      await tester.pumpAndSettle();
      expect(scroll.pixels, offset);
    },
  );

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? 'comic' : 'story'} resume uses saved reader and profile',
      (tester) async {
        final theme = await initialize();
        final profiles = Get.find<ProfileService>();
        final progress = Get.find<ProgressService>();
        final first = profiles.activeProfileId.value;
        if (comic) {
          progress.saveComicPosition('bahubali', 4);
        } else {
          progress.saveReaderPosition('bahubali', 3);
        }
        await _mount(tester, theme: theme);
        final resume = comic ? _comic : _story;
        expect(resume, findsOneWidget);
        if (comic) {
          expect(
            find.descendant(of: resume, matching: find.text('Page 5 of 14')),
            findsOneWidget,
          );
        }
        expect(_key('home_featured_shravanabelagola'), findsOneWidget);
        await tester.tap(resume);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(
          comic
              ? Get.find<ComicController>().currentPage.value
              : Get.find<ReaderController>().currentPage.value,
          comic ? 4 : 3,
        );
        expect(profiles.activeProfileId.value, first);
        Get.back();
        await tester.pumpAndSettle();
        final child = await profiles.createProfile(
          name: 'Reader Two',
          avatarId: 'book',
        );
        expect(child, isNotNull);
        await tester.pumpAndSettle();
        expect(_key('home_continue_shelf'), findsNothing);
        await profiles.switchProfile(first);
        await tester.pumpAndSettle();
        expect(resume, findsOneWidget);
      },
    );
  }

  testWidgets('stale and completed positions stay out of Continue Reading', (
    tester,
  ) async {
    final theme = await initialize();
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition(
      'bahubali',
      storyForId('bahubali').pages.length,
    );
    progress.saveComicPosition('removed-story', 4);
    progress.saveComicPosition('bahubali', 18);
    progress.saveReaderPosition('shravanabelagola', 2);
    progress.clearReaderPosition('shravanabelagola');
    await _mount(tester, theme: theme);
    expect(_key('home_continue_shelf'), findsNothing);
    expect(_key('home_story_bahubali'), findsOneWidget);
  });

  testWidgets(
    'reduced-motion cards stay still and honor quiet hours on activation',
    (tester) async {
      await _mount(tester, reduced: true);
      final before = tester.getRect(_feature);
      final point = before.center;
      final gesture = await tester.startGesture(point);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(_feature), before);
      await gesture.cancel();
      await tester.pumpAndSettle();
      final nativeFocus = tester.element(
        find
            .descendant(of: _feature, matching: find.byType(GestureDetector))
            .first,
      );
      Focus.of(nativeFocus).requestFocus();
      await tester.pump();
      Get.find<ParentService>().quietHoursActive.value = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(BahubaliDetailScreen), findsNothing);
      Get.find<ParentService>().quietHoursActive.value = false;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
    },
  );
}
