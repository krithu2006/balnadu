import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/glossary_text.dart';
import 'package:jain_stories_app/widgets/decorations.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/scene_decor.dart';
import 'package:jain_stories_app/widgets/story_image.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'all stories keep navigation and locale changes on the glass reader',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      Get.testMode = true;
      await Get.putAsync(() => ProfileService().init());
      final language = Get.put(LanguageService());
      final settings = await Get.putAsync(() => SettingsService().init());
      await Get.putAsync(() => ProgressService().init());
      // Time-of-day badge dialogs are a separate flow and obscure reader taps.
      Get.find<ProgressService>().earnedBadgeIds.addAll(
        allBadges.map((b) => b.id),
      );
      Get.put(GlossaryService());
      final theme = await Get.putAsync(() => AppThemeService().init());
      theme.setMode(AppThemeMode.dark);

      for (final id in ['bahubali', 'shravanabelagola', 'parshvanath']) {
        tester.view.physicalSize = const Size(390, 844);
        Get.locale = LanguageService.english;
        language.currentLocale.value = LanguageService.english;
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: LanguageService.english,
            theme: theme.themeData,
            home: StoryReaderScreen(storyId: id),
          ),
        );
        await tester.pumpAndSettle();
        final controller = Get.find<ReaderController>();
        expect(find.text('Page 1'), findsNothing);
        expect(find.byType(GlossaryText), findsOneWidget);
        final prose = tester.getRect(find.byType(GlossaryText));
        final card = tester.getRect(find.byType(GlassSurface).first);
        // The short first page must sit in the middle of the reading
        // surface — and, now that prose is set larger in Baloo, must still
        // fit inside the card without the child having to scroll for it.
        if (id == 'bahubali') {
          expect(prose.center.dy, greaterThan(280));
          expect(prose.top, greaterThan(card.top));
          expect(prose.bottom, lessThan(card.bottom));
          // Centred, not top-aligned: the gaps above and below match.
          expect(
            (prose.top - card.top) - (card.bottom - prose.bottom),
            lessThan(48),
          );
        }
        // The rigid header is gone: chrome floats directly over the page.
        expect(find.byType(AppBar), findsNothing);
        if (id == 'parshvanath') {
          expect(find.text('home_parshvanath_name'.tr), findsOneWidget);
          expect(find.textContaining('The Story of Bhagawan'), findsNothing);
        }

        // Narration is a free-floating bubble, not a bar icon.
        final narration = find.byKey(const ValueKey('story_narration_button'));
        expect(narration, findsOneWidget);
        final bubble = tester.getRect(narration);
        expect(bubble.width, 62);
        // It hugs the right edge, below the vertical middle.
        expect(bubble.right, greaterThan(320));
        expect(bubble.center.dy, greaterThan(422));

        // Back is the only glass round button left, and it is deliberately
        // smaller than the page arrows so the two never read as the same
        // control. It sits at the top-left, clear of the navigation row.
        final backButtons = tester.widgetList<RoundGlassBackButton>(
          find.byType(RoundGlassBackButton),
        );
        expect(backButtons.map((b) => b.size).toSet(), {44.0});
        expect(
          tester.getRect(find.byType(RoundGlassBackButton)).top,
          lessThan(80),
        );

        // Page navigation uses the big gradient arrows instead.
        final arrows = tester.widgetList<ReaderArrowButton>(
          find.byType(ReaderArrowButton),
        );
        expect(arrows.length, 2);
        expect(arrows.map((a) => a.isPrimary).toList(), [false, true]);
        expect(
          tester.getRect(find.byType(ReaderArrowButton).last).width,
          greaterThan(tester.getRect(find.byType(RoundGlassBackButton)).width),
        );

        // Every page carries a scene motif rather than a generic asterisk.
        expect(find.byType(SceneMotif), findsOneWidget);

        // Page four is illustrated in every story. Exercise actual page turns.
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right_rounded));
          await tester.pumpAndSettle();
        }
        expect(controller.currentPage.value, 3);
        expect(find.byType(StoryImage), findsOneWidget);
        expect(
          find.byKey(const ValueKey('story_illustration_frame')),
          findsOneWidget,
        );
        for (final locale in LanguageService.supported) {
          language.currentLocale.value = locale;
          Get.locale = locale;
          settings.setTextSize(ReaderTextSize.large);
          for (final size in [const Size(320, 640), const Size(844, 390)]) {
            tester.view.physicalSize = size;
            await tester.pump(const Duration(milliseconds: 800));
            expect(controller.currentPage.value, 3);
            expect(
              tester.widget<GlossaryText>(find.byType(GlossaryText)).text,
              storyForId(id).pages[3].text,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$id ${locale.languageCode} $size',
            );
          }
        }
        await tester.tap(find.byIcon(Icons.chevron_left_rounded));
        await tester.pumpAndSettle();
        expect(controller.currentPage.value, 2);
        await tester.pumpWidget(const SizedBox.shrink());
        await Get.delete<ReaderController>();
        settings.setTextSize(ReaderTextSize.medium);
      }
    },
  );
}
