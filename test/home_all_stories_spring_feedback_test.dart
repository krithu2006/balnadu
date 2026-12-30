import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import 'color_theme_test.dart' show initialize;

Finder _key(String value) => find.byKey(ValueKey(value));

Finder _feedback(Finder control) => find
    .ancestor(of: control, matching: find.byType(SpringPressFeedback))
    .first;

double _scale(WidgetTester tester, Finder control) => tester
    .widget<Transform>(
      find
          .descendant(of: _feedback(control), matching: find.byType(Transform))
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

Future<void> _mount(
  WidgetTester tester,
  Widget home, {
  NavigatorObserver? observer,
  bool reduced = false,
  Locale locale = LanguageService.english,
}) async {
  final theme = Get.find<AppThemeService>();
  Get.find<LanguageService>().currentLocale.value = locale;
  Get.locale = locale;
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      navigatorObservers: [?observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _showControl(WidgetTester tester, Finder control) async {
  await Scrollable.ensureVisible(tester.element(control), alignment: .3);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

Future<TestGesture> _press(WidgetTester tester, Finder control) async {
  final gesture = await tester.startGesture(tester.getCenter(control));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  return gesture;
}

ScrollableState _scrollState(WidgetTester tester, Finder scrollView) =>
    tester.state<ScrollableState>(
      find.descendant(of: scrollView, matching: find.byType(Scrollable)).first,
    );

void main() {
  setUp(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
  });
  tearDown(Get.reset);

  void phone(WidgetTester tester, {double width = 390}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  for (final id in ['home_featured_bahubali', 'home_story_parshvanath']) {
    testWidgets('$id compresses as a whole and opens the correct detail once', (
      tester,
    ) async {
      await initialize();
      phone(tester);
      final observer = _RouteObserver();
      await _mount(tester, HomeScreen(), observer: observer);
      final control = _key(id);
      await _showControl(tester, control);
      final feedback = _feedback(control);
      final bounds = tester.getRect(feedback);
      final before = observer.pushes;
      final gesture = await _press(tester, control);
      expect(_scale(tester, control), inExclusiveRange(.97, 1));
      expect(tester.getRect(feedback), bounds);
      final artwork = find.descendant(
        of: feedback,
        matching: find.byType(Image),
      );
      expect(artwork, findsWidgets);
      expect(
        find.descendant(of: feedback, matching: find.byType(InkWell)),
        findsOneWidget,
      );
      await gesture.up();
      await tester.pump();
      expect(observer.pushes, before + 1);
      await tester.pumpAndSettle();
      final detail = tester.widget<BahubaliDetailScreen>(
        find.byType(BahubaliDetailScreen),
      );
      expect(
        detail.storyOverride!.id,
        id == 'home_featured_bahubali' ? 'bahubali' : 'parshvanath',
      );
      expect(observer.pushes, before + 1);
      Get.back();
      await tester.pumpAndSettle();
      expect(_scale(tester, control), 1);
      expect(tester.getRect(feedback), bounds);
      expect(tester.takeException(), isNull);
    });
  }

  for (final comic in [false, true]) {
    testWidgets(
      '${comic ? "comic" : "story"} continuation preserves progress and resumes once',
      (tester) async {
        await initialize();
        phone(tester);
        final progress = Get.find<ProgressService>();
        progress.saveReaderPosition('bahubali', 2);
        progress.saveComicPosition('bahubali', 3);
        final observer = _RouteObserver();
        await _mount(tester, HomeScreen(), observer: observer);
        final control = _key(
          'home_continue_${comic ? 'comic' : 'story'}_bahubali',
        );
        await _showControl(tester, control);
        final progressBar = tester.widget<LinearProgressIndicator>(
          find.descendant(
            of: _feedback(control),
            matching: find.byType(LinearProgressIndicator),
          ),
        );
        expect(
          progressBar.value,
          (comic ? 4 : 3) /
              (comic
                  ? comicPagesForStory('bahubali').length
                  : bahubaliStory().pages.length),
        );
        final cancelled = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await cancelled.cancel();
        await tester.pumpAndSettle();
        expect(_scale(tester, control), 1);
        expect(progress.readerPosition('bahubali'), 2);
        expect(progress.comicPosition('bahubali'), 3);
        final before = observer.pushes;
        final gesture = await _press(tester, control);
        await gesture.up();
        await tester.pump();
        expect(observer.pushes, before + 1);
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

  for (final home in [true, false]) {
    testWidgets(
      '${home ? "Home" : "All Stories"} vertical drag cancels the production card press',
      (tester) async {
        await initialize();
        phone(tester);
        final observer = _RouteObserver();
        await _mount(
          tester,
          home ? HomeScreen() : const AllStoriesPage(),
          observer: observer,
        );
        final control = _key(
          home ? 'home_featured_bahubali' : 'all_stories_card_bahubali',
        );
        await _showControl(tester, control);
        final scroll = _scrollState(
          tester,
          _key(home ? 'home_scroll' : 'all_stories_list'),
        );
        final offset = scroll.position.pixels;
        final before = observer.pushes;
        final gesture = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await gesture.moveBy(const Offset(0, -70));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -40));
        await tester.pumpAndSettle();
        expect(scroll.position.pixels, greaterThan(offset));
        expect(_scale(tester, control), 1);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(observer.pushes, before);
        expect(find.byType(BahubaliDetailScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'nested continuation shelf swipe scrolls without opening a reader',
    (tester) async {
      await initialize();
      phone(tester);
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali', 2);
      progress.saveComicPosition('bahubali', 3);
      final observer = _RouteObserver();
      await _mount(tester, HomeScreen(), observer: observer);
      final control = _key('home_continue_story_bahubali');
      final shelf = _scrollState(tester, _key('home_continue_shelf'));
      final before = observer.pushes;
      final gesture = await _press(tester, control);
      expect(_scale(tester, control), lessThan(1));
      await gesture.moveBy(const Offset(-90, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(-70, 0));
      await tester.pumpAndSettle();
      expect(shelf.position.pixels, greaterThan(0));
      expect(_scale(tester, control), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(observer.pushes, before);
      expect(find.byType(StoryReaderScreen), findsNothing);
      expect(find.byType(ComicReaderScreen), findsNothing);
      expect(progress.readerPosition('bahubali'), 2);
      expect(progress.comicPosition('bahubali'), 3);
    },
  );

  testWidgets(
    'All Stories press releases immediately into the selected story',
    (tester) async {
      await initialize();
      phone(tester);
      final observer = _RouteObserver();
      await _mount(tester, const AllStoriesPage(), observer: observer);
      final control = _key('all_stories_card_shravanabelagola');
      await _showControl(tester, control);
      final feedback = _feedback(control);
      final bounds = tester.getRect(feedback);
      final before = observer.pushes;
      final gesture = await _press(tester, control);
      expect(_scale(tester, control), lessThan(1));
      expect(tester.getRect(feedback), bounds);
      await gesture.up();
      await tester.pump();
      expect(observer.pushes, before + 1);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BahubaliDetailScreen>(find.byType(BahubaliDetailScreen))
            .storyOverride!
            .id,
        'shravanabelagola',
      );
      expect(observer.pushes, before + 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rapid production card taps settle and preserve the edge target',
    (tester) async {
      await initialize();
      phone(tester);
      var activations = 0;
      await _mount(
        tester,
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: HomeLandscapeStoryCard(
                story: bahubaliStory(),
                started: false,
                onTap: () => activations++,
              ),
            ),
          ),
        ),
      );
      final control = _key('home_story_bahubali');
      final bounds = tester.getRect(_feedback(control));
      for (var tap = 0; tap < 10; tap++) {
        final gesture = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await gesture.up();
        expect(activations, tap + 1);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(_scale(tester, control), 1);
      expect(tester.getRect(_feedback(control)), bounds);
      final held = await _press(tester, control);
      await tester.pumpAndSettle();
      expect(_scale(tester, control), .983);
      await held.up();
      final edge = Offset(bounds.right - 1, bounds.center.dy);
      final edgeTap = await tester.startGesture(edge);
      await edgeTap.up();
      await tester.pumpAndSettle();
      expect(activations, 12);
      expect(_scale(tester, control), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('production Home card retains native keyboard activation', (
    tester,
  ) async {
    await initialize();
    phone(tester);
    var activations = 0;
    await _mount(
      tester,
      Scaffold(
        body: HomeLandscapeStoryCard(
          story: bahubaliStory(),
          started: false,
          onTap: () => activations++,
        ),
      ),
    );
    final control = _key('home_story_bahubali');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      await tester.sendKeyDownEvent(key);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_scale(tester, control), 1);
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
    }
    expect(activations, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home utility action compresses and keeps its original menu', (
    tester,
  ) async {
    await initialize();
    phone(tester);
    await _mount(tester, HomeScreen());
    final control = _key('home_utility_menu_button');
    final bounds = tester.getRect(_feedback(control));
    final gesture = await _press(tester, control);
    expect(_scale(tester, control), lessThan(1));
    expect(tester.getRect(_feedback(control)), bounds);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_key('home_utility_menu'), findsOneWidget);
    await tester.tap(_key('home_menu_close'));
    await tester.pumpAndSettle();
    expect(_key('home_utility_menu'), findsNothing);
    expect(_scale(tester, control), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion suppresses Home and All Stories compression', (
    tester,
  ) async {
    await initialize();
    phone(tester);
    for (final home in [true, false]) {
      final observer = _RouteObserver();
      await _mount(
        tester,
        home ? HomeScreen() : const AllStoriesPage(),
        observer: observer,
        reduced: true,
      );
      final control = _key(
        home ? 'home_featured_bahubali' : 'all_stories_card_bahubali',
      );
      final before = observer.pushes;
      final gesture = await _press(tester, control);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_scale(tester, control), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(observer.pushes, before + 1);
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'only separate Search compresses while the navigation track stays fixed',
    (tester) async {
      await initialize();
      phone(tester);
      await _mount(tester, HomeScreen());
      final navigation = find.byType(GlassNavCluster);
      final bounds = tester.getRect(navigation);
      expect(
        find.descendant(
          of: navigation,
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: _key("nav_search_glass"),
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: _key("nav_home_profile_glass"),
          matching: find.byType(SpringPressFeedback),
        ),
        findsNothing,
      );
      final press = await tester.startGesture(
        tester.getCenter(_key("nav_search_glass")),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getRect(navigation), bounds);
      await press.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<GlassNavCluster>(navigation).selectedIndex, 0);
      expect(
        find.ancestor(
          of: navigation,
          matching: find.byType(SpringPressFeedback),
        ),
        findsNothing,
      );
      await tester.tap(find.text('profile'.tr));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileTab), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ProfileTab),
          matching: find.byType(SpringPressFeedback),
        ),
        findsWidgets,
      );
      expect(tester.getRect(navigation), bounds);
      expect(tester.widget<GlassNavCluster>(navigation).selectedIndex, 2);
      await tester.tap(find.text('home'.tr));
      await tester.pumpAndSettle();
      expect(_key('home_featured_bahubali'), findsOneWidget);
      expect(tester.widget<GlassNavCluster>(navigation).selectedIndex, 0);
      expect(tester.getRect(navigation), bounds);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'View All keeps navigation and the existing Search filter state',
    (tester) async {
      await initialize();
      phone(tester);
      await _mount(tester, const Scaffold(body: SearchTab()));
      await tester.tap(_key('discover_view_all'));
      await tester.pumpAndSettle();
      expect(find.byType(AllStoriesPage), findsNothing);
      expect(_key('discover_story_shravanabelagola'), findsOneWidget);
      expect(_key('discover_filter'), findsNothing);
      await tester.tap(_key('discover_section'));
      await tester.pumpAndSettle();
      await tester.tap(_key('discover_filter'));
      await tester.pumpAndSettle();
      await tester.tap(_key('discover_chip_Ahimsa'));
      await tester.pumpAndSettle();
      await tester.tap(_key('show_results'));
      await tester.pumpAndSettle();
      final controller = Get.find<SearchTabController>();
      expect(controller.filters.value.values, contains('Ahimsa'));
      expect(_key('discover_story_shravanabelagola'), findsNothing);
      await tester.tap(_key('discover_story_bahubali'));
      await tester.pumpAndSettle();
      await tester.tap(_key('story_detail_back'));
      await tester.pumpAndSettle();
      expect(controller.filters.value.values, contains('Ahimsa'));
      expect(_key('discover_story_shravanabelagola'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'eight palettes, two modes and three locales retain resting bounds',
    (tester) async {
      final theme = await initialize();
      phone(tester, width: 320);
      for (final palette in AppColorTheme.values) {
        for (final dark in [false, true]) {
          theme.setColorTheme(palette);
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          for (final locale in LanguageService.supported) {
            for (final home in [true, false]) {
              await _mount(
                tester,
                home ? HomeScreen() : const AllStoriesPage(),
                locale: locale,
              );
              final control = _key(
                home ? 'home_featured_bahubali' : 'all_stories_card_bahubali',
              );
              expect(_scale(tester, control), 1);
              expect(
                tester.getSize(_feedback(control)).width,
                home ? 288 : 284,
              );
              expect(find.text(bahubaliStory().title), findsWidgets);
              expect(
                tester.takeException(),
                isNull,
                reason: '${palette.name}/$dark/${locale.languageCode}/$home',
              );
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
            }
          }
        }
      }
    },
  );
}
