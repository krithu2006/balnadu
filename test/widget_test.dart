import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/main.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'auth/fake_auth_backend.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    // LanguageService and ProgressService scope their stored keys per child,
    // so the profile registry has to exist before either one initialises.
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    await Get.putAsync(() => AppThemeService().init());
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    await Get.putAsync(() => ParentService().init());
    await Get.putAsync(() => AudioPlayerService().init());
    Get.put(GlossaryService());
    Get.put(SearchTabController());
    final backend = FakeAuthBackend();
    final auth = await Get.putAsync(() => AuthService(backend: backend).init());
    backend.resolve();
    await auth.continueAsGuest();
    addTearDown(() async {
      auth.onClose();
      await backend.changes.close();
    });
  });

  testWidgets('app boots to the Home tab with the story card', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // The app-title and inline 'Read' assertions that used to sit here named
    // a product name no longer in the codebase and a button Home's compact
    // cards no longer carry — the read action lives on Story Detail.
    expect(find.text('Bahubali Swami'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    // Search is a standalone icon button in the nav cluster, so it carries a
    // semantics label rather than visible text.
    expect(find.bySemanticsLabel('Search'), findsOneWidget);
  });

  testWidgets('a single Search-nav tap opens search without focusing it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final searchButton = find.bySemanticsLabel('Search');
    final searchController = Get.find<SearchTabController>();

    await tester.tap(searchButton);
    await tester.pump();
    expect(find.byKey(const ValueKey('discover_search_field')), findsOneWidget);
    expect(searchController.searchFocusNode.hasFocus, isFalse);
  });

  testWidgets('double Search-nav tap focuses the search field', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final searchButton = find.bySemanticsLabel('Search');
    final searchController = Get.find<SearchTabController>();

    await tester.tap(searchButton);
    await tester.tap(searchButton);
    await tester.pump();
    expect(searchController.searchFocusNode.hasFocus, isTrue);
  });

  testWidgets('Home renders a part-read story without overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Home's compact cards deliberately carry no resume line — the resume
    // affordance lives on Story Detail — so this no longer asserts a
    // 'Scene 6 of 24' / 'Start Over' cluster. Saving progress still matters
    // as the state to render: it is the case that used to overflow.
    final story = bahubaliStory();
    final progress = Get.find<ProgressService>();
    progress.saveReaderPosition(story.id, 5);
    progress.saveComicPosition(story.id, 8);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Re-read the story after the app is mounted: Story.title resolves a
    // translation key, and before GetMaterialApp installs the translations
    // `.tr` hands back the raw key.
    expect(find.text(bahubaliStory().title), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
