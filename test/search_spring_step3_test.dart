import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'color_theme_test.dart' show initialize;

Finder key(String name) => find.byKey(ValueKey(name));
Finder feedback(Finder control) => find
    .ancestor(of: control, matching: find.byType(SpringPressFeedback))
    .first;
double scale(WidgetTester t, Finder control) => t
    .widget<Transform>(
      find
          .descendant(of: feedback(control), matching: find.byType(Transform))
          .first,
    )
    .transform
    .storage[0];

class RouteCounter extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Future<void> mount(
  WidgetTester t, {
  bool reduced = false,
  NavigatorObserver? observer,
  double width = 390,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final theme = Get.find<AppThemeService>();
  await t.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: Get.locale ?? LanguageService.english,
      theme: theme.themeData,
      navigatorObservers: [?observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: const Scaffold(body: SearchTab()),
    ),
  );
  await t.pumpAndSettle();
}

Future<TestGesture> press(WidgetTester t, Finder control) async {
  final gesture = await t.startGesture(t.getCenter(control));
  await t.pump();
  await t.pump(const Duration(milliseconds: 60));
  return gesture;
}

Future<void> show(WidgetTester t, Finder control) async {
  await t.ensureVisible(control);
  await t.pumpAndSettle();
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(Get.reset);
  testWidgets(
    'search card compresses and original story route activates once without waiting',
    (t) async {
      await initialize();
      final routes = RouteCounter();
      Get.find<ProgressService>().saveReaderPosition('bahubali', 2);
      await mount(t, observer: routes);
      final card = key('discover_story_bahubali');
      final bounds = t.getRect(feedback(card));
      final cancelled = await press(t, card);
      expect(scale(t, card), lessThan(1));
      expect(t.getRect(feedback(card)), bounds);
      await cancelled.cancel();
      await t.pumpAndSettle();
      expect(scale(t, card), 1);
      final count = routes.pushes;
      final g = await press(t, card);
      await g.up();
      await t.pump();
      expect(routes.pushes, count + 1);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(Get.find<ReaderController>().currentPage.value, 2);
      expect(routes.pushes, count + 1);
      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('nested comic badge retains comic route and single activation', (
    t,
  ) async {
    await initialize();
    final routes = RouteCounter();
    Get.find<ProgressService>().saveComicPosition('bahubali', 3);
    await mount(t, observer: routes);
    final before = routes.pushes;
    await t.tap(key('discover_comic_bahubali'));
    await t.pump();
    expect(routes.pushes, before + 1);
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    expect(find.byType(StoryReaderScreen), findsNothing);
    expect(Get.find<ComicController>().currentPage.value, 3);
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'View All springs and preserves real All Stories selection and Search filters',
    (t) async {
      await initialize();
      await mount(t);
      final chip = key('discover_chip_Ahimsa');
      await show(t, chip);
      final cancelled = await press(t, chip);
      expect(scale(t, chip), lessThan(1));
      await cancelled.cancel();
      await t.pumpAndSettle();
      expect(Get.find<SearchTabController>().selectedTags, isEmpty);
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(Get.find<SearchTabController>().selectedTags, contains('Ahimsa'));
      final viewAll = key('discover_view_all');
      t
          .state<ScrollableState>(
            find
                .descendant(
                  of: key('discover_scroll_view'),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      await show(t, viewAll);
      final g = await press(t, viewAll);
      expect(scale(t, viewAll), lessThan(1));
      await g.up();
      await t.pumpAndSettle();
      expect(find.byType(AllStoriesPage), findsOneWidget);
      expect(key('all_stories_card_shravanabelagola'), findsOneWidget);
      await t.tap(key('all_stories_back_button'));
      await t.pumpAndSettle();
      expect(Get.find<SearchTabController>().selectedTags, contains('Ahimsa'));
      expect(key('discover_story_shravanabelagola'), findsNothing);
    },
  );
  testWidgets(
    'live text entry does not scale field; clear action springs and clears exactly',
    (t) async {
      await initialize();
      await mount(t);
      final field = find.byType(TextField);
      expect(
        find.ancestor(of: field, matching: find.byType(SpringPressFeedback)),
        findsNothing,
      );
      await t.enterText(field, 'Bahubali');
      await t.pumpAndSettle();
      final controller = Get.find<SearchTabController>();
      expect(controller.query.value, 'Bahubali');
      expect(controller.textController.text, 'Bahubali');
      expect(key('discover_story_shravanabelagola'), findsNothing);
      final clear = key('discover_clear_search');
      final cancelled = await press(t, clear);
      expect(scale(t, clear), lessThan(1));
      await cancelled.cancel();
      await t.pumpAndSettle();
      expect(controller.query.value, 'Bahubali');
      await t.tap(clear);
      await t.pumpAndSettle();
      expect(controller.query.value, isEmpty);
      expect(controller.textController.text, isEmpty);
      expect(key('discover_story_shravanabelagola'), findsOneWidget);
    },
  );
  testWidgets(
    'vertical result drag restores spring and scrolls without navigating',
    (t) async {
      await initialize();
      final routes = RouteCounter();
      await mount(t, observer: routes);
      final card = key('discover_story_bahubali');
      final scroll = t.state<ScrollableState>(
        find
            .descendant(
              of: key('discover_scroll_view'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final before = routes.pushes;
      final g = await press(t, card);
      await g.moveBy(const Offset(0, -90));
      await t.pump();
      await g.moveBy(const Offset(0, -60));
      await t.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));
      expect(scale(t, card), 1);
      await g.up();
      await t.pumpAndSettle();
      expect(routes.pushes, before);
      expect(find.byType(StoryReaderScreen), findsNothing);
    },
  );
  testWidgets(
    'horizontal filter swipe cancels selection and rapid taps settle',
    (t) async {
      await initialize();
      await mount(t);
      final chip = key('discover_chip_Ahimsa');
      await show(t, chip);
      final g = await press(t, chip);
      await g.moveBy(const Offset(-90, 0));
      await t.pump();
      await g.moveBy(const Offset(-70, 0));
      await g.up();
      await t.pumpAndSettle();
      expect(Get.find<SearchTabController>().selectedTags, isEmpty);
      final rail = t.state<ScrollableState>(
        find.descendant(
          of: key('discover_search_virtues_label_rail'),
          matching: find.byType(Scrollable),
        ),
      );
      rail.position.jumpTo(0);
      await t.pumpAndSettle();
      for (var i = 0; i < 8; i++) {
        await t.tap(chip);
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pumpAndSettle();
      expect(Get.find<SearchTabController>().selectedTags, isEmpty);
      expect(scale(t, chip), 1);
    },
  );
  testWidgets('reduced motion keeps actions functional without compression', (
    t,
  ) async {
    await initialize();
    await mount(t, reduced: true);
    final control = key('discover_view_all');
    final g = await press(t, control);
    expect(scale(t, control), 1);
    await g.up();
    await t.pumpAndSettle();
    expect(find.byType(AllStoriesPage), findsOneWidget);
  });
  testWidgets('native keyboard View All activates immediately without scale', (
    t,
  ) async {
    await initialize();
    final routes = RouteCounter();
    await mount(t, observer: routes);
    final control = key('discover_view_all');
    final label = find
        .descendant(of: control, matching: find.byType(Text))
        .first;
    Focus.of(t.element(label)).requestFocus();
    await t.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);
    final before = routes.pushes;
    await t.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(routes.pushes, before + 1);
    await t.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.byType(AllStoriesPage), findsOneWidget);
    expect(routes.pushes, before + 1);
  });
  testWidgets(
    'Search eight palettes both modes three locales retain geometry and labels',
    (t) async {
      final theme = await initialize();
      for (final palette in AppColorTheme.values) {
        for (final dark in [false, true]) {
          theme.setColorTheme(palette);
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          for (final locale in LanguageService.supported) {
            Get.locale = locale;
            Get.find<LanguageService>().currentLocale.value = locale;
            await mount(t, width: 320);
            expect(key('discover_view_all'), findsOneWidget);
            expect(find.text('view_all'.tr), findsOneWidget);
            expect(scale(t, key('discover_story_bahubali')), 1);
            expect(
              t.takeException(),
              isNull,
              reason: '${palette.name}/$dark/${locale.languageCode}',
            );
            await t.pumpWidget(const SizedBox());
            await t.pump();
          }
        }
      }
    },
  );
}
