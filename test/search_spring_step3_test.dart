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
import 'package:jain_stories_app/data/discovery_text.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'color_theme_test.dart' show initialize;

Finder key(String name) => find.byKey(ValueKey(name));
Finder feedback(Finder control) => control;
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
    'IME connection survives keyboard insets and first character through clear',
    (t) async {
      await initialize();
      await mount(t);
      final field = find.byType(TextField);
      await t.showKeyboard(field);
      final editable = t.state<EditableTextState>(find.byType(EditableText));
      t.view.viewInsets = const FakeViewPadding(bottom: 355);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      for (final text in ['b', 'ba', 'bah', 'bahubali', '']) {
        t.testTextInput.enterText(text);
        await t.pumpAndSettle();
        expect(
          t.state<EditableTextState>(find.byType(EditableText)),
          same(editable),
        );
        expect(t.testTextInput.isVisible, isTrue);
        expect(Get.find<SearchTabController>().query.value, text);
      }
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();
    },
  );
  testWidgets(
    'search card compresses and original story route activates once without waiting',
    (t) async {
      await initialize();
      final routes = RouteCounter();
      Get.find<ProgressService>().saveReaderPosition('bahubali', 2);
      Get.find<SearchTabController>().library.value = true;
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
      final read = key('story_detail_read_story');
      await show(t, read);
      await t.tap(read);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(Get.find<ReaderController>().currentPage.value, 2);
      expect(routes.pushes, count + 2);
      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('detail comic action retains comic route and single activation', (
    t,
  ) async {
    await initialize();
    final routes = RouteCounter();
    Get.find<ProgressService>().saveComicPosition('bahubali', 3);
    await mount(t, observer: routes);
    final before = routes.pushes;
    Get.find<SearchTabController>().library.value = true;
    await t.pumpAndSettle();
    await t.tap(key('discover_story_bahubali'));
    await t.pumpAndSettle();
    final read = key('story_detail_read_comic');
    await show(t, read);
    await t.tap(read);
    await t.pump();
    expect(routes.pushes, before + 2);
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(ComicReaderScreen), findsOneWidget);
    expect(find.byType(StoryReaderScreen), findsNothing);
    expect(Get.find<ComicController>().currentPage.value, 3);
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Held glass follows pull and push with bounded geometry and damped overshoot',
    (t) async {
      await initialize();
      await mount(t);
      final field = key('discover_search_field');
      final box = t.getRect(field);
      final editor = t.getRect(find.byType(EditableText));
      Matrix4 matrix() => t
          .widget<Transform>(
            find.descendant(of: field, matching: find.byType(Transform)).first,
          )
          .transform;
      final g = await press(t, field);
      expect(scale(t, field), lessThan(1));
      await t.pump(const Duration(milliseconds: 300));
      expect(scale(t, field), closeTo(.969, .002));
      await g.moveBy(const Offset(66, 0));
      await t.pump();
      expect(matrix().storage[12], inInclusiveRange(3, 5));
      expect(scale(t, field), greaterThan(1));
      await g.moveBy(const Offset(-123, -38));
      await t.pump();
      expect(matrix().storage[12], lessThan(-3));
      expect(
        t.getRect(find.byType(EditableText)),
        editor,
        reason: "Only the optical surface follows the drag",
      );
      expect(matrix().storage[13], lessThan(0));
      expect(t.getRect(field), box);
      await g.cancel();
      await t.pump();
      await t.pump(const Duration(milliseconds: 160));
      expect(matrix().storage[5], greaterThan(1));
      final next = await t.startGesture(box.center);
      await t.pump();
      await next.up();
      await t.pumpAndSettle();
      expect(scale(t, field), 1);
      expect(t.getRect(field), box);
    },
  );
  testWidgets(
    'Native selection and cursor survive glass gestures, clear is immediate',
    (t) async {
      await initialize();
      await mount(t);
      final field = find.byType(TextField);
      await t.enterText(field, 'Bahubali');
      await t.pumpAndSettle();
      final c = Get.find<SearchTabController>();
      await t.longPressAt(t.getTopLeft(field) + const Offset(14, 10));
      await t.pumpAndSettle();
      expect(c.textController.selection.isCollapsed, isFalse);
      expect(c.query.value, 'Bahubali');
      await t.tap(key('discover_clear_search'));
      await t.pumpAndSettle();
      expect(c.textController.text, isEmpty);
      expect(c.query.value, isEmpty);
    },
  );
  testWidgets(
    'Scroll and horizontal drag cancel activation without moving hit targets',
    (t) async {
      await initialize();
      Get.find<SearchTabController>().library.value = true;
      final routes = RouteCounter();
      await mount(t, observer: routes);
      final count = routes.pushes;
      final card = key('discover_story_bahubali');
      for (final delta in [const Offset(100, 0), const Offset(0, -110)]) {
        await t.drag(card, delta);
        await t.pumpAndSettle();
        expect(routes.pushes, count);
      }
      final list = find
          .descendant(
            of: key('discover_scroll_view'),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(t.state<ScrollableState>(list).position.pixels, greaterThan(0));
    },
  );
  testWidgets(
    'Cancelled, rapid and interrupted filter presses never double open, reverse on system back',
    (t) async {
      await initialize();
      final routes = RouteCounter();
      await mount(t, observer: routes);
      final count = routes.pushes;
      final button = key('discover_filter');
      for (int i = 0; i < 5; i++) {
        final g = await press(t, button);
        await g.cancel();
        await t.pump(const Duration(milliseconds: 24));
      }
      expect(routes.pushes, count);
      await t.tap(button);
      await t.pump();
      await t.pump(const Duration(milliseconds: 90));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(routes.pushes, count + 1);
      expect(key('discovery_dialog'), findsNothing);
      expect(scale(t, button), 1);
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(routes.pushes, count + 2);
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
    expect(key('discover_story_bahubali'), findsOneWidget);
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
    expect(routes.pushes, before);
    await t.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(key('discover_story_bahubali'), findsOneWidget);
    expect(routes.pushes, before);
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
            expect(find.text(DiscoveryText.library.label), findsOneWidget);
            expect(scale(t, key('discover_view_all')), 1);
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
