import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/utils/request_accepted_haptic.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';
import 'package:jain_stories_app/widgets/story_list_card.dart';

import 'color_theme_test.dart' show initialize;

// This VM-only test writes observations from its actual assertions. A recorded
// dispatch means a fake driver was invoked; it does not prove phone vibration.
final _observations = <Map<String, Object?>>[];

class _Clock {
  Duration now = Duration.zero;
  Duration read() => now;
  void advance(int milliseconds) => now += Duration(milliseconds: milliseconds);
}

class _RecordingDriver implements HapticDriver {
  _RecordingDriver(this.clock);
  final _Clock clock;
  final dispatches = <Map<String, Object>>[];
  Future<void> Function()? result;

  @override
  Future<void> play(HapticSignal signal) {
    dispatches.add({'signal': signal.name, 'atMs': clock.now.inMilliseconds});
    return result?.call() ?? Future<void>.value();
  }
}

class _Attempt {
  _Attempt(
    this.event,
    this.token,
    this.atMs,
    this.accepted,
    this.actionEnabled,
    this.cancelled,
  );
  final BalnaduHapticEvent event;
  final Object token;
  final int atMs;
  final bool accepted;
  final bool actionEnabled;
  final bool cancelled;
}

class _RecordingService extends BalnaduHapticService {
  _RecordingService({
    required super.enabled,
    required this.testClock,
    required super.driver,
    super.platform = TargetPlatform.android,
    super.isWeb = false,
  }) : super(clock: testClock.read);

  final _Clock testClock;
  final attempts = <_Attempt>[];
  bool throwOnRequest = false;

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
    attempts.add(
      _Attempt(
        event,
        token,
        testClock.now.inMilliseconds,
        accepted,
        actionEnabled,
        cancelled,
      ),
    );
    if (throwOnRequest) throw StateError('Injected optional-service failure');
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

class _Fixture {
  _Fixture({
    bool enabled = true,
    TargetPlatform platform = TargetPlatform.android,
    bool isWeb = false,
  }) {
    Get.find<SettingsService>().appTouchFeedbackEnabled.value = enabled;
    driver = _RecordingDriver(clock);
    service = _RecordingService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      testClock: clock,
      driver: driver,
      platform: platform,
      isWeb: isWeb,
    );
    Get.put<BalnaduHapticService>(service);
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }

  final clock = _Clock();
  late final _RecordingDriver driver;
  late final _RecordingService service;

  void record(String scenario, {Map<String, Object?> facts = const {}}) {
    final tokens = <Object>[];
    final attempts = service.attempts.map((attempt) {
      var tokenId = tokens.indexWhere(
        (token) => identical(token, attempt.token),
      );
      if (tokenId < 0) {
        tokenId = tokens.length;
        tokens.add(attempt.token);
      }
      return {
        'event': attempt.event.name,
        'atMs': attempt.atMs,
        'tokenIdWithinScenario': tokenId + 1,
        'tokenRuntimeType': attempt.token.runtimeType.toString(),
        'accepted': attempt.accepted,
        'actionEnabled': attempt.actionEnabled,
        'cancelled': attempt.cancelled,
      };
    }).toList();
    _observations.add({
      'scenario': scenario,
      'result': 'passed assertions',
      'requestAttempts': attempts.length,
      'driverDispatches': driver.dispatches.length,
      'attempts': attempts,
      'dispatches': List.of(driver.dispatches),
      ...facts,
    });
  }
}

class _RouteObserver extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

enum _Target {
  readStory,
  readComic,
  spotlight,
  explore,
  continueStory,
  continueComic,
  allStories,
}

extension on _Target {
  String get controlKey => switch (this) {
    _Target.readStory => 'story_detail_read_story',
    _Target.readComic => 'story_detail_read_comic',
    _Target.spotlight => 'home_featured_bahubali',
    _Target.explore => 'home_story_parshvanath',
    _Target.continueStory => 'home_continue_story_bahubali',
    _Target.continueComic => 'home_continue_comic_bahubali',
    _Target.allStories => 'all_stories_card_shravanabelagola',
  };

  bool get isComic =>
      this == _Target.readComic || this == _Target.continueComic;
  bool get isReader =>
      isComic || this == _Target.readStory || this == _Target.continueStory;
  bool get isHome =>
      this == _Target.spotlight ||
      this == _Target.explore ||
      this == _Target.continueStory ||
      this == _Target.continueComic;

  Widget get screen {
    if (isHome) return HomeScreen();
    if (this == _Target.allStories) return const AllStoriesPage();
    return BahubaliDetailScreen(storyOverride: bahubaliStory());
  }
}

Finder _key(String value) => find.byKey(ValueKey(value));

Future<void> _mount(
  WidgetTester tester,
  Widget screen, {
  NavigatorObserver? observer,
  bool reduced = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final theme = Get.find<AppThemeService>();
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: LanguageService.english,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      navigatorObservers: [?observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}

void _saveProgress() {
  final progress = Get.find<ProgressService>();
  progress.saveReaderPosition('bahubali', 2);
  progress.saveComicPosition('bahubali', 3);
}

Future<void> _show(WidgetTester tester, Finder control) async {
  await Scrollable.ensureVisible(tester.element(control), alignment: .3);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

Finder _ink(Finder control) =>
    find.descendant(of: control, matching: find.byType(InkWell)).first;

VoidCallback _nativeAction(WidgetTester tester, _Target target) {
  final control = _key(target.controlKey);
  final widget = tester.widget(control);
  return widget is InkWell
      ? widget.onTap!
      : tester.widget<InkWell>(_ink(control)).onTap!;
}

Future<TestGesture> _down(WidgetTester tester, Finder control) async {
  final gesture = await tester.startGesture(tester.getCenter(control));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  return gesture;
}

Future<void> _expectDestination(WidgetTester tester, _Target target) async {
  await tester.pump(const Duration(milliseconds: 500));
  if (target.isReader) {
    expect(
      find.byType(target.isComic ? ComicReaderScreen : StoryReaderScreen),
      findsOneWidget,
    );
    expect(
      target.isComic
          ? Get.find<ComicController>().currentPage.value
          : Get.find<ReaderController>().currentPage.value,
      target.isComic ? 3 : 2,
    );
  } else {
    expect(
      tester
          .widget<BahubaliDetailScreen>(find.byType(BahubaliDetailScreen))
          .storyOverride!
          .id,
      target == _Target.explore
          ? 'parshvanath'
          : target == _Target.allStories
          ? 'shravanabelagola'
          : 'bahubali',
    );
  }
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(Get.reset);
  tearDownAll(() {
    final file = File('.codex-review/h2b_haptic/h2a_regression_trace.json');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'schemaVersion': 1,
        'generatedBy': 'test/h2a_haptic_integration_test.dart',
        'evidenceType':
            'Flutter widget tests with recording H1 driver and deterministic clock',
        'physicalAndroidVerification':
            'pending; fake-driver calls do not establish hardware vibration',
        'timeMeaning':
            'atMs is the injected H1 policy clock, not measured UI or device latency',
        'tokenMeaning':
            'opaque token identities are numbered independently within each scenario',
        'scenarioCount': _observations.length,
        'scenarios': _observations,
      }),
    );
  });

  for (final target in _Target.values) {
    for (final enabled in [true, false]) {
      testWidgets(
        '${target.name}: Android ${enabled ? "On" : "Off"} accepts once and routes immediately',
        (tester) async {
          await initialize();
          if (target.isReader) _saveProgress();
          final f = _Fixture(enabled: enabled);
          // A never-completing platform operation must never delay navigation.
          f.driver.result = () => Completer<void>().future;
          final observer = _RouteObserver();
          await _mount(tester, target.screen, observer: observer);
          final control = _key(target.controlKey);
          await _show(tester, control);
          final before = observer.pushes;
          expect(
            f.service.attempts,
            isEmpty,
            reason: 'build and scrolling are silent',
          );
          final gesture = await _down(tester, control);
          expect(
            f.service.attempts,
            isEmpty,
            reason: 'pointer-down is visual only',
          );
          await gesture.up();
          expect(f.service.attempts, hasLength(1));
          expect(f.service.attempts.single.event, BalnaduHapticEvent.light);
          expect(f.service.attempts.single.token.runtimeType, Object);
          expect(f.driver.dispatches, hasLength(enabled ? 1 : 0));
          await tester.pump();
          expect(
            observer.pushes,
            before + 1,
            reason: 'reader/detail push does not await the unresolved driver',
          );
          await _expectDestination(tester, target);
          expect(observer.pushes, before + 1);
          f.record(
            '${target.name}_android_${enabled ? "on" : "off"}',
            facts: {
              'controlKey': target.controlKey,
              'pointerDownAttempts': 0,
              'navigationPushes': observer.pushes - before,
              'destinationVerified': true,
              'resumeIndexVerified': target.isReader
                  ? (target.isComic ? 3 : 2)
                  : null,
              'driverNeverCompletes': true,
              'nestedDuplicateAttempts': 0,
            },
          );
          await _dispose(tester);
        },
      );
    }

    testWidgets(
      '${target.name}: held and cancelled native press stays silent',
      (tester) async {
        await initialize();
        if (target.isReader) _saveProgress();
        final f = _Fixture();
        final observer = _RouteObserver();
        await _mount(tester, target.screen, observer: observer);
        final control = _key(target.controlKey);
        await _show(tester, control);
        final before = observer.pushes;
        final gesture = await _down(tester, control);
        await tester.pump(const Duration(milliseconds: 900));
        expect(
          f.service.attempts,
          isEmpty,
          reason: 'a long hold without accepted native activation is silent',
        );
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(f.service.attempts, isEmpty);
        expect(f.driver.dispatches, isEmpty);
        expect(observer.pushes, before);
        expect(
          Get.find<ProgressService>().readerPosition('bahubali'),
          target.isReader ? 2 : 0,
        );
        expect(
          Get.find<ProgressService>().comicPosition('bahubali'),
          target.isReader ? 3 : 0,
        );
        f.record(
          '${target.name}_held_then_cancelled',
          facts: {
            'controlKey': target.controlKey,
            'heldMs': 916,
            'navigationPushes': 0,
            'progressUnchanged': true,
          },
        );
        await _dispose(tester);
      },
    );
  }

  for (final target in [_Target.spotlight, _Target.allStories]) {
    testWidgets(
      '${target.name}: vertical production scrolling cancels haptic',
      (tester) async {
        await initialize();
        final f = _Fixture();
        final observer = _RouteObserver();
        await _mount(tester, target.screen, observer: observer);
        final control = _key(
          target == _Target.allStories
              ? 'all_stories_card_bahubali'
              : target.controlKey,
        );
        await _show(tester, control);
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: _key(target.isHome ? 'home_scroll' : 'all_stories_list'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final offset = scroll.position.pixels;
        final before = observer.pushes;
        final gesture = await _down(tester, control);
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -110));
        await tester.pumpAndSettle();
        expect(scroll.position.pixels, greaterThan(offset));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(f.service.attempts, isEmpty);
        expect(f.driver.dispatches, isEmpty);
        expect(observer.pushes, before);
        f.record(
          '${target.name}_vertical_scroll',
          facts: {
            'actualScrollDelta': scroll.position.pixels - offset,
            'navigationPushes': 0,
          },
        );
        await _dispose(tester);
      },
    );
  }

  testWidgets('continuation shelf horizontal swipe cancels haptic', (
    tester,
  ) async {
    await initialize();
    _saveProgress();
    final f = _Fixture();
    final observer = _RouteObserver();
    await _mount(tester, HomeScreen(), observer: observer);
    final control = _key(_Target.continueStory.controlKey);
    final shelf = tester.state<ScrollableState>(
      find
          .descendant(
            of: _key('home_continue_shelf'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final before = observer.pushes;
    final gesture = await _down(tester, control);
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(shelf.position.pixels, greaterThan(0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(f.service.attempts, isEmpty);
    expect(f.driver.dispatches, isEmpty);
    expect(observer.pushes, before);
    f.record(
      'home_continuation_horizontal_swipe',
      facts: {
        'actualScrollDelta': shelf.position.pixels,
        'navigationPushes': 0,
      },
    );
    await _dispose(tester);
  });

  for (final target in [
    _Target.readStory,
    _Target.spotlight,
    _Target.allStories,
  ]) {
    for (final platformCase in ['web', 'windows']) {
      testWidgets(
        '${target.name}: $platformCase driver stays silent and route survives',
        (tester) async {
          await initialize();
          if (target.isReader) _saveProgress();
          final f = _Fixture(
            isWeb: platformCase == 'web',
            platform: platformCase == 'web'
                ? TargetPlatform.android
                : TargetPlatform.windows,
          );
          final observer = _RouteObserver();
          await _mount(tester, target.screen, observer: observer);
          await _show(tester, _key(target.controlKey));
          final before = observer.pushes;
          await tester.tap(_key(target.controlKey));
          await tester.pump();
          expect(f.service.attempts, hasLength(1));
          expect(f.driver.dispatches, isEmpty);
          expect(observer.pushes, before + 1);
          await _expectDestination(tester, target);
          f.record(
            '${target.name}_${platformCase}_silent',
            facts: {
              'navigationPushes': 1,
              'platformEligibilityInjected': true,
              'isActualBrowserExecution': false,
            },
          );
          await _dispose(tester);
        },
      );
    }
  }

  for (final target in [
    _Target.readStory,
    _Target.readComic,
    _Target.spotlight,
    _Target.allStories,
  ]) {
    testWidgets(
      '${target.name}: absent optional service preserves real navigation',
      (tester) async {
        await initialize();
        if (target.isReader) _saveProgress();
        expect(Get.isRegistered<BalnaduHapticService>(), isFalse);
        final observer = _RouteObserver();
        await _mount(tester, target.screen, observer: observer);
        await _show(tester, _key(target.controlKey));
        final before = observer.pushes;
        await tester.tap(_key(target.controlKey));
        await tester.pump();
        expect(observer.pushes, before + 1);
        await _expectDestination(tester, target);
        _observations.add({
          'scenario': '${target.name}_service_absent',
          'result': 'passed assertions',
          'serviceRegistered': false,
          'requestAttempts': 0,
          'driverDispatches': 0,
          'navigationPushes': 1,
          'destinationVerified': true,
        });
        await _dispose(tester);
      },
    );
  }

  for (final failure in ['sync_driver', 'async_driver', 'optional_service']) {
    testWidgets('Read Story route survives $failure failure', (tester) async {
      await initialize();
      _saveProgress();
      final f = _Fixture();
      if (failure == 'sync_driver') {
        f.driver.result = () => throw PlatformException(code: 'test_sync');
      } else if (failure == 'async_driver') {
        f.driver.result = () =>
            Future<void>.error(PlatformException(code: 'test_async'));
      } else {
        f.service.throwOnRequest = true;
      }
      final observer = _RouteObserver();
      await _mount(tester, _Target.readStory.screen, observer: observer);
      final before = observer.pushes;
      await _show(tester, _key(_Target.readStory.controlKey));
      await tester.tap(_key(_Target.readStory.controlKey));
      await tester.pump();
      expect(observer.pushes, before + 1);
      await _expectDestination(tester, _Target.readStory);
      expect(f.service.attempts, hasLength(1));
      expect(
        f.driver.dispatches,
        hasLength(failure == 'optional_service' ? 0 : 1),
      );
      f.record(
        'readStory_${failure}_failure',
        facts: {'navigationPushes': 1, 'uncaughtExceptions': 0},
      );
      await _dispose(tester);
    });
  }

  testWidgets(
    'rapid accepted Home callbacks use fresh tokens without blocking navigation',
    (tester) async {
      await initialize();
      final f = _Fixture();
      f.driver.result = () => Completer<void>().future;
      final observer = _RouteObserver();
      await _mount(tester, HomeScreen(), observer: observer);
      final before = observer.pushes;
      // Invoke the real native action owner repeatedly. This specifically tests
      // callback re-entry, not the Navigator's hit testing during its transition.
      final acceptedAction = _nativeAction(tester, _Target.spotlight);
      for (var i = 0; i < 8; i++) {
        acceptedAction();
        f.clock.advance(10);
      }
      expect(f.service.attempts, hasLength(8));
      expect(f.service.attempts.map((a) => a.token).toSet(), hasLength(8));
      expect(
        f.service.attempts.every((a) => a.token.runtimeType == Object),
        isTrue,
      );
      expect(f.driver.dispatches, hasLength(1));
      await tester.pump();
      expect(observer.pushes, greaterThan(before));
      await tester.pumpAndSettle();
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      f.record(
        'rapid_real_home_action_owner_reentry',
        facts: {
          'nativeOwnerInvocations': 8,
          'uniqueOpaqueTokens': 8,
          'driverNeverCompletes': true,
          'navigationPushes': observer.pushes - before,
          'navigatorDuplicateRoutePolicyPreserved': true,
          'physicalRapidTouchSequence': false,
        },
      );
      await _dispose(tester);
    },
  );

  testWidgets(
    'real Home actions retain H1 120ms spacing and token deduplication',
    (tester) async {
      await initialize();
      final f = _Fixture();
      await _mount(tester, HomeScreen());
      final acceptedAction = _nativeAction(tester, _Target.spotlight);
      acceptedAction();
      await tester.pump();
      final first = f.service.attempts.single.token;
      f.clock.advance(119);
      acceptedAction();
      await tester.pump();
      expect(f.service.attempts, hasLength(2));
      expect(f.driver.dispatches, hasLength(1));
      f.clock.advance(1);
      acceptedAction();
      await tester.pump();
      expect(f.service.attempts, hasLength(3));
      expect(f.driver.dispatches, hasLength(2));
      f.clock.advance(120);
      f.service.request(BalnaduHapticEvent.light, token: first);
      expect(
        f.driver.dispatches,
        hasLength(2),
        reason: 'same accepted-action token deduplicates',
      );
      f.record(
        'real_home_action_policy_boundaries',
        facts: {
          'nativeOwnerInvocations': 3,
          'dispatchTimesMs': [0, 120],
          'dedupReplayAtMs': 240,
          'dedupReplayDispatches': 0,
        },
      );
      await _dispose(tester);
    },
  );

  for (final mode in ['pending_driver', 'preference_off', 'throwing_service']) {
    testWidgets('rapid native card gestures keep every callback with $mode', (
      tester,
    ) async {
      await initialize();
      final f = _Fixture(enabled: mode != 'preference_off');
      f.driver.result = () => Completer<void>().future;
      f.service.throwOnRequest = mode == 'throwing_service';
      var callbacks = 0;
      await _mount(
        tester,
        Scaffold(
          body: Center(
            child: HomeLandscapeStoryCard(
              story: bahubaliStory(),
              started: false,
              onTap: () {
                requestAcceptedLightHaptic();
                callbacks++;
              },
            ),
          ),
        ),
      );
      final control = _key('home_story_bahubali');
      for (var i = 0; i < 10; i++) {
        final gesture = await _down(tester, control);
        expect(f.service.attempts, hasLength(i));
        await gesture.up();
        expect(callbacks, i + 1);
        expect(f.service.attempts, hasLength(i + 1));
        f.clock.advance(10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(f.driver.dispatches, hasLength(mode == 'pending_driver' ? 1 : 0));
      expect(f.service.attempts.map((a) => a.token).toSet(), hasLength(10));
      f.record(
        'rapid_native_gestures_$mode',
        facts: {
          'nativeGestures': 10,
          'callbackCount': callbacks,
          'uniqueOpaqueTokens': 10,
          'coverage':
              'native card/helper callback harness; production owner reentry tested separately',
        },
      );
      await _dispose(tester);
    });
  }

  testWidgets(
    'background accepted action routes but is never replayed on resume',
    (tester) async {
      await initialize();
      final f = _Fixture();
      final observer = _RouteObserver();
      await _mount(tester, HomeScreen(), observer: observer);
      final action = _nativeAction(tester, _Target.spotlight);
      final before = observer.pushes;
      f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
      action();
      await tester.pump();
      expect(f.service.attempts, hasLength(1));
      expect(f.driver.dispatches, isEmpty);
      expect(observer.pushes, before + 1);
      f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      f.clock.advance(1000);
      await tester.pump(const Duration(seconds: 1));
      expect(f.driver.dispatches, isEmpty);
      action();
      expect(f.service.attempts, hasLength(2));
      expect(
        f.driver.dispatches,
        hasLength(1),
        reason: 'a fresh accepted action is permitted',
      );
      f.record(
        'background_no_queued_replay',
        facts: {
          'backgroundAttempts': 1,
          'backgroundDispatches': 0,
          'resumeAutomaticDispatches': 0,
          'freshActionAfterResumeDispatches': 1,
        },
      );
      await _dispose(tester);
    },
  );

  testWidgets(
    'disabled native Spring control has no accepted callback or haptic',
    (tester) async {
      await initialize();
      final f = _Fixture();
      var callbacks = 0;
      final enabled = false.obs;
      await _mount(
        tester,
        Scaffold(
          body: Center(
            child: SpringPressFeedback.builder(
              enabled: enabled.value,
              builder: (context, states) => InkWell(
                key: const ValueKey('disabled_guard_fixture'),
                statesController: states,
                onTap: enabled.value
                    ? () {
                        requestAcceptedLightHaptic();
                        callbacks++;
                      }
                    : null,
                child: const SizedBox(
                  width: 160,
                  height: 64,
                  child: Text('Disabled'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(_key('disabled_guard_fixture'));
      await tester.pumpAndSettle();
      expect(callbacks, 0);
      expect(f.service.attempts, isEmpty);
      expect(f.driver.dispatches, isEmpty);
      f.record(
        'disabled_native_control_guard_fixture',
        facts: {
          'callbackCount': 0,
          'coverage':
              'indirect: current H2A production actions have no disabled state',
        },
      );
      await _dispose(tester);
    },
  );

  testWidgets('shared card consumers outside target owners remain silent', (
    tester,
  ) async {
    await initialize();
    final f = _Fixture();
    var callbacks = 0;
    await _mount(
      tester,
      Scaffold(
        body: Column(
          children: [
            HomeLandscapeStoryCard(
              story: bahubaliStory(),
              started: false,
              onTap: () => callbacks++,
            ),
            StoryListCard(
              key: const ValueKey('outside_all_stories'),
              story: bahubaliStory(),
              onTap: () => callbacks++,
            ),
          ],
        ),
      ),
    );
    await tester.tap(_key('home_story_bahubali'));
    await tester.pumpAndSettle();
    await tester.tap(_key('outside_all_stories'));
    await tester.pumpAndSettle();
    expect(callbacks, 2);
    expect(f.service.attempts, isEmpty);
    f.record(
      'shared_card_outside_target_owner',
      facts: {
        'callbackCount': callbacks,
        'sharedConsumersChecked': ['HomeLandscapeStoryCard', 'StoryListCard'],
      },
    );
    await _dispose(tester);
  });

  testWidgets(
    'Home menu requests light feedback and navigation signals only changes',
    (tester) async {
      await initialize();
      final f = _Fixture();
      await _mount(tester, HomeScreen());
      await tester.tap(_key('home_utility_menu_button'));
      await tester.pumpAndSettle();
      expect(_key('home_utility_menu'), findsOneWidget);
      f.clock.advance(150);
      await tester.tap(_key('home_menu_close'));
      await tester.pumpAndSettle();
      expect(f.service.attempts.map((attempt) => attempt.event), [
        BalnaduHapticEvent.light,
        BalnaduHapticEvent.light,
      ]);
      expect(f.driver.dispatches, hasLength(2));
      final navigation = find.byType(GlassNavCluster);
      f.clock.advance(150);
      await tester.tap(find.text('profile'.tr));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileTab), findsOneWidget);
      expect(tester.widget<GlassNavCluster>(navigation).selectedIndex, 2);
      f.clock.advance(150);
      await tester.tap(find.text('home'.tr));
      await tester.pumpAndSettle();
      expect(tester.widget<GlassNavCluster>(navigation).selectedIndex, 0);
      await tester.tap(find.text('home'.tr));
      await tester.pumpAndSettle();
      expect(f.service.attempts.map((a) => a.event), [
        BalnaduHapticEvent.light,
        BalnaduHapticEvent.light,
        BalnaduHapticEvent.selection,
        BalnaduHapticEvent.selection,
      ]);
      expect(f.driver.dispatches, hasLength(4));
      f.record(
        'navigation_utility_profile',
        facts: {
          'controlsChecked': [
            'Home utility open/close',
            'Home navigation Profile',
            'Home navigation Home',
          ],
          'profileControlCoverage':
              'navigation entry only; all Profile source protected by hash audit',
        },
      );
      await _dispose(tester);
    },
  );

  testWidgets(
    'reduced motion keeps accepted light haptic independent of spring',
    (tester) async {
      await initialize();
      final f = _Fixture();
      await _mount(tester, HomeScreen(), reduced: true);
      final control = _key(_Target.spotlight.controlKey);
      final spring = find
          .ancestor(of: control, matching: find.byType(SpringPressFeedback))
          .first;
      final gesture = await _down(tester, control);
      await tester.pump(const Duration(milliseconds: 200));
      final transform = tester.widget<Transform>(
        find.descendant(of: spring, matching: find.byType(Transform)).first,
      );
      expect(transform.transform.storage[0], 1);
      expect(f.service.attempts, isEmpty);
      await gesture.up();
      expect(f.service.attempts, hasLength(1));
      expect(f.driver.dispatches, hasLength(1));
      f.record(
        'reduced_motion_accepted_action',
        facts: {'heldScale': 1, 'pointerDownAttempts': 0},
      );
      await _dispose(tester);
    },
  );
}
