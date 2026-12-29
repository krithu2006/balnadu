import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import 'color_theme_test.dart' show initialize;

Finder action(bool comic) => find.byKey(
  ValueKey(comic ? 'story_detail_read_comic' : 'story_detail_read_story'),
);

Finder feedback(bool comic) => find.descendant(
  of: action(comic),
  matching: find.byType(SpringPressFeedback),
);
double scaleOf(bool comic, WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(of: feedback(comic), matching: find.byType(Transform))
          .first,
    )
    .transform
    .storage[0];

class _RouteObserver extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Future<void> revealActions(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(Get.reset);

  Future<void> mount(WidgetTester tester, {NavigatorObserver? observer}) async {
    final theme = Get.find<AppThemeService>();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        theme: theme.themeData,
        navigatorObservers: [?observer],
        home: BahubaliDetailScreen(storyOverride: storyForId('bahubali')),
      ),
    );
    await tester.pumpAndSettle();
    await revealActions(tester);
  }

  testWidgets(
    'both production actions compress; cancel keeps detail and saved progress',
    (tester) async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali', 2);
      progress.saveComicPosition('bahubali', 3);
      await mount(tester);
      // Two reading actions, floating Back, language and the separate Search button.
      expect(find.byType(SpringPressFeedback), findsNWidgets(5));
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('nav_search_glass')),
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(find.text('continue_reading'.tr), findsNWidgets(2));
      for (final comic in [false, true]) {
        final original = tester.getRect(action(comic));
        expect(scaleOf(comic, tester), 1);
        final gesture = await tester.startGesture(
          tester.getCenter(action(comic)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(scaleOf(comic, tester), lessThan(1));
        expect(tester.getRect(action(comic)), original);
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(scaleOf(comic, tester), 1);
        expect(find.byType(BahubaliDetailScreen), findsOneWidget);
        expect(find.byType(StoryReaderScreen), findsNothing);
        expect(find.byType(ComicReaderScreen), findsNothing);
      }
      expect(progress.readerPosition('bahubali'), 2);
      expect(progress.comicPosition('bahubali'), 3);
      expect(tester.takeException(), isNull);
    },
  );

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? "comic" : "story"} release routes once immediately with original resume index',
      (tester) async {
        await initialize();
        final progress = Get.find<ProgressService>();
        progress.saveReaderPosition('bahubali', 2);
        progress.saveComicPosition('bahubali', 3);
        final observer = _RouteObserver();
        await mount(tester, observer: observer);
        final before = observer.pushes;
        final gesture = await tester.startGesture(
          tester.getCenter(action(comic)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(scaleOf(comic, tester), lessThan(1));
        await gesture.up();
        await tester.pump();
        expect(
          observer.pushes,
          before + 1,
          reason: 'No wait for spring settling',
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.byType(comic ? ComicReaderScreen : StoryReaderScreen),
          findsOneWidget,
        );
        expect(
          comic
              ? Get.find<ComicController>().currentPage.value
              : Get.find<ReaderController>().currentPage.value,
          comic ? 3 : 2,
        );
        expect(observer.pushes, before + 1);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'all eight palettes, appearances and locales preserve actions and bounds at 320dp',
    (tester) async {
      final theme = await initialize();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final language = Get.find<LanguageService>();
      for (final palette in AppColorTheme.values) {
        for (final dark in [false, true]) {
          theme.setColorTheme(palette);
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          for (final locale in LanguageService.supported) {
            language.currentLocale.value = locale;
            Get.locale = locale;
            await tester.pumpWidget(
              GetMaterialApp(
                translations: AppTranslations(),
                locale: locale,
                theme: theme.themeData,
                home: BahubaliDetailScreen(
                  storyOverride: storyForId('bahubali'),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(SpringPressFeedback), findsNWidgets(5));
            expect(
              find.ancestor(
                of: find.byKey(const ValueKey('nav_search_glass')),
                matching: find.byType(SpringPressFeedback),
              ),
              findsOneWidget,
            );
            expect(find.text('read_story'.tr), findsOneWidget);
            expect(find.text('read_comic'.tr), findsOneWidget);
            for (final comic in [false, true]) {
              await revealActions(tester);
              expect(
                tester.getSize(action(comic)).height,
                greaterThanOrEqualTo(104),
              );
              expect(
                tester.getRect(action(comic)).bottom,
                lessThanOrEqualTo(564),
              );
              expect(scaleOf(comic, tester), 1);
            }
            expect(
              tester.takeException(),
              isNull,
              reason: '${palette.name}/$dark/${locale.languageCode}',
            );
          }
        }
      }
    },
  );
}
