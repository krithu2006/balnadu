import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

Future<ProgressService> prepare() async {
  SharedPreferences.setMockInitialValues({});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => AppThemeService().init());
  await Get.putAsync(() => ParentService().init());
  await Get.putAsync(() => SettingsService().init());
  Get.put(AudioPlayerService());
  Get.put(GlossaryService());
  return Get.putAsync(() => ProgressService().init());
}

Future<void> showHome(
  WidgetTester tester, {
  Locale locale = LanguageService.english,
  AppPalette palette = AppPalette.light,
  double width = 390,
  double height = 844,
  double textScale = 1,
  List<Story> Function()? catalog,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  AppColors.palette = palette;
  Get.find<LanguageService>().currentLocale.value = locale;
  var theme = AppTheme.forLocale(locale, palette);
  if (const bool.fromEnvironment('HOME_REVIEW') &&
      locale.languageCode == 'hi') {
    // Headless Flutter has no Android system-font fallback for Nunito.
    theme = theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: 'ReviewDevanagari'),
    );
  }
  await tester.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: catalog == null ? HomeScreen() : HomeScreen(storyCatalog: catalog),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const reviewEnabled = bool.fromEnvironment('HOME_REVIEW');
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    if (!reviewEnabled) return;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async =>
              Directory('artifacts/home-redesign-v2/fonts').absolute.path,
        );
    Future<void> load(String family, String path) async {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    final flutterBin = (Process.runSync('which', ['flutter']).stdout as String)
        .trim();
    final flutterRoot = File(flutterBin).resolveSymbolicLinksSync();
    await load(
      'MaterialIcons',
      '${File(flutterRoot).parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await load(
      'ReviewDevanagari',
      'artifacts/home-redesign-v2/fonts/NotoSansDevanagari_regular.ttf',
    );
    for (final family in [
      'Baloo2',
      'Nunito',
      'BalooTamma2',
      'NotoSansKannada',
    ]) {
      final regular = 'artifacts/home-redesign-v2/fonts/${family}_regular.ttf';
      // Nunito is Latin-only; use Android's Noto equivalent for Devanagari fallback.
      final fallback = family == 'Nunito'
          ? 'artifacts/home-redesign-v2/fonts/NotoSansDevanagari_regular.ttf'
          : regular;
      await load(family, fallback);
      for (final weight in ['regular', '500', '600', '700', '800']) {
        await load(
          '${family}_$weight',
          'artifacts/home-redesign-v2/fonts/${family}_$weight.ttf',
        );
      }
    }
  });
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
  });

  testWidgets(
    'new child sees start, featured and registry stories without zero stats',
    (tester) async {
      await prepare();
      await showHome(tester);
      expect(find.text('Start Your Journey'), findsOneWidget);
      expect(find.text('Continue Your Journey'), findsNothing);
      expect(
        find.byKey(const ValueKey('home_featured_bahubali')),
        findsOneWidget,
      );
      for (final story in allStories()) {
        expect(find.byKey(ValueKey('home_story_${story.id}')), findsOneWidget);
      }
      expect(find.text('0 Streak'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('finished reading keeps stories in Explore', (tester) async {
    final progress = await prepare();
    progress.saveReaderPosition('bahubali', 3);
    progress.clearReaderPosition('bahubali');
    await showHome(tester);
    expect(find.byKey(const ValueKey('home_story_bahubali')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home_continue_story_bahubali')),
      findsNothing,
    );
  });

  testWidgets(
    'resume selection uses stable registry order with no recency claim',
    (tester) async {
      final progress = await prepare();
      progress.saveReaderPosition('shravanabelagola', 2);
      progress.saveReaderPosition('bahubali', 3);
      final journeys = homeJourneys(allStories(), progress);
      expect(journeys.single.story.id, 'bahubali');
      expect(journeys.single.index, 3);
    },
  );

  testWidgets('future registry story appears without Home changes', (
    tester,
  ) async {
    await prepare();
    final future = bahubaliStory();
    final added = Story(
      id: 'future',
      title: 'Future story',
      description: 'Future',
      coverImagePath: future.coverImagePath,
      cardBannerPath: future.cardBannerPath,
      pages: future.pages,
      comicPageCount: future.comicPageCount,
    );
    await showHome(tester, catalog: () => [added]);
    expect(find.byKey(const ValueKey('home_story_future')), findsOneWidget);
    expect(find.byKey(const ValueKey('home_featured_future')), findsOneWidget);
  });

  testWidgets(
    'saved story and comic positions create two genuine resume cards',
    (tester) async {
      final progress = await prepare();
      progress.saveReaderPosition('bahubali', 3);
      progress.saveComicPosition('bahubali', 4);
      await showHome(tester);
      expect(find.text('Continue Your Journey'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_continue_story_bahubali')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home_continue_comic_bahubali')),
        findsOneWidget,
      );
      expect(
        find.text(
          'resume_at_scene'.trParams({
            'n': '4',
            'total': '${bahubaliStory().pages.length}',
          }),
        ),
        findsWidgets,
      );
      expect(find.text('Page 5 of 24'), findsWidgets);
      expect(progress.readerPosition('bahubali'), 3);
      expect(progress.comicPosition('bahubali'), 4);
      await tester.tap(
        find.byKey(const ValueKey('home_continue_story_bahubali')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(progress.readerPosition('bahubali'), 3);
    },
  );

  testWidgets('comic continuation opens Comic Reader with saved place', (
    tester,
  ) async {
    final progress = await prepare();
    progress.saveComicPosition('bahubali', 4);
    await showHome(tester);
    await tester.tap(
      find.byKey(const ValueKey('home_continue_comic_bahubali')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    expect(progress.comicPosition('bahubali'), 4);
  });

  testWidgets('featured story tap opens detail and bottom navigation works', (
    tester,
  ) async {
    await prepare();
    await showHome(tester);
    await tester.tap(find.byKey(const ValueKey('home_featured_bahubali')));
    await tester.pumpAndSettle();
    expect(find.byType(BahubaliDetailScreen), findsOneWidget);
    Get.back();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsWidgets);
  });

  testWidgets('locales, themes, narrow screen and large type fit', (
    tester,
  ) async {
    await prepare();
    for (final locale in LanguageService.supported) {
      for (final palette in [
        AppPalette.light,
        AppPalette.dark,
        for (final theme in AppColorTheme.values) theme.palette(false),
        for (final theme in AppColorTheme.values) theme.palette(true),
      ]) {
        await showHome(
          tester,
          locale: locale,
          palette: palette,
          width: 320,
          textScale: 1.5,
        );
        expect(
          find.byKey(
            const ValueKey('home_featured_bahubali'),
            skipOffstage: false,
          ),
          findsOneWidget,
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${locale.languageCode} ${palette.brightness}',
        );
      }
    }
  });
  testWidgets(
    'returning Home fits large text at 320, 360 and 390dp in all languages',
    (tester) async {
      final progress = await prepare();
      progress.saveReaderPosition('shravanabelagola', 2);
      progress.saveComicPosition('sukumaraswami', 2);
      for (final locale in LanguageService.supported) {
        for (final width in [320.0, 360.0, 390.0]) {
          await showHome(tester, locale: locale, width: width, textScale: 2);
          expect(tester.takeException(), isNull);
          await tester.drag(
            find.byKey(const ValueKey('home_scroll')),
            const Offset(0, -600),
          );
          await tester.pumpAndSettle();
          for (final story in allStories()) {
            await tester.scrollUntilVisible(
              find.byKey(ValueKey('home_story_${story.id}')),
              300,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    },
  );

  testWidgets(
    'landscape cards contain the banner, portrait, full title and caption',
    (tester) async {
      await prepare();
      await showHome(tester);
      await tester.drag(
        find.byKey(const ValueKey('home_scroll')),
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      for (final story in allStories()) {
        final card = find.widgetWithText(HomeLandscapeStoryCard, story.title);
        expect(card, findsOneWidget);
        expect(
          find.descendant(
            of: card,
            matching: find.byKey(ValueKey('story_banner_${story.id}')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.byKey(ValueKey('story_thumbnail_${story.id}')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.text(story.storyCardDescription),
          ),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'floating utility menu opens, closes, and has no header profile icon',
    (tester) async {
      await prepare();
      await showHome(tester, width: 320, textScale: 1.5);
      final header = find.byKey(const ValueKey('home_brand_header'));
      expect(
        find.descendant(
          of: header,
          matching: find.byIcon(Icons.account_circle_outlined),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_utility_menu')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('home_menu_close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 600));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_utility_menu')), findsNothing);
    },
  );

  testWidgets('Home language shortcut reuses picker and persists EN/HI/KN', (
    tester,
  ) async {
    await prepare();
    final language = Get.find<LanguageService>();
    await showHome(tester);
    await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home_menu_language')), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home_menu_language')));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिंदी'), findsOneWidget);
    expect(find.text('ಕನ್ನಡ'), findsOneWidget);
    await tester.tap(find.text('ಕನ್ನಡ'));
    await tester.pumpAndSettle();
    expect(language.currentLocale.value, LanguageService.kannada);
    expect(Get.locale, LanguageService.kannada);
    expect(find.text('KN'), findsOneWidget);
    expect(find.byKey(const ValueKey('home_utility_menu')), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString(
        Get.find<ProfileService>().scopedKey('settings_locale_code'),
      ),
      'kn',
    );
    await tester.tap(find.byKey(const ValueKey('home_menu_language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिंदी'));
    await tester.pumpAndSettle();
    expect(language.currentLocale.value, LanguageService.hindi);
    expect(find.text('HI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['switchChild', 'parents', 'settings', 'about']) {
    testWidgets('utility menu routes $action through existing navigation', (
      tester,
    ) async {
      await prepare();
      await showHome(tester);
      await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('home_menu_$action')));
      await tester.pumpAndSettle();
      switch (action) {
        case 'switchChild':
          expect(find.text('profile_add_new'.tr), findsOneWidget);
        case 'parents':
          expect(find.byType(FamilyDashboardScreen), findsOneWidget);
        case 'settings':
          expect(find.byType(SettingsScreen), findsOneWidget);
        case 'about':
          expect(find.byType(AboutPage), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('parent menu retains PIN gate when the lock is enabled', (
    tester,
  ) async {
    await prepare();
    final parent = Get.find<ParentService>();
    await parent.setPin('1234');
    await parent.setPinLockEnabled(true);
    await showHome(tester);
    await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home_menu_parents')));
    await tester.pumpAndSettle();
    expect(find.byType(PinUnlockScreen), findsOneWidget);
    expect(find.byType(FamilyDashboardScreen), findsNothing);
  });

  final reviews =
      <
        ({
          String file,
          Locale locale,
          AppPalette palette,
          double width,
          bool story,
          bool comic,
        })
      >[
        (
          file: 'brand-new-light',
          locale: LanguageService.english,
          palette: AppColorTheme.signature.palette(false),
          width: 390,
          story: false,
          comic: false,
        ),
        (
          file: 'brand-new-dark',
          locale: LanguageService.english,
          palette: AppColorTheme.signature.palette(true),
          width: 390,
          story: false,
          comic: false,
        ),
        (
          file: 'returning-story-light',
          locale: LanguageService.english,
          palette: AppColorTheme.signature.palette(false),
          width: 390,
          story: true,
          comic: false,
        ),
        (
          file: 'returning-story-comic-dark',
          locale: LanguageService.english,
          palette: AppColorTheme.signature.palette(true),
          width: 390,
          story: true,
          comic: true,
        ),
        (
          file: 'narrow-320',
          locale: LanguageService.english,
          palette: AppColorTheme.signature.palette(false),
          width: 320,
          story: false,
          comic: false,
        ),
        (
          file: 'hindi-light',
          locale: LanguageService.hindi,
          palette: AppColorTheme.signature.palette(false),
          width: 390,
          story: false,
          comic: false,
        ),
        (
          file: 'kannada-dark',
          locale: LanguageService.kannada,
          palette: AppColorTheme.peacock.palette(true),
          width: 360,
          story: false,
          comic: false,
        ),
      ];
  for (final review in reviews) {
    testWidgets('review render ${review.file}', (tester) async {
      debugDisableShadows = false;
      try {
        final progress = await prepare();
        if (review.story) progress.saveReaderPosition('bahubali', 3);
        if (review.comic) progress.saveComicPosition('bahubali', 4);
        await showHome(
          tester,
          locale: review.locale,
          palette: review.palette,
          width: review.width,
          height: 1200,
        );
        await tester.pump(const Duration(milliseconds: 300));
        await expectLater(
          find.byType(Scaffold).first,
          matchesGoldenFile('../artifacts/home-redesign-v2/${review.file}.png'),
        );
      } finally {
        debugDisableShadows = true;
      }
    }, skip: !reviewEnabled);
  }
  testWidgets('review render phone viewport', (tester) async {
    debugDisableShadows = false;
    try {
      await prepare();
      await showHome(tester, palette: AppColorTheme.signature.palette(false));
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('../artifacts/home-redesign-v2/phone-390.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, skip: !reviewEnabled);
  testWidgets('review render floating menu', (tester) async {
    debugDisableShadows = false;
    try {
      await prepare();
      await showHome(
        tester,
        height: 1000,
        palette: AppColorTheme.signature.palette(false),
      );
      await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Navigator).first,
        matchesGoldenFile('../artifacts/home-redesign-v2/menu-open.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, skip: !reviewEnabled);
  testWidgets('review render dark floating menu and language selector', (
    tester,
  ) async {
    debugDisableShadows = false;
    try {
      await prepare();
      await showHome(
        tester,
        height: 1000,
        palette: AppColorTheme.signature.palette(true),
      );
      await tester.tap(find.byKey(const ValueKey('home_utility_menu_button')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Navigator).first,
        matchesGoldenFile('../artifacts/home-redesign-v2/menu-open-dark.png'),
      );
      await tester.tap(find.byKey(const ValueKey('home_menu_language')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Navigator).first,
        matchesGoldenFile(
          '../artifacts/home-redesign-v2/menu-language-selector.png',
        ),
      );
    } finally {
      debugDisableShadows = true;
    }
  }, skip: !reviewEnabled);
}
