import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

Future<void> _registerServices() async {
  SharedPreferences.setMockInitialValues({});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  final language = Get.put(LanguageService());
  language.currentLocale.value = LanguageService.english;
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => ParentService().init());
  await Get.putAsync(() => AudioPlayerService().init());
  Get.put(GlossaryService());
  Get.put(SearchTabController());
}

Widget _app(Locale locale, AppPalette palette) {
  AppColors.palette = palette;
  return GetMaterialApp(
    key: ValueKey('${locale.languageCode}-${palette.brightness}'),
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: LanguageService.english,
    theme: AppTheme.forLocale(locale, palette),
    home: const Scaffold(body: SearchTab()),
  );
}

void main() {
  setUp(_registerServices);
  tearDown(() {
    AppColors.palette = AppPalette.light;
    Get.reset();
  });

  testWidgets('Discover layout localizes without truncation in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final captions = <Locale, List<String>>{
      LanguageService.english: const [
        'A timeless story of detachment & victory.',
        'The sacred land of faith & heritage.',
        'Compassion that protects all lives.',
      ],
      LanguageService.hindi: const [
        'वैराग्य और विजय की एक कालातीत कथा।',
        'आस्था और विरासत की पवित्र भूमि।',
        'वह करुणा जो हर जीवन की रक्षा करती है।',
      ],
      LanguageService.kannada: const [
        'ವೈರಾಗ್ಯ ಮತ್ತು ವಿಜಯದ ಕಾಲಾತೀತ ಕಥೆ.',
        'ಶ್ರದ್ಧೆ ಮತ್ತು ಪರಂಪರೆಯ ಪವಿತ್ರ ನಾಡು.',
        'ಎಲ್ಲ ಜೀವಗಳನ್ನು ಕಾಪಾಡುವ ಕರುಣೆ.',
      ],
    };

    for (final locale in LanguageService.supported) {
      for (final palette in [AppPalette.light, AppPalette.dark]) {
        Get.find<LanguageService>().currentLocale.value = locale;
        await tester.pumpWidget(
          _app(locale, palette),
          duration: const Duration(milliseconds: 20),
        );
        await tester.pumpAndSettle();

        // Discover shares Home's wordmark widget, so both screens render the
        // same artwork at the same size instead of each scaling its own copy.
        final wordmarkFinder = find.descendant(
          of: find.byKey(const ValueKey('discover_wordmark')),
          matching: find.byType(Image),
        );
        expect(wordmarkFinder, findsOneWidget);
        expect(
          (tester.widget<Image>(wordmarkFinder).image as AssetImage).assetName,
          'assets/logo/name.png',
        );
        final markRect = tester.getRect(find.byType(BalnaduWordmark));
        expect(markRect.height, BalnaduWordmark.defaultHeight);
        expect(markRect.height, lessThan(68), reason: 'smaller than before');
        final wordmarkRect = tester.getRect(
          find.byKey(const ValueKey('discover_wordmark')),
        );
        final languageRect = tester.getRect(
          find.byKey(const ValueKey('discover_language_selector')),
        );
        expect(wordmarkRect.left, closeTo(18, .01));
        expect(wordmarkRect.right, lessThan(languageRect.left));
        expect(find.text('search_browse_by_virtue'.tr), findsNothing);
        expect(
          find.byKey(const ValueKey('discover_search_field')),
          findsOneWidget,
        );

        final rail = find.byKey(const ValueKey('discover_story_rail'));
        expect(rail, findsOneWidget);
        final stories = allStories();
        for (var i = 0; i < stories.length; i++) {
          final story = stories[i];
          final coverFinder = find.byKey(
            ValueKey('discover_cover_${story.id}'),
          );
          expect(coverFinder, findsOneWidget);
          final cover = tester.widget<Image>(coverFinder);
          expect((cover.image as AssetImage).assetName, story.coverImagePath);
          final text = tester.widget<Text>(find.text(captions[locale]![i]));
          expect(text.maxLines, isNull);
          expect(text.overflow, isNull);
          expect(text.softWrap, isTrue);
        }
        final compactCard = tester.getSize(
          find.byKey(const ValueKey('discover_story_bahubali')),
        );
        expect(compactCard.width, lessThanOrEqualTo(190));
        expect(compactCard.height, 300);

        final firstChipText = tester.widget<Text>(
          find.text('virtue_ahimsa'.tr),
        );
        expect(firstChipText.maxLines, isNull);
        expect(firstChipText.overflow, isNull);
        expect(
          tester.takeException(),
          isNull,
          reason:
              '${locale.languageCode} ${palette.brightness} overflowed at 320px',
        );
      }
    }
  });

  testWidgets('search, chips, view-all, story, and comic routes stay wired', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(LanguageService.english, AppPalette.dark));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('discover_chip_Ahimsa')));
    await tester.pumpAndSettle();
    expect(Get.find<SearchTabController>().selectedTags, contains('Ahimsa'));
    expect(find.byKey(const ValueKey('discover_story_bahubali')), findsOne);
    expect(
      find.byKey(const ValueKey('discover_story_shravanabelagola')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('discover_view_all')));
    await tester.pumpAndSettle();
    expect(Get.find<SearchTabController>().hasActiveFilter, isFalse);

    await tester.enterText(find.byType(TextField), 'Parshvanath');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discover_story_parshvanath')), findsOne);
    expect(find.byKey(const ValueKey('discover_story_bahubali')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('discover_view_all')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('discover_story_bahubali')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StoryReaderScreen), findsOneWidget);
  });

  testWidgets('comic book button keeps the existing Comic Reader route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(LanguageService.english, AppPalette.dark));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('discover_comic_bahubali')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
  });
}
