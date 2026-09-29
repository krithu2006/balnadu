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
  Get.put(LanguageService());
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
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: AppTheme.forLocale(locale, palette),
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
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // Widget tests use Ahem by default. Load readable local fonts so the
    // review PNGs show actual hierarchy and localized text.
    Future<void> load(String family, String path) async {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    String systemFont(String family) {
      final result = Process.runSync('fc-match', ['-f', '%{file}', family]);
      if (result.exitCode != 0) {
        throw StateError('Missing review font: $family');
      }
      return (result.stdout as String).trim();
    }

    final flutterBin = (Process.runSync('which', ['flutter']).stdout as String)
        .trim();
    final flutterRoot = File(flutterBin).resolveSymbolicLinksSync();
    final materialIcons =
        '${File(flutterRoot).parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    await load('MaterialIcons', materialIcons);
    final latin = systemFont('Noto Sans');
    final devanagari = systemFont('Noto Sans Devanagari');
    final kannada = systemFont('Noto Sans Kannada');
    final serif = systemFont('Noto Serif');
    for (final (family, path) in <(String, String)>[
      ('Baloo2', latin),
      ('Nunito', latin),
      ('BalooTamma2', kannada),
      ('NotoSansKannada', kannada),
      ('Lora', serif),
    ]) {
      final isMixed = family == 'Baloo2' || family == 'Nunito';
      await load(family, path);
      final variantPath = isMixed ? devanagari : path;
      for (final weight in ['regular', '500', '600', '700', '800', '900']) {
        await load('${family}_$weight', variantPath);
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
    await tester.tap(find.byKey(const ValueKey('home_profile_shortcut')));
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
          palette: AppPalette.light,
          width: 390,
          story: false,
          comic: false,
        ),
        (
          file: 'brand-new-dark',
          locale: LanguageService.english,
          palette: AppPalette.dark,
          width: 390,
          story: false,
          comic: false,
        ),
        (
          file: 'returning-story-light',
          locale: LanguageService.english,
          palette: AppPalette.light,
          width: 390,
          story: true,
          comic: false,
        ),
        (
          file: 'returning-story-comic-dark',
          locale: LanguageService.english,
          palette: AppPalette.dark,
          width: 390,
          story: true,
          comic: true,
        ),
        (
          file: 'narrow-320',
          locale: LanguageService.english,
          palette: AppPalette.light,
          width: 320,
          story: false,
          comic: false,
        ),
        (
          file: 'hindi-light',
          locale: LanguageService.hindi,
          palette: AppPalette.light,
          width: 390,
          story: false,
          comic: false,
        ),
      ];
  for (final review in reviews) {
    testWidgets('review render ${review.file}', (tester) async {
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
        matchesGoldenFile('../artifacts/home-redesign/${review.file}.png'),
      );
    });
  }
}
