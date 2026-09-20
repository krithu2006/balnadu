import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

void main() {
  Get.testMode = true;

  Future<void> pumpAbout(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    final theme = await Get.putAsync(() => AppThemeService().init());
    theme.setMode(AppThemeMode.light);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        home: const AboutPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(Get.reset);

  testWidgets('shows the exact contributor names and About content', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    expect(find.text('Akarsha B. Jain'), findsOneWidget);
    expect(find.text('Kritharth Jain'), findsOneWidget);
    expect(find.text('Pranith D Jain'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('HELP & SUPPORT'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);
    expect(find.text('Report an Issue'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('English • Hindi • Kannada'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('English • Hindi • Kannada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FAQ reuses the existing questions', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('about_faq')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('about_faq')));
    await tester.pumpAndSettle();

    expect(find.text('How do I switch languages?'), findsOneWidget);
    expect(find.text('How does the reading streak work?'), findsOneWidget);
  });

  testWidgets('Open Source Licenses opens Flutter license UI', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('about_licenses')),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('about_licenses')));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
