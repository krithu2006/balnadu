import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/story.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/story_list_card.dart';

const banners = {
  'bahubali': 'assets/stories/bahubali/banner.jpg',
  'shravanabelagola': 'assets/stories/shravanabelagola/banner.jpg',
  'parshvanath': 'assets/stories/parshvanath/banner.jpg',
  'sukumaraswami': 'assets/stories/sukumaraswami/banner.jpg',
  'chanakya_muni': 'assets/stories/chanakya_muni/banner.jpg',
  'gajakumara_muni': 'assets/stories/gajakumara_muni/banner.jpg',
  'chilataputra': 'assets/stories/chilataputra/banner.png',
  'vidyucchora': 'assets/stories/vidyucchora/moral.png',
  'padmavathi_hombucha': 'assets/stories/padmavathi_hombucha/hombuja.jpg',
  'namokara_mantra_mahime': 'assets/stories/namokara_mantra_mahime/banner.jpg',
  'bhaktamara_stotra': 'assets/stories/bhaktamara_stotra/story/06.jpg',
  'danthikumara': 'assets/stories/danthikumara/story/06.jpg',
  'maharakshasa_vidyadhara':
      'assets/stories/maharakshasa_vidyadhara/story/01.jpg',
};

Widget app(Locale locale, AppPalette palette, Widget child) {
  AppColors.palette = palette;
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: LanguageService.english,
    theme: AppTheme.forLocale(locale, palette),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  tearDown(() {
    AppColors.palette = AppPalette.light;
    Get.reset();
  });

  testWidgets('all story titles, descriptions and banners resolve by locale', (
    tester,
  ) async {
    final titles = {
      'en': [
        'Bahubali Swami',
        'Shravanabelagola',
        'Parshvanatha Swami',
        'Sukumara Swami',
        'Chanakya Muni',
        'Gajakumara Muni',
        'Chilataputra Swami',
        'Vidyucchora Muni',
        'Padmavathi Mathe of Hombucha',
        'The Glory of the Namokara Mantra',
        'The Glory of the Bhaktamara Stotra',
        'Danthikumara’s Previous Births',
        'Maharakshasa Vidyadhara',
      ],
      'hi': [
        'बाहुबली स्वामी',
        'श्रवणबेलगोला',
        'पार्श्वनाथ स्वामी',
        'सुकुमार स्वामी',
        'चाणक्य मुनि',
        'गजकुमार मुनि',
        'चिलातपुत्र स्वामी',
        'विद्युच्चोर मुनि',
        'होम्बुज की पद्मावती माता',
        'णमोकार मंत्र की महिमा',
        'भक्तामर स्तोत्र की महिमा',
        'दंतिकुमार के पूर्वजन्म',
        'महाराक्षस विद्याधर',
      ],
      'kn': [
        'ಬಾಹುಬಲಿ ಸ್ವಾಮಿ',
        'ಶ್ರವಣಬೆಳಗೊಳ',
        'ಪಾರ್ಶ್ವನಾಥ ಸ್ವಾಮಿ',
        'ಸುಕುಮಾರ ಸ್ವಾಮಿ',
        'ಚಾಣಕ್ಯ ಮುನಿ',
        'ಗಜಕುಮಾರ ಮುನಿ',
        'ಚಿಲಾತಪುತ್ರ ಸ್ವಾಮಿ',
        'ವಿದ್ಯುಚ್ಚೋರ ಮುನಿ',
        'ಹೊಂಬುಜದ ಪದ್ಮಾವತಿ ಮಾತೆ',
        'ಣಮೋಕಾರ ಮಂತ್ರದ ಮಹಿಮೆ',
        'ಭಕ್ತಾಮರ ಸ್ತೋತ್ರದ ಮಹಿಮೆ',
        'ದಂತಿಕುಮಾರನ ಪೂರ್ವಭವ',
        'ಮಹಾರಾಕ್ಷಸ ವಿದ್ಯಾಧರ',
      ],
    };
    for (final locale in LanguageService.supported) {
      await tester.pumpWidget(app(locale, AppPalette.light, const SizedBox()));
      await tester.pumpAndSettle();
      Get.locale = locale;
      final stories = allStories();
      expect(stories.map((story) => story.title), titles[locale.languageCode]);
      for (final story in stories) {
        expect(story.cardBannerPath, banners[story.id]);
        expect(File(story.cardBannerPath).lengthSync(), greaterThan(0));
        expect(story.storyCardDescription, isNotEmpty);
      }
      final chilataputra = storyForId('chilataputra');
      expect(chilataputra.description, isNotEmpty);
      expect(chilataputra.storyCardDescription, chilataputra.description);
    }
  });

  testWidgets(
    'shared card renders banner, thumbnail and copy at 320dp in both modes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final palette in [AppPalette.light, AppPalette.dark]) {
        for (final locale in LanguageService.supported) {
          await tester.pumpWidget(
            app(
              locale,
              palette,
              SizedBox(
                width: 300,
                child: Builder(
                  builder: (context) {
                    final story = storyForId('sukumaraswami');
                    return StoryListCard(story: story, onTap: () {});
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('story_banner_sukumaraswami')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('story_thumbnail_sukumaraswami')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('missing banner keeps glass card and tap action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      app(
        LanguageService.english,
        AppPalette.light,
        SizedBox(
          width: 300,
          child: Builder(
            builder: (context) {
              final base = storyForId('bahubali');
              final withoutBanner = Story.fromJson({
                ...base.toJson(),
                'cardBannerPath': '',
              });
              return StoryListCard(
                story: withoutBanner,
                onTap: () => tapped = true,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('story_banner_bahubali')), findsNothing);
    expect(
      find.byKey(const ValueKey('story_thumbnail_bahubali')),
      findsOneWidget,
    );
    await tester.tap(find.byType(StoryListCard));
    await tester.pump();
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
