import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'screens/home_screen.dart';
import 'screens/search_tab.dart';
import 'services/audio_player_service.dart';
import 'services/glossary_service.dart';
import 'services/language_service.dart';
import 'services/parent_service.dart';
import 'services/progress_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => ParentService().init());
  await Get.putAsync(() => AudioPlayerService().init());
  Get.put(GlossaryService());
  // Long-lived UI state that should survive tab switches and locale
  // toggles (both of which can reconstruct HomeScreen's tab widgets).
  Get.put(SearchTabController());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();

    // Rebuilt on locale change so the theme can swap in Kannada-capable fonts
    // (Baloo 2 / Nunito have no Kannada glyphs).
    return Obx(
      () => GetMaterialApp(
        title: 'Thirtu Jain Stories',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.forLocale(languageService.currentLocale.value),
        translations: AppTranslations(),
        locale: languageService.currentLocale.value,
        fallbackLocale: LanguageService.english,
        home: HomeScreen(),
      ),
    );
  }
}
