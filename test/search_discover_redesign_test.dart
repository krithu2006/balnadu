import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';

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
  Get.put(GlossaryService());
  Get.put(SearchTabController());
}

Widget _app(Locale locale, AppPalette palette, {TextScaler? textScaler}) {
  AppColors.palette = palette;
  return GetMaterialApp(
    key: ValueKey('${locale.languageCode}-${palette.brightness}'),
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: LanguageService.english,
    theme: AppTheme.forLocale(locale, palette),
    home: const Scaffold(body: SearchTab()),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: textScaler ?? TextScaler.noScaling),
      child: child!,
    ),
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
        'A gentle journey from comfort toward inner peace.',
        'A wise minister who chose vairagya, meditation, and forgiveness.',
        'A prince who chose forgiveness and inner peace.',
        'A prince who chose renunciation and inner peace.',
        'A king learns to admit his mistakes, forgive and seek liberation.',
        'A prince carries a sacred idol from Mathura to Hombuja.',
        'A merchant recites the Namokara Mantra to a fallen bull.',
        'Acharya Shri Manatunga’s devotion to the Jinas and the glory of Chakreshwari Mathe',
        'A story of remorse and Dharma across several lives',
        'Rejoicing in others’ worship',
      ],
      LanguageService.hindi: const [
        'वैराग्य और विजय की एक कालातीत कथा।',
        'आस्था और विरासत की पवित्र भूमि।',
        'वह करुणा जो हर जीवन की रक्षा करती है।',
        'सुख-सुविधाओं से मन की शांति तक की यात्रा।',
        'वैराग्य, ध्यान और क्षमा को अपनाने वाले ज्ञानी मंत्री की कथा।',
        'क्षमा और मन की शांति चुनने वाले राजकुमार की कथा।',
        'एक राजकुमार जिसने त्याग और समभाव का मार्ग चुना।',
        'एक राजा गलती स्वीकारकर क्षमा, संयम और मोक्ष का मार्ग अपनाता है।',
        'एक राजकुमार पवित्र प्रतिमा लेकर मथुरा से होम्बुज जाता है।',
        'सेठ पद्मरुचि गिरे हुए बैल के कान में णमोकार मंत्र सुनाते हैं।',
        'आचार्य श्री मानतुंग की जिनभक्ति और चक्रेश्वरी माता की महिमा',
        'कई जन्मों में पश्चात्ताप और धर्म की कहानी',
        'दूसरों की पूजा की अनुमोदना',
      ],
      LanguageService.kannada: const [
        'ವೈರಾಗ್ಯ ಮತ್ತು ವಿಜಯದ ಕಾಲಾತೀತ ಕಥೆ.',
        'ಶ್ರದ್ಧೆ ಮತ್ತು ಪರಂಪರೆಯ ಪವಿತ್ರ ನಾಡು.',
        'ಎಲ್ಲ ಜೀವಗಳನ್ನು ಕಾಪಾಡುವ ಕರುಣೆ.',
        'ಸುಖಸೌಕರ್ಯದಿಂದ ಮನದ ಶಾಂತಿಯೆಡೆಗಿನ ಪಯಣ.',
        'ವೈರಾಗ್ಯ, ಧ್ಯಾನ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ಆರಿಸಿದ ಜ್ಞಾನಿ ಮಂತ್ರಿಯ ಕಥೆ.',
        'ಕ್ಷಮೆ ಮತ್ತು ಮನಶ್ಶಾಂತಿಯನ್ನು ಆರಿಸಿದ ಯುವರಾಜನ ಕಥೆ.',
        'ತ್ಯಾಗ ಮತ್ತು ಸಮಭಾವದ ಮಾರ್ಗವನ್ನು ಆರಿಸಿಕೊಂಡ ರಾಜಕುಮಾರ.',
        'ತ್ಯಾಗ, ಕ್ಷಮೆ ಮತ್ತು ಅಚಲ ಧ್ಯಾನದ ಕಥೆ.',
        'ರಾಜಕುಮಾರನೊಬ್ಬ ಪವಿತ್ರ ಮೂರ್ತಿಯನ್ನು ಮಥುರೆಯಿಂದ ಹೊಂಬುಜಕ್ಕೆ ತರುತ್ತಾನೆ.',
        'ಪದ್ಮರುಚಿ ಶ್ರೇಷ್ಠಿಯು ಬಿದ್ದ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ಣಮೋಕಾರ ಮಂತ್ರವನ್ನು ನುಡಿಯುತ್ತಾನೆ.',
        'ಆಚಾರ್ಯ ಶ್ರೀ ಮಾನತುಂಗರ ಜಿನಭಕ್ತಿ ಮತ್ತು ಚಕ್ರೇಶ್ವರಿ ಮಾತೆಯ ಮಹಿಮೆ',
        'ಹಿಂದಿನ ಜನ್ಮಗಳ ಮೂಲಕ ಪಶ್ಚಾತ್ತಾಪ ಮತ್ತು ಧರ್ಮದ ಕಥೆ',
        'ಪೂಜೆಯ ಕೆಲಸಕ್ಕೆ ಅನುಮೋದನವು',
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
          expect(
            find.byKey(ValueKey('discover_banner_${story.id}')),
            findsOneWidget,
          );
          final cover = tester.widget<Image>(coverFinder);
          final coverProvider = cover.image is ResizeImage
              ? (cover.image as ResizeImage).imageProvider
              : cover.image;
          expect((coverProvider as AssetImage).assetName, story.coverImagePath);
          final text = tester.widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey('discover_story_${story.id}')),
              matching: find.text(captions[locale]![i]),
            ),
          );
          expect(text.maxLines, isNull);
          expect(text.overflow, isNull);
          expect(text.softWrap, isTrue);
          final card = find.byKey(ValueKey('discover_story_${story.id}'));
          final titleRect = tester.getRect(
            find.descendant(of: card, matching: find.text(story.displayTitle)),
          );
          expect(
            titleRect.top - tester.getRect(coverFinder).bottom,
            inInclusiveRange(12, 24),
            reason:
                '${story.id} ${locale.languageCode}: localized title should follow the cover artwork without a blank band',
          );
          final captionRect = tester.getRect(
            find.descendant(
              of: card,
              matching: find.text(captions[locale]![i]),
            ),
          );
          expect(captionRect.bottom, lessThan(tester.getRect(card).bottom));
        }
        final compactCard = tester.getSize(
          find.byKey(const ValueKey('discover_story_bahubali')),
        );
        expect(compactCard.width, lessThanOrEqualTo(190));
        // The shared rail grows to its tallest translated caption, with only
        // the card's normal bottom padding after the longest text.
        final contentBottom = stories
            .map((story) {
              final card = find.byKey(ValueKey('discover_story_${story.id}'));
              final caption = find.descendant(
                of: card,
                matching: find.text(story.storyCardDescription),
              );
              return tester.getRect(caption).bottom - tester.getRect(card).top;
            })
            .reduce((a, b) => a > b ? a : b);
        expect(compactCard.height - contentBottom, inInclusiveRange(10, 17));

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

  testWidgets('Search cards keep localized text clear of art at large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final width in [320.0, 600.0]) {
      tester.view.physicalSize = Size(width, 1000);
      for (final locale in LanguageService.supported) {
        Get.find<LanguageService>().currentLocale.value = locale;
        await tester.pumpWidget(
          _app(locale, AppPalette.light, textScaler: TextScaler.linear(1.4)),
        );
        await tester.pumpAndSettle();
        for (final story in allStories()) {
          final card = find.byKey(ValueKey('discover_story_${story.id}'));
          final cover = find.byKey(ValueKey('discover_cover_${story.id}'));
          final title = find.descendant(
            of: card,
            matching: find.text(story.displayTitle),
          );
          final description = find.descendant(
            of: card,
            matching: find.text(story.storyCardDescription),
          );
          final cardRect = tester.getRect(card);
          final titleRect = tester.getRect(title);
          final descriptionRect = tester.getRect(description);
          expect(
            titleRect.top - tester.getRect(cover).bottom,
            inInclusiveRange(12, 24),
            reason: '${story.id} ${locale.languageCode} at $width dp',
          );
          expect(descriptionRect.bottom, lessThan(cardRect.bottom));
        }
        expect(
          tester.takeException(),
          isNull,
          reason: '${locale.languageCode} at $width dp overflowed',
        );
      }
    }
  });

  testWidgets('All category pills float without clipped or decorated rails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sections = [
      (
        labelKey: 'search_virtues_label',
        firstId: 'Ahimsa',
        lastId: 'BhedaVijnana',
      ),
      (
        labelKey: 'search_characters_label',
        firstId: 'Bahubali',
        lastId: 'Dharanendra',
      ),
      (
        labelKey: 'search_festivals_label',
        firstId: 'Paryushan',
        lastId: 'Diwali',
      ),
    ];

    for (final colorTheme in AppColorTheme.values) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          _app(LanguageService.english, colorTheme.palette(dark)),
        );
        await tester.pumpAndSettle();

        for (final section in sections) {
          final rail = find.byKey(
            ValueKey('discover_${section.labelKey}_rail'),
          );
          final first = find.byKey(
            ValueKey('discover_chip_${section.firstId}'),
          );
          final list = tester.widget<ListView>(rail);
          expect(list.clipBehavior, Clip.none);
          expect(list.padding, const EdgeInsets.symmetric(vertical: 14));
          expect(
            find.ancestor(of: rail, matching: find.byType(GlassSurface)),
            findsNothing,
            reason: 'Only the individual pills should have a glass surface',
          );

          final railRect = tester.getRect(rail);
          final firstRect = tester.getRect(first);
          expect(firstRect.top - railRect.top, greaterThanOrEqualTo(14));
          expect(railRect.bottom - firstRect.bottom, greaterThanOrEqualTo(14));
          expect(
            find.ancestor(of: first, matching: find.byType(GlassSurface)),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
      }
    }

    for (final section in sections) {
      final rail = find.byKey(ValueKey('discover_${section.labelKey}_rail'));
      final first = find.byKey(ValueKey('discover_chip_${section.firstId}'));
      final last = find.byKey(ValueKey('discover_chip_${section.lastId}'));
      await tester.ensureVisible(rail);
      await tester.pumpAndSettle();
      final scrollable = find.descendant(
        of: rail,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.scrollUntilVisible(last, 250, scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(last, findsOneWidget);
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(first, findsOneWidget);
    }

    await tester.pumpWidget(
      _app(
        LanguageService.english,
        AppPalette.light,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('View All opens every story and returns to the Search filter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(LanguageService.english, AppPalette.light));
    await tester.pumpAndSettle();

    final viewAll = find.byKey(const ValueKey('discover_view_all'));
    expect(viewAll, findsOneWidget);
    expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));

    await tester.tap(find.byKey(const ValueKey('discover_chip_Ahimsa')));
    await tester.pumpAndSettle();
    expect(Get.find<SearchTabController>().selectedTags, contains('Ahimsa'));
    expect(
      find.byKey(const ValueKey('discover_story_shravanabelagola')),
      findsNothing,
    );

    await tester.tap(viewAll);
    await tester.pumpAndSettle();
    expect(find.byType(AllStoriesPage), findsOneWidget);
    expect(find.text('all_stories_title'.tr), findsOneWidget);
    expect(
      allStories().map((story) => story.id),
      containsAll(['bahubali', 'shravanabelagola', 'parshvanath']),
    );
    final allStoriesList = find.byKey(const ValueKey('all_stories_list'));
    expect(
      find.descendant(
        of: allStoriesList,
        matching: find.byKey(const ValueKey('all_stories_card_bahubali')),
      ),
      findsOneWidget,
    );
    for (final story in allStories()) {
      final card = find.byKey(ValueKey('all_stories_card_${story.id}'));
      await tester.scrollUntilVisible(
        card,
        200,
        scrollable: find.descendant(
          of: allStoriesList,
          matching: find.byType(Scrollable),
        ),
      );
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.byKey(ValueKey('story_banner_${story.id}')),
        ),
        findsOneWidget,
      );
      final cover = tester.widget<Image>(
        find.byKey(ValueKey('story_thumbnail_${story.id}')),
      );
      expect((cover.image as AssetImage).assetName, story.coverImagePath);
    }
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('all_stories_back_button')),
      -300,
      scrollable: find.descendant(
        of: allStoriesList,
        matching: find.byType(Scrollable),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('all_stories_back_button')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchTab), findsOneWidget);
    expect(Get.find<SearchTabController>().selectedTags, contains('Ahimsa'));
    expect(
      find.byKey(const ValueKey('discover_story_shravanabelagola')),
      findsNothing,
    );

    await tester.tap(viewAll);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('all_stories_card_bahubali')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BahubaliDetailScreen), findsOneWidget);
  });

  testWidgets('All Stories fits 320px in every theme, mode, and language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final colorTheme in AppColorTheme.values) {
      for (final dark in [false, true]) {
        for (final locale in LanguageService.supported) {
          Get.find<LanguageService>().currentLocale.value = locale;
          await tester.pumpWidget(_app(locale, colorTheme.palette(dark)));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('discover_view_all')));
          await tester.pumpAndSettle();
          expect(find.byType(AllStoriesPage), findsOneWidget);
          expect(find.text('all_stories_title'.tr), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const ValueKey('all_stories_back_button')),
          );
          await tester.pumpAndSettle();
        }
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

    await tester.tap(find.byKey(const ValueKey('discover_chip_Ahimsa')));
    await tester.pumpAndSettle();
    expect(Get.find<SearchTabController>().hasActiveFilter, isFalse);

    await tester.enterText(find.byType(TextField), 'Parshvanath');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discover_story_parshvanath')), findsOne);
    expect(find.byKey(const ValueKey('discover_story_bahubali')), findsNothing);
    await tester.enterText(find.byType(TextField), '');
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
