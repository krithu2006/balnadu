import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/data/story_discovery.dart';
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
        'A wise minister who chose vairagya, meditation, and forgiveness.',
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
        'वैराग्य, ध्यान और क्षमा को अपनाने वाले ज्ञानी मंत्री की कथा।',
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
        'ವೈರಾಗ್ಯ, ಧ್ಯಾನ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ಆರಿಸಿದ ಜ್ಞಾನಿ ಮಂತ್ರಿಯ ಕಥೆ.',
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

        expect(find.byType(BalnaduWordmark), findsOneWidget);
        expect(find.text(DiscoveryText.explore.label), findsOneWidget);
        final field = key('discover_search_field');
        expect(
          tester.getSize(field).height,
          tester.getSize(key('discover_filter')).height,
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).decoration,
          isNull,
        );
        expect(
          find.descendant(of: field, matching: find.byType(OpticalGlass)),
          findsOneWidget,
        );
        final controller = Get.find<SearchTabController>();
        for (final (i, story) in allStories().indexed) {
          controller.query.value = story.title;
          await tester.pumpAndSettle();
          final card = key('discover_story_${story.id}');
          final cover = key('discover_cover_${story.id}');
          expect(card, findsOneWidget);
          expect(tester.widget<Image>(cover).fit, BoxFit.contain);
          expect(
            find.descendant(of: card, matching: find.text(story.displayTitle)),
            findsOneWidget,
          );
          final caption = find.descendant(
            of: card,
            matching: find.text(captions[locale]![i]),
          );
          expect(caption, findsOneWidget);
          expect(
            tester.getRect(cover).overlaps(tester.getRect(caption)),
            isFalse,
          );
        }
        controller.clearAll();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
  for (final id in ['unread', 'reading']) {
    testWidgets('Search remains scoped when opened from $id', (t) async {
      await phone(t);
      Get.find<ProgressService>().saveReaderPosition('bahubali', 2);
      await tap(t, key('discover_$id'));
      expect(key('discover_filter'), findsNothing);
      expect(key('discover_wordmark'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      final c = Get.find<SearchTabController>();
      final status = c.filters.value.status;
      c.focusSearchField();
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isTrue);
      await t.enterText(find.byType(TextField), 'bahubali');
      await t.pumpAndSettle();
      expect(c.filters.value.status, status);
      expect(
        key('discover_story_bahubali'),
        id == 'reading' ? findsOneWidget : findsNothing,
      );
      await tap(t, find.byTooltip(DiscoveryText.back.label));
      expect(key('discover_view_all'), findsOneWidget);
    });
  }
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
          expect(find.byType(AllStoriesPage), findsNothing);
          expect(find.text(DiscoveryText.library.label), findsNothing);
          expect(key('discover_wordmark'), findsNothing);
          expect(key('discover_filter'), findsNothing);
          expect(find.byType(TextField), findsNothing);
          expect(find.byTooltip(DiscoveryText.back.label), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip(DiscoveryText.back.label));
          await tester.pumpAndSettle();
        }
      }
    }
  });

  testWidgets(
    'All Stories is inline, every ID reachable, detail returns with scroll and query intact',
    (t) async {
      await phone(t);
      final controller = Get.find<SearchTabController>();
      await tap(t, key('discover_view_all'));
      final list = find
          .descendant(
            of: key('discover_scroll_view'),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final story in allStories()) {
        final card = key('discover_story_${story.id}');
        await t.scrollUntilVisible(card, 180, scrollable: list, maxScrolls: 22);
        expect(card, findsOneWidget);
      }
      await t.pumpAndSettle();
      await Scrollable.ensureVisible(
        t.element(key('discover_story_maharakshasa_vidyadhara')),
        alignment: .6,
      );
      await t.pumpAndSettle();
      final offset = t.state<ScrollableState>(list).position.pixels;
      await tap(t, key('discover_story_${allStories().last.id}'));
      expect(find.byType(StoryDetailScreen), findsOneWidget);
      await tap(t, key('story_detail_back'));
      expect(t.state<ScrollableState>(list).position.pixels, offset);
      expect(controller.library.value, isTrue);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(key('discover_view_all'), findsOneWidget);
    },
  );
  testWidgets(
    'Explore values, removable filter, query clear preserves filters and reset recovers',
    (t) async {
      await phone(t);
      final c = Get.find<SearchTabController>();
      await tap(t, key('discover_values'));
      expect(t.getCenter(key('discovery_dialog')), const Offset(195, 422));
      await tap(t, key('value_Ahimsa'));
      expect(c.filters.value.values, {'Ahimsa'});
      expect(key('discover_story_bahubali'), findsOneWidget);
      expect(key('discover_story_shravanabelagola'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      c.focusSearchField();
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isTrue);
      await t.enterText(find.byType(TextField), 'zzzz');
      await t.pumpAndSettle();
      expect(find.text(DiscoveryText.empty.label), findsOneWidget);
      await tap(t, key('discover_clear_search'));
      expect(c.filters.value.count, 1);
      await tap(t, key('remove_Ahimsa'));
      expect(c.filters.value.count, 0);
      await t.enterText(find.byType(TextField), 'zzzz');
      await t.pumpAndSettle();
      await tap(t, find.text(DiscoveryText.clearBoth.label));
      expect(key('discover_reading'), findsOneWidget);
    },
  );
  testWidgets(
    'Filter draft previews actual count, cancels, resets and commits once',
    (t) async {
      await phone(t);
      final c = Get.find<SearchTabController>();
      await tap(t, key('discover_filter'));
      await tap(t, key('status_reading'));
      expect(find.text('Show results (0)'), findsOneWidget);
      await tap(t, key('draft_reset'));
      expect(
        find.text('Show results (${allStories().length})'),
        findsOneWidget,
      );
      await tap(t, key('status_completed'));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(c.filters.value.count, 0);
      await tap(t, key('discover_filter'));
      await tap(t, key('status_unread'));
      await tap(t, key('discover_chip_Ahimsa'));
      await tap(t, key('discover_chip_Truth'));
      expect(c.filters.value.count, 0);
      final count = valueScenes.values
          .where((v) => v.containsKey('Ahimsa') || v.containsKey('Truth'))
          .length;
      expect(find.text('Show results ($count)'), findsOneWidget);
      await Scrollable.ensureVisible(
        t.element(key('sort_alpha')),
        alignment: .5,
      );
      await t.pumpAndSettle();
      await tap(t, key('sort_alpha'));
      await tap(t, key('show_results'));
      expect(c.filters.value.count, 4);
      expect(c.filters.value.status, ReadingStatus.unread);
      expect(c.filters.value.alpha, isTrue);
      expect(key('discover_filter'), findsNothing);
      await tap(t, find.text(DiscoveryText.clearFilters.label));
      expect(c.filters.value.count, 0);
    },
  );
  testWidgets(
    'Suggestions, IME and scoped history replay, remove, deduplicate, cap and clear',
    (t) async {
      await phone(t);
      final c = Get.find<SearchTabController>();
      final field = find.byType(TextField);
      await t.enterText(field, 'bahu');
      await t.pumpAndSettle();
      expect(key('discover_view_all'), findsNothing);
      expect(c.history, isEmpty);
      await tap(t, find.text(allStories().first.title).first);
      expect(c.query.value, allStories().first.title);
      expect(c.history, hasLength(1));
      await t.enterText(field, '  BAHUBALI  ');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();
      expect(c.searchFocusNode.hasFocus, isFalse);
      c.confirm('bahubali');
      c.confirm('Muni');
      c.clearAll();
      await t.pumpAndSettle();
      expect(c.history.toList(), [
        'Muni',
        'bahubali',
        allStories().first.title,
      ]);
      await tap(t, find.text('Muni'));
      expect(c.query.value, 'Muni');
      await tap(t, key('discover_clear_search'));
      await tap(t, find.byTooltip('Remove Muni'));
      expect(c.history.toList(), ['bahubali', allStories().first.title]);
      final profiles = Get.find<ProfileService>();
      final initial = profiles.activeProfileId.value;
      profiles.activeProfileId.value = 'second';
      await t.pumpAndSettle();
      expect(c.history, isEmpty);
      profiles.activeProfileId.value = initial;
      await t.pumpAndSettle();
      expect(c.history.toList(), ['bahubali', allStories().first.title]);
      for (int i = 0; i < 12; i++) {
        c.confirm('word $i');
      }
      c.clearAll();
      await t.pumpAndSettle();
      expect(c.history, hasLength(8));
      await tap(t, find.text('Clear all'));
      expect(c.history, isEmpty);
      expect(find.text('Recent searches'), findsNothing);
    },
  );
  testWidgets(
    'Reading modes, overlap and completed filters display the correct status',
    (t) async {
      await phone(t);
      final p = Get.find<ProgressService>();
      await tap(t, key('discover_reading'));
      expect(find.text(DiscoveryText.noPartial.label), findsOneWidget);
      await tap(t, find.text(DiscoveryText.clearBoth.label));
      p.saveReaderPosition('bahubali', 2);
      p.saveComicPosition('bahubali', 1);
      await tap(t, key('discover_unread'));
      expect(key('discover_story_bahubali'), findsNothing);
      await tap(t, find.byTooltip(DiscoveryText.back.label));
      await tap(t, key('discover_reading'));
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      p.finishStoryReading('bahubali');
      await t.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tap(t, find.byTooltip(DiscoveryText.back.label));
      await tap(t, key('discover_filter'));
      await tap(t, key('status_completed'));
      await tap(t, key('show_results'));
      expect(key('discover_story_bahubali'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(740, 360),
    const Size(820, 1100),
  ]) {
    testWidgets('Safe dialogs at $size and large accessible type', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        _app(
          LanguageService.english,
          AppPalette.light,
          textScaler: const TextScaler.linear(2),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, key('discover_filter'));
      expect(t.getCenter(key('discovery_dialog')), size.center(Offset.zero));
      await t.ensureVisible(key('show_results'));
      await t.pumpAndSettle();
      await tap(t, key('show_results'));
    });
  }
}

Finder key(String id) => find.byKey(ValueKey(id));
Future<void> tap(WidgetTester t, Finder f) async {
  expect(f.hitTestable(), findsOneWidget);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> phone(WidgetTester t) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(_app(LanguageService.english, AppPalette.light));
  await t.pumpAndSettle();
}
