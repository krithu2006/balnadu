import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

void main() {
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
        'A prince who defeated his own pride.',
        'Shravanabelagola',
        'A giant statue and a lesson in humility.',
        'Parshvanath',
        'Kindness that stayed calm against all anger.',
      ],
      LanguageService.hindi: const [
        'बाहुबली',
        'एक राजकुमार जिसने अपने अहंकार को हराया।',
        'श्रवणबेलगोला',
        'एक विशाल प्रतिमा और विनम्रता की सीख।',
        'पार्श्वनाथ',
        'हर क्रोध के सामने शांत रही करुणा।',
      ],
      LanguageService.kannada: const [
        'ಬಾಹುಬಲಿ',
        'ತನ್ನದೇ ಅಹಂಕಾರವನ್ನು ಸೋಲಿಸಿದ ರಾಜಕುಮಾರ.',
        'ಶ್ರವಣಬೆಳಗೊಳ',
        'ಬೃಹತ್ ಪ್ರತಿಮೆ ಮತ್ತು ವಿನಯದ ಪಾಠ.',
        'ಪಾರ್ಶ್ವನಾಥ',
        'ಎಲ್ಲ ಕೋಪದ ಎದುರೂ ಶಾಂತವಾಗಿದ್ದ ಕರುಣೆ.',
      ],
    };

    for (final locale in LanguageService.supported) {
      for (final width in const [320.0, 600.0]) {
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
