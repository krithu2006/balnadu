import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';
import 'package:jain_stories_app/data/sample_comic.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);
  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    for (final dark in [false, true]) {
      testWidgets('floating comic geometry $width dark=$dark', (tester) async {
        final theme = await initialize();
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: theme.themeData,
            translations: AppTranslations(),
            locale: const Locale('en'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: child!,
            ),
            home: ComicReaderScreen(),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final back = find.byKey(const ValueKey('comic_header_back'));
        final more = find.byKey(const ValueKey('comic_header_more'));
        final title = find.byKey(const ValueKey('comic_header_title'));
        expect(find.byType(AppBar), findsNothing);
        expect(
          find.ancestor(of: title, matching: find.byType(GlassSurface)),
          findsNothing,
        );
        expect(tester.getSize(back), const Size(50, 50));
        expect(tester.getRect(back).top, greaterThanOrEqualTo(24));
        expect(
          tester.getRect(title).left,
          greaterThan(tester.getRect(back).right),
        );
        expect(
          tester.getRect(title).right,
          lessThan(tester.getRect(more).left),
        );
        expect(tester.getCenter(title).dx, closeTo(width / 2, .01));
        final frame = tester.getRect(
          find.byKey(const ValueKey('comic_page_frame')),
        );
        expect(
          frame.width / frame.height,
          closeTo(bahubaliStoryComicPages().first.aspectRatio, .002),
        );
        expect(
          frame.bottom,
          lessThan(tester.getRect(find.bySemanticsLabel('Next')).top),
        );
        final number = find.byKey(const ValueKey('comic_page_number'));
        final pill = find.byKey(const ValueKey('comic_page_number_pill'));
        expect(
          find.ancestor(of: number, matching: find.byType(ReaderPageWheel)),
          findsOneWidget,
        );
        final wheelGlass = find.descendant(
          of: find.byKey(const ValueKey('reader_page_wheel')),
          matching: find.byType(GlassSurface),
        );
        expect(tester.widget<GlassSurface>(wheelGlass).border, isNotNull);
        expect(tester.getRect(pill).contains(tester.getCenter(number)), isTrue);
        expect(tester.getRect(pill).top, greaterThan(frame.bottom));
        expect(tester.getRect(pill).bottom, lessThanOrEqualTo(844 - 16));
        expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
        await tester.tap(more);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(const ValueKey('comic_more_menu')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('comic_options_language')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('More language picker changes locale without moving the page', (
    tester,
  ) async {
    final theme = await initialize();
    await Get.find<LanguageService>().init();
    await tester.pump();
    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme.themeData,
        translations: AppTranslations(),
        locale: const Locale('en'),
        home: ComicReaderScreen(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final controller = Get.find<ComicController>();
    final initial = controller.currentPage.value;
    await tester.tap(find.byKey(const ValueKey('comic_header_more')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('comic_options_language')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(LanguageService.labels['hi']!));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Get.find<LanguageService>().currentLocale.value.languageCode, 'hi');
    expect(controller.currentPage.value, initial);
    expect(tester.takeException(), isNull);
  });

  for (final locale in LanguageService.supported) {
    testWidgets('long comic title ${locale.languageCode}', (tester) async {
      final theme = await initialize();
      Get.find<LanguageService>().currentLocale.value = locale;
      Get.locale = locale;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme.themeData,
          translations: AppTranslations(),
          locale: locale,
          home: ComicReaderScreen(storyId: 'shravanabelagola'),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final title = tester.widget<Text>(
        find.byKey(const ValueKey('comic_header_title')),
      );
      expect(title.overflow, TextOverflow.ellipsis);
      expect(title.data, isNotEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'About header stays pinned over scroll with plain centered title',
    (tester) async {
      final theme = await initialize();
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme.themeData,
          translations: AppTranslations(),
          locale: const Locale('en'),
          home: const AboutPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      final back = find.byKey(const ValueKey('about_back_button'));
      final title = find.byKey(const ValueKey('about_page_title'));
      final initial = tester.getRect(back);
      expect(
        find.ancestor(of: title, matching: find.byType(GlassSurface)),
        findsNothing,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -500),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getRect(back), initial);
      expect(tester.takeException(), isNull);
    },
  );
}
