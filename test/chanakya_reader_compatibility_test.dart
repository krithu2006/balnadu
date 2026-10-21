import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/chanakya_translations.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'color_theme_test.dart' show initialize;
import 'reader_artwork_test_utils.dart' show decodeComicFixture;

void main() {
  tearDown(Get.reset);
  for (final style in ReaderStyle.values) {
    for (final comic in [false, true]) {
      testWidgets(
        '${style.name} ${comic ? 'comic' : 'prose'} keeps page on every language switch',
        (tester) async {
          await initialize();
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          Get.find<SettingsService>().setReaderStyle(style);
          final progress = Get.find<ProgressService>();
          if (comic) {
            progress.saveComicPosition('chanakya_muni', 14);
            await decodeComicFixture(
              tester,
              comicPagesForStory('chanakya_muni')[14].imagePath,
              390,
            );
          } else {
            progress.saveReaderPosition('chanakya_muni', 14);
          }
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en'),
              theme: AppTheme.forLocale(const Locale('en'), AppPalette.light),
              home: comic
                  ? ComicReaderScreen(storyId: 'chanakya_muni')
                  : StoryReaderScreen(storyId: 'chanakya_muni'),
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          for (final code in ['kn', 'hi', 'en']) {
            Get.locale = Locale(code);
            Get.find<LanguageService>().currentLocale.value = Locale(code);
            await tester.pump(const Duration(seconds: 1));
            final index = comic
                ? Get.find<ComicController>().currentPage.value
                : Get.find<ReaderController>().currentPage.value;
            expect(index, 14);
            final key = comic ? 'chanakya_c15_t' : 'chanakya_p15';
            expect(
              find.text(chanakyaTextFor(code)[key]!, findRichText: true),
              findsWidgets,
            );
            expect(tester.takeException(), isNull);
          }
          expect(
            comic
                ? progress.comicPosition('chanakya_muni')
                : progress.readerPosition('chanakya_muni'),
            14,
          );
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
