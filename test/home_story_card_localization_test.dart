import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

void main() {
  testWidgets('Parshvanath square thumbnail is bundled for shared cards', (
    tester,
  ) async {
    final story = parshvanathStory();
    expect(story.coverImagePath, 'assets/images/template/parshvanath/1.png');
    final bytes = await rootBundle.load(story.coverImagePath);
    expect(bytes.lengthInBytes, greaterThan(0));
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
        'Bahubali',
        'A timeless story of detachment & victory.',
        'Shravanabelagola',
        'The sacred land of faith & heritage.',
        'Parshvanath',
        'Compassion that protects all lives.',
      ],
      LanguageService.hindi: const [
        'बाहुबली',
        'वैराग्य और विजय की एक कालातीत कथा।',
        'श्रवणबेलगोला',
        'आस्था और विरासत की पवित्र भूमि।',
        'पार्श्वनाथ',
        'वह करुणा जो हर जीवन की रक्षा करती है।',
      ],
      LanguageService.kannada: const [
        'ಬಾಹುಬಲಿ',
        'ವೈರಾಗ್ಯ ಮತ್ತು ವಿಜಯದ ಕಾಲಾತೀತ ಕಥೆ.',
        'ಶ್ರವಣಬೆಳಗೊಳ',
        'ಶ್ರದ್ಧೆ ಮತ್ತು ಪರಂಪರೆಯ ಪವಿತ್ರ ನಾಡು.',
        'ಪಾರ್ಶ್ವನಾಥ',
        'ಎಲ್ಲ ಜೀವಗಳನ್ನು ಕಾಪಾಡುವ ಕರುಣೆ.',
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

          final wordmarkFinder = find.descendant(
            of: find.byKey(const ValueKey('home_header_wordmark')),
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
          final wordmarkBox = tester.getSize(
            find.byKey(const ValueKey('home_header_wordmark')),
          );
          final wordmarkRect = tester.getRect(
            find.byKey(const ValueKey('home_header_wordmark')),
          );
          expect(wordmarkRect.left, lessThan(40));
          expect(wordmarkBox.width, greaterThanOrEqualTo(190));
          expect(wordmarkBox.height, greaterThanOrEqualTo(70));
          expect(find.text('streak_label'.tr), findsOneWidget);

          for (final value in expected[locale]!) {
            final finder = find.text(value);
            expect(finder, findsOneWidget);
            final text = tester.widget<Text>(finder);
            expect(text.maxLines, isNull);
            expect(text.overflow, isNull);
            expect(text.softWrap, isTrue);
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
