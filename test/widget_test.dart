import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/main.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => LanguageService().init());
    await Get.putAsync(() => AppThemeService().init());
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    await Get.putAsync(() => ParentService().init());
    await Get.putAsync(() => AudioPlayerService().init());
    Get.put(GlossaryService());
    Get.put(SearchTabController());
  });

  testWidgets('app boots to the Home tab with the story card', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Thirtu Jain Stories'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    // Search is a standalone icon button in the nav cluster, so it carries a
    // semantics label rather than visible text.
    expect(find.bySemanticsLabel('Search'), findsOneWidget);
  });

  testWidgets(
    'Home combines story and comic resume progress without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali_shravanabelagola', 5);
      progress.saveComicPosition('bahubali_shravanabelagola', 8);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.text('Scene 6 of 17'), findsOneWidget);
      expect(find.text('Page 9 of 23'), findsOneWidget);
      expect(find.byTooltip('Start Over'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
