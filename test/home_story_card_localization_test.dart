import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

/// Mirrors `_HomeChrome.pillHeight`, which is private to the screen.
const _homeChromePillHeight = 66.0;

void main() {
  testWidgets('shared-card thumbnails are bundled for every supplied story', (
    tester,
  ) async {
    final expectedPaths = {
      bahubaliStory(): 'assets/images/template/bahubali/1.jpg',
      shravanabelagolaStory(): 'assets/images/template/shravanabelagola/1.jpg',
      parshvanathStory(): 'assets/images/template/parshvanath/1.png',
    };
    for (final entry in expectedPaths.entries) {
      expect(entry.key.coverImagePath, entry.value);
      final bytes = await rootBundle.load(entry.key.coverImagePath);
      expect(bytes.lengthInBytes, greaterThan(0), reason: entry.key.id);
    }
  });

  testWidgets('Home story names and captions wrap fully in every locale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    Get.reset();
    addTearDown(Get.reset);
    await Get.putAsync(() => ProfileService().init());
    final language = Get.put(LanguageService());
    await Get.putAsync(() => ProgressService().init());

    final expected = <Locale, List<String>>{
      LanguageService.english: const [
        'Bahubali Swami',
        'A timeless story of detachment & victory.',
        'Shravanabelagola',
        'The sacred land of faith & heritage.',
        'Parshvanatha Swami',
        'Compassion that protects all lives.',
        'Sukumara Swami',
        'A gentle journey from comfort toward inner peace.',
      ],
      LanguageService.hindi: const [
        'बाहुबली स्वामी',
        'वैराग्य और विजय की एक कालातीत कथा।',
        'श्रवणबेलगोला',
        'आस्था और विरासत की पवित्र भूमि।',
        'पार्श्वनाथ स्वामी',
        'वह करुणा जो हर जीवन की रक्षा करती है।',
        'सुकुमार स्वामी',
        'सुख-सुविधाओं से मन की शांति तक की यात्रा।',
      ],
      LanguageService.kannada: const [
        'ಬಾಹುಬಲಿ ಸ್ವಾಮಿ',
        'ವೈರಾಗ್ಯ ಮತ್ತು ವಿಜಯದ ಕಾಲಾತೀತ ಕಥೆ.',
        'ಶ್ರವಣಬೆಳಗೊಳ',
        'ಶ್ರದ್ಧೆ ಮತ್ತು ಪರಂಪರೆಯ ಪವಿತ್ರ ನಾಡು.',
        'ಪಾರ್ಶ್ವನಾಥ ಸ್ವಾಮಿ',
        'ಎಲ್ಲ ಜೀವಗಳನ್ನು ಕಾಪಾಡುವ ಕರುಣೆ.',
        'ಸುಕುಮಾರ ಸ್ವಾಮಿ',
        'ಸುಖಸೌಕರ್ಯದಿಂದ ಮನದ ಶಾಂತಿಯೆಡೆಗಿನ ಪಯಣ.',
      ],
    };

    for (final locale in LanguageService.supported) {
      for (final width in const [320.0, 600.0, 700.0, 744.0, 834.0, 1024.0]) {
        for (final palette in [AppPalette.light, AppPalette.dark]) {
          tester.view.physicalSize = Size(width, 1200);
          language.currentLocale.value = locale;
          await tester.pumpWidget(
            GetMaterialApp(
              key: ValueKey(
                '${locale.languageCode}-$width-${palette.brightness}',
              ),
              translations: AppTranslations(),
              locale: locale,
              fallbackLocale: LanguageService.english,
              theme: AppTheme.forLocale(locale, palette),
              home: HomeScreen(),
            ),
          );
          await tester.pumpAndSettle();
          Get.updateLocale(locale);
          await tester.pumpAndSettle();
          for (final story in allStories()) {
            expect(
              find.byKey(ValueKey('story_banner_${story.id}')),
              findsOneWidget,
            );
            expect(
              find.byKey(ValueKey('story_thumbnail_${story.id}')),
              findsOneWidget,
            );
            expect(find.text(story.storyCardDescription), findsOneWidget);
          }

          // The wordmark is the cursive artwork, as it has always been.
          final wordmarkFinder = find.descendant(
            of: find.byType(BalnaduWordmark),
            matching: find.byType(Image),
          );
          expect(wordmarkFinder, findsOneWidget);
          final wordmark = tester.widget<Image>(wordmarkFinder);
          expect(
            (wordmark.image as AssetImage).assetName,
            'assets/logo/name.png',
          );
          expect(wordmark.fit, BoxFit.contain);
          expect(find.byKey(const ValueKey('home_header_logo')), findsNothing);
          expect(find.text('Jain Stories • Wisdom • Heritage'), findsNothing);

          // Scaled well down from the 190x70 box it used to fill, and now
          // floating in its own inset glass pill rather than spanning a
          // full-width header bar, with the streak pill beside it.
          final mark = tester.getRect(find.byType(BalnaduWordmark));
          expect(mark.width, lessThan(190));
          expect(mark.height, lessThan(70));
          expect(mark.height, BalnaduWordmark.defaultHeight);

          final pill = tester.getRect(
            find.byKey(const ValueKey('home_header_wordmark')),
          );
          expect(pill.left, greaterThan(0), reason: 'inset from the edge');
          expect(pill.left, lessThan(40));
          expect(pill.height, _homeChromePillHeight);
          expect(
            pill.height,
            greaterThan(mark.height),
            reason: 'the mark sits inside the pill, not flush to its edges',
          );
          expect(find.text('streak_label'.tr), findsOneWidget);
          final streak = tester.getRect(find.text('streak_label'.tr));
          expect(
            streak.left,
            greaterThan(pill.right),
            reason: 'two separate pills, wordmark then streak',
          );

          // `expected` alternates story name, caption. They now behave
          // differently on purpose, so check them differently.
          final values = expected[locale]!;
          for (var i = 0; i < values.length; i++) {
            final finder = find.text(values[i]);
            expect(finder, findsOneWidget);
            final text = tester.widget<Text>(finder);
            if (i.isEven) {
              // Titles are pinned to one line and shrink to fit rather than
              // wrapping: "Shravanabelagola" has no break opportunity, so a
              // wrapping Text split it mid-word as "Shravanabel / agola".
              expect(text.maxLines, 1, reason: values[i]);
              expect(text.softWrap, isFalse, reason: values[i]);
            } else {
              // Captions are ordinary prose and still wrap freely.
              expect(text.maxLines, isNull, reason: values[i]);
              expect(text.softWrap, isTrue, reason: values[i]);
            }
          }

          expect(
            tester.takeException(),
            isNull,
            reason:
                'Home header/cards overflowed in ${locale.languageCode} at ${width}px ${palette.brightness}',
          );
        }
      }
    }
  });
}
