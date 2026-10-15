// Review-only launcher: the production ComicReaderScreen with isolated local
// preferences. No authentication, artwork, translations or production storage
// is changed. Open with ?language=en|hi|kn&dark=true|false&page=1.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'comic_magnifier_review_capture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final locale = Locale(query['language'] ?? 'en');
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'profile_switch_hint_seen_v1': true});
  await Get.putAsync(() => ProfileService().init());
  final language = Get.put(LanguageService());
  language.currentLocale.value = locale;
  Get.locale = locale;
  await Get.putAsync(() => SettingsService().init());
  final progress = await Get.putAsync(() => ProgressService().init());
  progress.earlyBirdAchieved.value = true;
  progress.nightOwlAchieved.value = true;
  progress.earnedBadgeIds.addAll({'early_bird', 'night_owl'});
  progress.saveComicPosition(
    'bahubali',
    int.tryParse(query['page'] ?? '1') ?? 1,
  );
  await Get.putAsync(() => ParentService().init());
  final theme = await Get.putAsync(() => AppThemeService().init());
  theme.setMode(
    query['dark'] == 'true' ? AppThemeMode.dark : AppThemeMode.light,
  );
  runApp(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme.themeData,
      locale: locale,
      translations: AppTranslations(),
      // A phone viewport in the browser, using the actual responsive reader.
      builder: (context, child) => Center(
        child: SizedBox(
          width: 430,
          height: 900,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: const Size(430, 900)),
            child: ComicReviewCapture(child: child!),
          ),
        ),
      ),
      home: ComicReaderScreen(),
    ),
  );
}
