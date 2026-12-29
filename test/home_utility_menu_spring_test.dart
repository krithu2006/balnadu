import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/home_utility_menu_route.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import 'color_theme_test.dart' show initialize;

Finder _key(String value) => find.byKey(ValueKey(value));

final _trigger = _key('home_utility_menu_button');
final _menu = _key('home_utility_menu');
final _close = _key('home_menu_close');
final _surface = _key('home_menu_morph_surface');

class _RouteObserver extends NavigatorObserver {
  final pushes = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes.add(route);
  }
}

class _HapticSpy extends BalnaduHapticService {
  _HapticSpy()
    : super(
        enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
        platform: TargetPlatform.android,
        isWeb: false,
        driver: const NoopHapticDriver(),
      );

  final attempts = <BalnaduHapticEvent>[];

  @override
  void request(
    BalnaduHapticEvent event, {
    required Object token,
    HapticRequestScope? scope,
    bool accepted = true,
    bool actionEnabled = true,
    bool valueChanged = true,
    bool cancelled = false,
  }) {
    attempts.add(event);
    super.request(
      event,
      token: token,
      scope: scope,
      accepted: accepted,
      actionEnabled: actionEnabled,
      valueChanged: valueChanged,
      cancelled: cancelled,
    );
  }
}

void _viewport(WidgetTester tester, {double width = 390}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _mount(
  WidgetTester tester, {
  NavigatorObserver? observer,
  bool reduced = false,
  bool accessible = false,
  ValueNotifier<bool>? liveReducedMotion,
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
      builder: (context, child) => liveReducedMotion == null
          ? MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                accessibleNavigation: accessible,
              ),
              child: child!,
            )
          : ValueListenableBuilder<bool>(
              valueListenable: liveReducedMotion,
              builder: (context, reduce, _) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduce),
                child: child!,
              ),
            ),
      home: HomeScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

HomeUtilityMenuRoute<dynamic> _route(WidgetTester tester) =>
    ModalRoute.of(tester.element(_surface))! as HomeUtilityMenuRoute<dynamic>;

double _progress(WidgetTester tester) => _route(tester).progress.value;

double _radius(WidgetTester tester) =>
    tester.widget<GlassSurface>(_menu).borderRadius.topLeft.x;

void _expectRect(Rect actual, Rect expected, {double tolerance = .001}) {
  expect(actual.left, closeTo(expected.left, tolerance));
  expect(actual.top, closeTo(expected.top, tolerance));
  expect(actual.width, closeTo(expected.width, tolerance));
  expect(actual.height, closeTo(expected.height, tolerance));
}

Rect _globalSemanticsRect(SemanticsNode node) {
  var rectangle = node.rect;
  SemanticsNode? current = node;
  while (current != null) {
    if (current.transform case final transform?) {
      rectangle = MatrixUtils.transformRect(transform, rectangle);
    }
    current = current.parent;
  }
  return rectangle;
}

Iterable<SemanticsNode> _liveSemantics(WidgetTester tester) sync* {
  final root = tester
      .binding
      .renderViews
      .single
      .owner!
      .semanticsOwner!
      .rootSemanticsNode!;
  Iterable<SemanticsNode> descendants(SemanticsNode node) sync* {
    yield node;
    for (final child in node.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      yield* descendants(child);
    }
  }

  yield* descendants(root);
}

double _opacity(WidgetTester tester) {
  final widget = tester.widget(_key('home_menu_fade'));
  if (widget is FadeTransition) return widget.opacity.value;
  return (widget as Opacity).opacity;
}

Future<void> _open(WidgetTester tester, {bool settle = true}) async {
  await tester.tap(_trigger);
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
  expect(_menu, findsOneWidget);
}

Future<void> _finishReducedDismissal(WidgetTester tester) async {
  // The compact endpoint paints before Flutter removes the native route.
  // Check that bounded frame cleanup directly; unrelated focus ink may still
  // animate after the menu has already disappeared.
  for (var frame = 0; frame < 6 && _menu.evaluate().isNotEmpty; frame++) {
    await tester.pump();
  }
  expect(_menu, findsNothing);
  await tester.pumpAndSettle();
}

FocusNode _buttonFocus(WidgetTester tester, Finder button) => Focus.of(
  tester.element(
    find.descendant(of: button, matching: find.byType(Icon)).first,
  ),
);

void main() {
  setUp(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
  });
  tearDown(Get.reset);

  testWidgets('opening grows from actual trigger bounds into the full menu', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final trigger = tester.getRect(_trigger);
    await _open(tester, settle: false);
    expect(_progress(tester), 0);
    expect(_opacity(tester), 0);
    _expectRect(tester.getRect(_surface), trigger);
    _expectRect(tester.getRect(_menu), trigger);
    expect(_radius(tester), 25);
    final samples = <(double, Rect, double)>[];
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final progress = _progress(tester);
      samples.add((progress, tester.getRect(_surface), _radius(tester)));
      _expectRect(tester.getRect(_menu), tester.getRect(_surface));
      expect(progress, inInclusiveRange(0, 1.03));
      expect(_opacity(tester), inInclusiveRange(0, 1));
      if (progress < .35) expect(_opacity(tester), 0);
    }
    await tester.pumpAndSettle();
    expect(_progress(tester), 1);
    expect(_opacity(tester), 1);
    final expanded = tester.getRect(_surface);
    expect(_radius(tester), 28);
    expect(expanded.width, greaterThan(trigger.width * 4));
    expect(expanded.height, greaterThan(trigger.height * 4));
    for (final (progress, actual, radius) in samples) {
      _expectRect(actual, Rect.lerp(trigger, expanded, progress.clamp(0, 1))!);
      expect(radius, closeTo(25 + 3 * progress.clamp(0, 1), .00001));
    }
    expect(_key('home_menu_scale'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing returns the same surface to the button before removal', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final trigger = tester.getRect(_trigger);
    final baselineBarriers = find.byType(ModalBarrier).evaluate().length;
    await _open(tester);
    final expanded = tester.getRect(_surface);
    await tester.tap(_close);
    await tester.pump();
    var previous = 1.0;
    var smallestWidth = expanded.width;
    var smallestHeight = expanded.height;
    var samples = 0;
    while (_surface.evaluate().isNotEmpty && samples < 90) {
      final progress = _progress(tester);
      final actual = tester.getRect(_surface);
      _expectRect(tester.getRect(_menu), actual);
      _expectRect(actual, Rect.lerp(trigger, expanded, progress.clamp(0, 1))!);
      expect(_radius(tester), closeTo(25 + 3 * progress.clamp(0, 1), .00001));
      expect(tester.widget<GlassSurface>(_menu).fill!.a, greaterThan(0));
      expect(
        _opacity(tester),
        closeTo(((progress - .35) / .65).clamp(0, 1), .00001),
      );
      expect(progress.clamp(0, 1), lessThanOrEqualTo(previous + .00001));
      expect(actual.width, lessThanOrEqualTo(smallestWidth + .001));
      expect(actual.height, lessThanOrEqualTo(smallestHeight + .001));
      previous = progress.clamp(0, 1);
      smallestWidth = actual.width;
      smallestHeight = actual.height;
      samples++;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(samples, greaterThan(5));
    expect(smallestWidth, closeTo(trigger.width, 1));
    expect(smallestHeight, closeTo(trigger.height, 1));
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(_surface, findsNothing);
    expect(_key('home_menu_scale'), findsNothing);
    expect(find.byType(ModalBarrier).evaluate().length, baselineBarriers);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final duringOpening in [false, true]) {
    testWidgets(
      'outside tap ${duringOpening ? "during opening" : "at rest"} dismisses without reaching Home',
      (tester) async {
        await initialize();
        _viewport(tester);
        final observer = _RouteObserver();
        await _mount(tester, observer: observer);
        await _open(tester, settle: !duringOpening);
        await tester.pump(const Duration(milliseconds: 16));
        final pushes = observer.pushes.length;
        await tester.tapAt(const Offset(24, 520));
        await tester.pumpAndSettle();
        expect(_menu, findsNothing);
        expect(observer.pushes, hasLength(pushes));
        expect(Get.find<HomeController>().tabIndex.value, 0);
        expect(_trigger.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final escape in [false, true]) {
    testWidgets('${escape ? "Escape" : "Android Back"} interrupts opening', (
      tester,
    ) async {
      await initialize();
      _viewport(tester);
      await _mount(tester);
      await _open(tester, settle: false);
      await tester.pump(const Duration(milliseconds: 32));
      if (escape) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(_menu, findsNothing);
      expect(_trigger.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('immediate Close reverses from its current presentation value', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 48));
    final current = _progress(tester);
    final currentRect = tester.getRect(_surface);
    tester.widget<IconButton>(_close).onPressed!();
    await tester.pump();
    expect(_progress(tester), closeTo(current, .000001));
    _expectRect(tester.getRect(_surface), currentRect);
    // The opening still has positive velocity at this early sample. A local
    // spring reversal must carry that momentum briefly before returning to
    // its close target, rather than replacing it with a zero-velocity tween.
    await tester.pump(const Duration(milliseconds: 16));
    expect(_progress(tester), greaterThan(current));
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    await _open(tester);
    expect(_progress(tester), 1);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('repeated same-frame trigger callbacks create only one menu', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    final open = tester.widget<IconButton>(_trigger).onPressed!;
    final before = observer.pushes.length;
    for (var activation = 0; activation < 12; activation++) {
      open();
    }
    await tester.pumpAndSettle();
    expect(_menu, findsOneWidget);
    expect(observer.pushes, hasLength(before + 1));
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('repeated same-frame Close callbacks retain the complete morph', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    await _open(tester);
    final expanded = tester.getRect(_surface);
    final close = tester.widget<IconButton>(_close).onPressed!;
    close();
    close();
    await tester.pump();
    expect(_surface, findsOneWidget);
    expect(_progress(tester), 1);
    _expectRect(tester.getRect(_surface), expanded);
    await tester.pump(const Duration(milliseconds: 80));
    expect(_surface, findsOneWidget);
    expect(_progress(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bulk popUntil cannot loop on an asynchronously closing menu', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    await _open(tester);
    final navigator = Navigator.of(
      tester.element(_surface),
      rootNavigator: true,
    );
    var visits = 0;
    navigator.popUntil((route) {
      // Cap visits to turn a regression into an assertion, never an infinite
      // synchronous UI loop that blocks Flutter's test timeout mechanism.
      visits++;
      return route.isFirst || visits >= 8;
    });
    expect(visits, lessThanOrEqualTo(3));
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(_menu, findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bulk stack unwind cancels a pending menu destination', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    await _open(tester);
    final navigator = Navigator.of(
      tester.element(_surface),
      rootNavigator: true,
    );
    final before = observer.pushes.length;
    tester.widget<InkWell>(_key('home_menu_settings')).onTap!();
    var visits = 0;
    navigator.popUntil((route) {
      visits++;
      return route.isFirst || visits >= 8;
    });
    expect(visits, lessThanOrEqualTo(3));
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(observer.pushes, hasLength(before));
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reopening reverses the current morph without duplicate routes', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    final open = tester.widget<IconButton>(_trigger).onPressed!;
    await _open(tester);
    final before = observer.pushes.length;
    await tester.tap(_close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final progress = _progress(tester);
    final rectangle = tester.getRect(_surface);
    expect(progress, inExclusiveRange(0, 1));
    open();
    await tester.pump();
    expect(_menu, findsOneWidget);
    expect(observer.pushes, hasLength(before));
    expect(_progress(tester), closeTo(progress, .000001));
    _expectRect(tester.getRect(_surface), rectangle);
    await tester.pump(const Duration(milliseconds: 16));
    // The closing velocity carries briefly into a reopening; geometry does
    // not jump to a new logical endpoint or restart with zero velocity.
    expect(_progress(tester), lessThan(progress));
    await tester.pumpAndSettle();
    expect(_menu, findsOneWidget);
    expect(observer.pushes, hasLength(before));
    expect(_progress(tester), 1);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the original trigger stays visible and toggles during the morph',
    (tester) async {
      await initialize();
      _viewport(tester);
      await _mount(tester);
      final bounds = tester.getRect(_trigger);
      void expectTrigger() {
        expect(_trigger.hitTestable(), findsOneWidget);
        _expectRect(tester.getRect(_trigger), bounds);
        expect(
          find.ancestor(of: _trigger, matching: find.byType(Opacity)),
          findsNothing,
        );
      }

      expectTrigger();
      await _open(tester, settle: false);
      for (var stage = 0; stage < 4; stage++) {
        expect(_surface, findsOneWidget);
        expectTrigger();
        await tester.pump(const Duration(milliseconds: 48));
      }
      await tester.pumpAndSettle();
      expectTrigger();
      await tester.tap(_trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));
      expect(_surface, findsOneWidget);
      expectTrigger();
      await tester.pumpAndSettle();
      expect(_surface, findsNothing);
      expectTrigger();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('repeated bidirectional reversals keep geometry and one route', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    final open = tester.widget<IconButton>(_trigger).onPressed!;
    final trigger = tester.getRect(_trigger);
    await _open(tester);
    final expanded = tester.getRect(_surface);
    final pushes = observer.pushes.length;
    for (var cycle = 0; cycle < 4; cycle++) {
      tester.widget<IconButton>(_close).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 64));
      final before = tester.getRect(_surface);
      final progress = _progress(tester);
      expect(progress, inExclusiveRange(0, 1));
      _expectRect(before, Rect.lerp(trigger, expanded, progress)!);
      open();
      await tester.pump();
      _expectRect(tester.getRect(_surface), before);
      expect(_progress(tester), closeTo(progress, .000001));
      await tester.pump(const Duration(milliseconds: 80));
      _expectRect(
        tester.getRect(_surface),
        Rect.lerp(trigger, expanded, _progress(tester).clamp(0, 1))!,
      );
      expect(_surface, findsOneWidget);
      expect(observer.pushes, hasLength(pushes));
    }
    await tester.pumpAndSettle();
    expect(_progress(tester), 1);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('viewport height changes leave a usable menu and clean exit', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final trigger = tester.getRect(_trigger);
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 48));
    tester.view.physicalSize = const Size(390, 740);
    await tester.pumpAndSettle();
    final expanded = tester.getRect(_surface);
    expect(expanded.top, greaterThanOrEqualTo(0));
    expect(expanded.bottom, lessThanOrEqualTo(740));
    expect(_close.hitTestable(), findsOneWidget);
    await tester.tap(_close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    _expectRect(
      tester.getRect(_surface),
      Rect.lerp(trigger, expanded, _progress(tester).clamp(0, 1))!,
    );
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settled width resize returns to the relocated real button', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final originalTrigger = tester.getRect(_trigger);
    await _open(tester);
    tester.view.physicalSize = const Size(490, 844);
    await tester.pumpAndSettle();
    final actualTrigger = tester.getRect(_trigger);
    expect(actualTrigger.left, greaterThan(originalTrigger.left + 50));
    final expanded = tester.getRect(_surface);
    final route = _route(tester);
    await tester.tap(_close);
    await tester.pump();
    _expectRect(tester.getRect(_surface), expanded);
    _expectRect(route.triggerRect, actualTrigger);
    var samples = 0;
    while (_surface.evaluate().isNotEmpty && samples < 90) {
      _expectRect(
        tester.getRect(_surface),
        Rect.lerp(actualTrigger, expanded, _progress(tester).clamp(0, 1))!,
      );
      samples++;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(samples, greaterThan(5));
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    _expectRect(tester.getRect(_trigger), actualTrigger);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the original button position reverses a closing menu', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    final triggerPosition = tester.getCenter(_trigger);
    await _open(tester);
    final before = observer.pushes.length;
    await tester.tap(_close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(_route(tester).closing, isTrue);
    await tester.tapAt(triggerPosition);
    await tester.pumpAndSettle();
    expect(observer.pushes, hasLength(before));
    expect(_menu, findsOneWidget);
    expect(_progress(tester), 1);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['settings', 'about', 'parents', 'switchChild']) {
    testWidgets(
      '$action during opening reaches its original destination once',
      (tester) async {
        await initialize();
        Get.find<ParentService>().pinLockEnabled.value = true;
        Get.find<SettingsService>().appTouchFeedbackEnabled.value = true;
        final haptics =
            Get.put<BalnaduHapticService>(_HapticSpy()) as _HapticSpy;
        _viewport(tester);
        final observer = _RouteObserver();
        await _mount(tester, observer: observer);
        await _open(tester, settle: false);
        // Bottom entries must have emerged from the expanding clip before a
        // real pointer can activate them. This is still before spring settle.
        await tester.pump(const Duration(milliseconds: 256));
        final control = _key('home_menu_$action');
        final accepted = tester.widget<InkWell>(control).onTap!;
        final before = observer.pushes.length;
        // Two activations in one frame must not duplicate a destination or pop
        // Home after the first activation starts dismissing the menu.
        await tester.tap(control);
        accepted();
        await tester.pump();
        expect(observer.pushes, hasLength(before));
        expect(_surface, findsOneWidget);
        await tester.pumpAndSettle();
        expect(_menu, findsNothing);
        expect(observer.pushes, hasLength(before + 1));
        switch (action) {
          case 'settings':
            expect(find.byType(SettingsScreen), findsOneWidget);
          case 'about':
            expect(find.byType(AboutPage), findsOneWidget);
          case 'parents':
            expect(find.byType(ParentGateScreen), findsOneWidget);
          case 'switchChild':
            expect(
              observer.pushes.skip(before).whereType<RawDialogRoute<dynamic>>(),
              hasLength(1),
            );
            expect(find.text('profile_switch_title'.tr), findsOneWidget);
        }
        expect(haptics.attempts, isNotEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('navigation and disposal during opening leave no active ticker', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 16));
    Get.offAll(() => const Scaffold(body: Text('Replacement route')));
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(find.text('Replacement route'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('native keyboard focus opens, traverses, and returns on Escape', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final triggerFocus = _buttonFocus(tester, _trigger);
    triggerFocus.requestFocus();
    await tester.pump();
    expect(triggerFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_menu, findsOneWidget);
    final closeFocus = _buttonFocus(tester, _close);
    for (var step = 0; step < 12 && !closeFocus.hasPrimaryFocus; step++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(closeFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(triggerFocus.hasPrimaryFocus, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu semantics follow the painted clip during late revelation', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester);
    final semantics = tester.ensureSemantics();
    final aboutLabel = 'settings_about_section'.tr;
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 32));
    expect(_opacity(tester), 0);
    expect(
      _liveSemantics(tester).where((node) => node.label.contains(aboutLabel)),
      isEmpty,
    );

    // Sample while contents are accessible but the final row is still partly
    // inside the expanding paint clip. Its semantic bounds must be clipped
    // with those pixels, rather than exposing the hidden full-size row.
    while (_progress(tester) <= .94) {
      await tester.pump(const Duration(milliseconds: 2));
    }
    expect(_progress(tester), lessThan(.98));
    final surface = tester.getRect(_surface);
    final layout = tester.renderObject(_surface).parent!;
    final contents = tester.renderObject(_key('home_menu_fade'));
    RenderObject clippedChild = contents;
    while (!identical(clippedChild.parent, layout)) {
      clippedChild = clippedChild.parent!;
    }
    final reportedClip = layout.describeApproximatePaintClip(clippedChild);
    expect(reportedClip, isNotNull);
    _expectRect(reportedClip!, surface);

    final label = find.bySemanticsLabel(aboutLabel);
    expect(label, findsOneWidget);
    final node = tester.getSemantics(label);
    final data = node.getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.flagsCollection.isHidden, isFalse);
    final semanticBounds = _globalSemanticsRect(node);
    final fullRow = tester.getRect(_key('home_menu_about'));
    expect(fullRow.bottom, greaterThan(surface.bottom));
    expect(semanticBounds.left, greaterThanOrEqualTo(surface.left - .01));
    expect(semanticBounds.top, greaterThanOrEqualTo(surface.top - .01));
    expect(semanticBounds.right, lessThanOrEqualTo(surface.right + .01));
    expect(semanticBounds.bottom, lessThanOrEqualTo(surface.bottom + .01));
    expect(semanticBounds.height, lessThan(fullRow.height));

    await tester.pumpAndSettle();
    final expandedNode = tester.getSemantics(find.bySemanticsLabel(aboutLabel));
    expect(
      expandedNode.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );
    expect(
      _globalSemanticsRect(expandedNode).height,
      greaterThan(semanticBounds.height),
    );
    await tester.tap(_close);
    await tester.pump();
    // ExcludeSemantics removes descendants from the live owner tree; a
    // widget finder may still observe a retained render annotation until its
    // disposal. Accessibility consumers receive this live tree.
    expect(
      _liveSemantics(tester).where((node) => node.label.contains(aboutLabel)),
      isEmpty,
    );
    await tester.pumpAndSettle();
    expect(_surface, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('language popup retains selection and its parent menu', (
    tester,
  ) async {
    await initialize();
    await Get.find<LanguageService>().init();
    Get.find<SettingsService>().appTouchFeedbackEnabled.value = true;
    final haptics = Get.put<BalnaduHapticService>(_HapticSpy()) as _HapticSpy;
    _viewport(tester);
    await _mount(tester);
    await _open(tester);
    await tester.tap(_key('home_menu_language_selector'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(LanguageService.labels['kn']!).last);
    await tester.pumpAndSettle();
    expect(
      Get.find<LanguageService>().currentLocale.value,
      LanguageService.kannada,
    );
    expect(_menu, findsOneWidget);
    expect(_progress(tester), 1);
    expect(find.text('KN'), findsOneWidget);
    expect(haptics.attempts, isNotEmpty);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme and locale rebuilds while opening preserve one menu', (
    tester,
  ) async {
    final theme = await initialize();
    await Get.find<LanguageService>().init();
    _viewport(tester);
    final observer = _RouteObserver();
    await _mount(tester, observer: observer);
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 32));
    final pushes = observer.pushes.length;
    theme.setColorTheme(AppColorTheme.peacock);
    theme.setMode(AppThemeMode.dark);
    Get.find<LanguageService>().setLanguage(LanguageService.hindi);
    await tester.pumpAndSettle();
    expect(_menu, findsOneWidget);
    expect(_progress(tester), 1);
    expect(observer.pushes, hasLength(pushes));
    expect(find.text('HI'), findsOneWidget);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion opens at rest and dismisses promptly', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester, reduced: true);
    await _open(tester, settle: false);
    expect(_progress(tester), 1);
    expect(_opacity(tester), 1);
    await tester.tap(_close);
    await tester.pump();
    expect(_progress(tester), 0);
    await _finishReducedDismissal(tester);
    expect(_menu, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('enabling reduced motion during opening immediately settles', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    await _mount(tester, liveReducedMotion: reduced);
    await _open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 32));
    expect(_progress(tester), lessThan(1));
    reduced.value = true;
    await tester.pump();
    await tester.pump();
    expect(_progress(tester), 1);
    expect(_opacity(tester), 1);
    await tester.tap(_close);
    await tester.pump();
    expect(_progress(tester), 0);
    await _finishReducedDismissal(tester);
    expect(_menu, findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('accessibleNavigation opens and closes without a spring', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    await _mount(tester, accessible: true);
    await _open(tester, settle: false);
    expect(_progress(tester), 1);
    await tester.tap(_close);
    await tester.pump();
    expect(_progress(tester), 0);
    await _finishReducedDismissal(tester);
    expect(_menu, findsNothing);
  });

  testWidgets('enabling reduced motion during closing finishes the return', (
    tester,
  ) async {
    await initialize();
    _viewport(tester);
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    await _mount(tester, liveReducedMotion: reduced);
    await _open(tester);
    await tester.tap(_close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    expect(_progress(tester), inExclusiveRange(0, 1));
    reduced.value = true;
    await tester.pump();
    expect(_progress(tester), 0);
    await _finishReducedDismissal(tester);
    expect(_menu, findsNothing);
    expect(_surface, findsNothing);
    expect(_trigger.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening and dismissal request light haptics with feedback On', (
    tester,
  ) async {
    await initialize();
    Get.find<SettingsService>().appTouchFeedbackEnabled.value = true;
    final haptics = Get.put<BalnaduHapticService>(_HapticSpy()) as _HapticSpy;
    _viewport(tester);
    await _mount(tester);
    for (var cycle = 0; cycle < 3; cycle++) {
      await _open(tester);
      if (cycle == 0) {
        await tester.tap(_close);
      } else if (cycle == 1) {
        await tester.tapAt(const Offset(24, 520));
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
    }
    expect(haptics.attempts, isNotEmpty);
    expect(Get.find<SettingsService>().appTouchFeedbackEnabled.value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'menu transitions preserve navigation bounds and Profile wrappers',
    (tester) async {
      await initialize();
      _viewport(tester);
      await _mount(tester);
      final navigation = find.byType(GlassNavCluster);
      final bounds = tester.getRect(navigation);
      final triggerFeedback = find
          .ancestor(of: _trigger, matching: find.byType(SpringPressFeedback))
          .first;
      final originalTrigger = tester.widget<SpringPressFeedback>(
        triggerFeedback,
      );
      final originalTriggerState = tester.state(triggerFeedback);
      await _open(tester);
      expect(tester.getRect(navigation), bounds);
      await tester.tap(_close);
      await tester.pumpAndSettle();
      expect(tester.getRect(navigation), bounds);
      final retainedTrigger = tester.widget<SpringPressFeedback>(
        triggerFeedback,
      );
      expect(tester.state(triggerFeedback), same(originalTriggerState));
      expect(retainedTrigger.enabled, originalTrigger.enabled);
      expect(retainedTrigger.loading, originalTrigger.loading);
      expect(retainedTrigger.builder, isNotNull);
      expect(
        find.descendant(
          of: navigation,
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: _key('nav_search_glass'),
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: _key('nav_home_profile_glass'),
          matching: find.byType(SpringPressFeedback),
        ),
        findsNothing,
      );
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
      expect(_key('home_menu_scale'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ProfileTab),
          matching: find.byType(SpringPressFeedback),
        ),
        findsWidgets,
      );
      expect(tester.getRect(navigation), bounds);
      expect(tester.takeException(), isNull);
    },
  );

  for (final palette in AppColorTheme.values) {
    for (final dark in [false, true]) {
      for (final locale in LanguageService.supported) {
        testWidgets(
          'menu at rest ${palette.name}/${dark ? "dark" : "light"}/${locale.languageCode}',
          (tester) async {
            final theme = await initialize();
            theme.setColorTheme(palette);
            theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
            _viewport(tester, width: 320);
            await _mount(tester, locale: locale);
            await _open(tester);
            expect(_progress(tester), 1);
            expect(_opacity(tester), 1);
            expect(tester.getSize(_menu).width, 288);
            expect(find.text('home_menu'.tr), findsWidgets);
            for (final action in [
              'switchChild',
              'parents',
              'settings',
              'about',
            ]) {
              expect(_key('home_menu_$action').hitTestable(), findsOneWidget);
            }
            expect(
              _key('home_menu_language_selector').hitTestable(),
              findsOneWidget,
            );
            await tester.tap(_close);
            await tester.pumpAndSettle();
            expect(_menu, findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
