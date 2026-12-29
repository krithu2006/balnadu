import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/licenses_page.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';

import 'color_theme_test.dart' show initialize;

const _url = MethodChannel('plugins.flutter.io/url_launcher');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _apk = MethodChannel('balnadu/installed_apk');
final _observations = <Map<String, Object?>>[];

class _Clock {
  Duration now = Duration.zero;
  Duration read() => now;
  void advance([int ms = 120]) => now += Duration(milliseconds: ms);
}

class _Driver implements HapticDriver {
  _Driver(this.clock);
  final _Clock clock;
  final dispatches = <Map<String, Object>>[];
  Future<void> Function()? result;

  @override
  Future<void> play(HapticSignal signal) {
    dispatches.add({'event': signal.name, 'atMs': clock.now.inMilliseconds});
    return result?.call() ?? Future<void>.value();
  }
}

class _Service extends BalnaduHapticService {
  _Service({
    required super.enabled,
    required super.driver,
    required this.testClock,
    super.platform = TargetPlatform.android,
    super.isWeb = false,
  }) : super(clock: testClock.read);
  final _Clock testClock;
  final attempts = <Map<String, Object>>[];
  final tokens = <Object>[];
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
    var tokenId = tokens.indexWhere((other) => identical(other, token));
    if (tokenId < 0) {
      tokenId = tokens.length;
      tokens.add(token);
    }
    attempts.add({
      'event': event.name,
      'atMs': testClock.now.inMilliseconds,
      'tokenIdWithinScenario': tokenId + 1,
      'accepted': accepted,
      'actionEnabled': actionEnabled,
      'valueChanged': valueChanged,
      'cancelled': cancelled,
    });
    if (throwOnRequest) throw StateError('Injected service failure');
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
    final preference = Get.find<SettingsService>().appTouchFeedbackEnabled;
    preference.value = enabled;
    driver = _Driver(clock);
    service = _Service(
      enabled: preference,
      driver: driver,
      testClock: clock,
      platform: platform,
      isWeb: isWeb,
    );
    Get.put<BalnaduHapticService>(service);
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }
  final clock = _Clock();
  late final _Driver driver;
  late final _Service service;

  void record(String scenario, [Map<String, Object?> facts = const {}]) {
    _observations.add({
      'scenario': scenario,
      'result': 'passed assertions',
      'requestAttempts': service.attempts.length,
      'driverDispatches': driver.dispatches.length,
      'uniqueOpaqueTokens': service.tokens.length,
      'attempts': List.of(service.attempts),
      'dispatches': List.of(driver.dispatches),
      ...facts,
    });
  }
}

class _Routes extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

Finder _key(String id) => find.byKey(ValueKey(id));
Finder _question(int n) => _key('about_faq_header_settings_faq_q$n');

Future<void> _mount(
  WidgetTester t, {
  bool about = false,
  bool reduced = false,
  NavigatorObserver? observer,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: Get.locale ?? LanguageService.english,
      fallbackLocale: LanguageService.english,
      theme: Get.find<AppThemeService>().themeData,
      navigatorObservers: [?observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: about ? const AboutPage() : const Scaffold(body: SearchTab()),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _show(WidgetTester t, Finder target) async {
  await Scrollable.ensureVisible(t.element(target), alignment: .4);
  await t.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
}

Future<TestGesture> _down(WidgetTester t, Finder target) async {
  final g = await t.startGesture(t.getCenter(target));
  await t.pump();
  await t.pump(const Duration(milliseconds: 16));
  return g;
}

Future<void> _dispose(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
  expect(t.takeException(), isNull);
}

Future<void> _openFaq(WidgetTester t) async {
  await _show(t, _key('about_faq'));
  await t.tap(_key('about_faq'));
  await t.pumpAndSettle();
  expect(find.byType(BottomSheet), findsOneWidget);
}

CrossFadeState _faqState(WidgetTester t, int n) => t
    .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).at(n - 1))
    .crossFadeState;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final channel in [_url, _share, _apk]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    Get.locale = LanguageService.english;
    Get.reset();
  });
  tearDownAll(() {
    final file = File('.codex-review/h2b_haptic/search_about_trace.json');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'generatedBy': 'test/h2b_search_about_haptic_test.dart',
        'evidenceType': 'Actual widget assertions with recording fake driver',
        'physicalAndroidVerification': 'pending; no physical vibration claim',
        'timeMeaning':
            'Injected deterministic service clock, not device latency',
        'scenarios': _observations,
      }),
    );
  });

  for (final target in ['story', 'comic', 'view_all']) {
    for (final enabled in [true, false]) {
      testWidgets('Search $target Android $enabled accepts once and routes', (
        t,
      ) async {
        await initialize();
        final progress = Get.find<ProgressService>();
        progress.saveReaderPosition('bahubali', 2);
        progress.saveComicPosition('bahubali', 3);
        final f = _Fixture(enabled: enabled);
        f.driver.result = () => Completer<void>().future;
        final routes = _Routes();
        await _mount(t, observer: routes);
        if (target != 'view_all') {
          Get.find<SearchTabController>().library.value = true;
          await t.pumpAndSettle();
        }
        final control = _key(
          target == 'view_all'
              ? 'discover_view_all'
              : 'discover_story_bahubali',
        );
        final before = routes.pushes;
        final g = await _down(t, control);
        expect(f.service.attempts, isEmpty);
        await g.up();
        expect(f.service.attempts, hasLength(1));
        expect(f.service.attempts.single['event'], 'light');
        expect(f.driver.dispatches, hasLength(enabled ? 1 : 0));
        await t.pump();
        expect(routes.pushes, before + (target == 'view_all' ? 0 : 1));
        await t.pump(const Duration(milliseconds: 500));
        if (target != 'view_all') {
          expect(find.byType(StoryDetailScreen), findsOneWidget);
          final read = _key('story_detail_read_$target');
          await _show(t, read);
          f.clock.advance();
          await t.tap(read);
          await t.pump();
          await t.pump(const Duration(milliseconds: 640));
          expect(routes.pushes, before + 2);
          expect(f.service.attempts, hasLength(2));
          expect(f.driver.dispatches, hasLength(enabled ? 1 : 0));
        }
        if (target == 'story') {
          expect(find.byType(StoryReaderScreen), findsOneWidget);
          expect(Get.find<ReaderController>().currentPage.value, 2);
        } else if (target == 'comic') {
          expect(find.byType(ComicReaderScreen), findsOneWidget);
          expect(find.byType(StoryReaderScreen), findsNothing);
          expect(Get.find<ComicController>().currentPage.value, 3);
        } else {
          expect(_key('discover_story_bahubali'), findsOneWidget);
        }
        f.record('search_${target}_android_$enabled', {
          'routePushes': routes.pushes - before,
          'navigationWithoutWaitingForDriver': true,
          'savedPage': target == 'story'
              ? 2
              : target == 'comic'
              ? 3
              : null,
          'nestedParentRequest': target == 'comic' ? 0 : null,
        });
        await _dispose(t);
      });
    }
  }

  testWidgets(
    'Search typing silent, nonempty clear once, stale empty clear silent',
    (t) async {
      await initialize();
      final f = _Fixture();
      await _mount(t);
      await t.enterText(find.byType(TextField), 'Bahubali');
      await t.pumpAndSettle();
      expect(f.service.attempts, isEmpty);
      expect(_key('discover_story_shravanabelagola'), findsNothing);
      final clear = t
          .widget<IconButton>(_key('discover_clear_search'))
          .onPressed!;
      await t.tap(_key('discover_clear_search'));
      expect(f.service.attempts, hasLength(1));
      await t.pumpAndSettle();
      final controller = Get.find<SearchTabController>();
      expect(controller.query.value, isEmpty);
      expect(controller.textController.text, isEmpty);
      expect(_key('discover_view_all'), findsOneWidget);
      f.clock.advance();
      clear(); // Retained accepted callback sees its current owner value.
      expect(f.service.attempts, hasLength(1));
      expect(_key('discover_clear_search'), findsNothing);
      f.record('search_typing_clear_and_empty_clear', {
        'typingAttempts': 0,
        'nonemptyClearAttempts': 1,
        'emptyClearAttempts': 0,
        'emptyClearCoverage':
            'retained native callback; UI removes clear when empty',
      });
      await _dispose(t);
    },
  );

  testWidgets('Search three independent value selections emit only selection', (
    t,
  ) async {
    await initialize();
    final f = _Fixture();
    await _mount(t);
    final controller = Get.find<SearchTabController>();
    await t.tap(_key('discover_filter'));
    await t.pumpAndSettle();
    f.clock.advance();
    for (final id in ['Ahimsa', 'Truth', 'Bhakti']) {
      final chip = _key('discover_chip_$id');
      await _show(t, chip);
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(t.widget<FilterChip>(chip).selected, isTrue);
      f.clock.advance();
    }
    expect(
      t
          .widgetList<FilterChip>(find.byType(FilterChip))
          .where((e) => e.selected)
          .map((e) => (e.key as ValueKey<String>).value.split('_').last),
      containsAll(['Ahimsa', 'Truth', 'Bhakti']),
    );
    for (final id in ['Bhakti', 'Truth', 'Ahimsa']) {
      final chip = _key('discover_chip_$id');
      await _show(t, chip);
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(t.widget<FilterChip>(chip).selected, isFalse);
      f.clock.advance();
    }
    expect(controller.selectedTags, isEmpty);
    expect(f.service.attempts, hasLength(7));
    expect(
      f.service.attempts.skip(1).every((a) => a['event'] == 'selection'),
      isTrue,
    );
    expect(f.driver.dispatches, hasLength(7));
    f.record('search_independent_multiselect_add_remove', {
      'tags': ['Ahimsa', 'Truth', 'Bhakti'],
      'finalSelectedTags': controller.selectedTags.toList(),
    });
    await _dispose(t);
  });

  for (final horizontal in [false, true]) {
    testWidgets(
      'Search ${horizontal ? "horizontal" : "vertical"} drag silent',
      (t) async {
        await initialize();
        final f = _Fixture();
        final routes = _Routes();
        await _mount(t, observer: routes);
        Get.find<SearchTabController>().library.value = true;
        await t.pumpAndSettle();
        final target = _key('discover_story_bahubali');
        await _show(t, target);
        final before = routes.pushes;
        final scroller = t.state<ScrollableState>(
          find
              .descendant(
                of: _key('discover_scroll_view'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final initialOffset = scroller.position.pixels;
        final g = await _down(t, target);
        await g.moveBy(
          horizontal ? const Offset(-24, 0) : const Offset(0, -24),
        );
        await t.pump(const Duration(milliseconds: 16));
        await g.moveBy(
          horizontal ? const Offset(-120, 0) : const Offset(0, -120),
        );
        await g.up();
        await t.pumpAndSettle();
        expect(f.service.attempts, isEmpty);
        expect(routes.pushes, before);
        expect(Get.find<SearchTabController>().selectedTags, isEmpty);
        expect(
          scroller.position.pixels,
          horizontal ? equals(initialOffset) : greaterThan(initialOffset),
        );
        f.record(
          'search_${horizontal ? "horizontal" : "vertical"}_scroll_cancel',
          {'routePushes': routes.pushes - before, 'acceptedSelections': 0},
        );
        await _dispose(t);
      },
    );
  }

  testWidgets('Search hold and pointer cancellation do not request feedback', (
    t,
  ) async {
    await initialize();
    final f = _Fixture();
    await _mount(t);
    final g = await _down(t, _key('discover_view_all'));
    await t.pump(const Duration(milliseconds: 800));
    expect(f.service.attempts, isEmpty);
    await g.cancel();
    await t.pumpAndSettle();
    expect(f.service.attempts, isEmpty);
    f.record('search_hold_without_accepted_action_and_cancel', {'heldMs': 800});
    await _dispose(t);
  });

  testWidgets(
    'Search rapid native chip callbacks preserved under 120ms policy',
    (t) async {
      await initialize();
      final f = _Fixture();
      await _mount(t);
      await t.tap(_key('discover_filter'));
      await t.pumpAndSettle();
      f.clock.advance();
      f.driver.dispatches.clear();
      f.service.attempts.clear();
      f.service.tokens.clear();
      final chip = _key('discover_chip_Ahimsa');
      await _show(t, chip);
      for (var i = 0; i < 10; i++) {
        await t.tap(chip);
        await t.pump(const Duration(milliseconds: 16));
        f.clock.advance(10);
      }
      expect(f.service.attempts, hasLength(10));
      expect(f.service.tokens, hasLength(10));
      expect(f.driver.dispatches, hasLength(1));
      expect(Get.find<SearchTabController>().selectedTags, isEmpty);
      f.clock.advance(20);
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(f.driver.dispatches, hasLength(2));
      expect(t.widget<FilterChip>(chip).selected, isTrue);
      f.record('search_rapid_accepted_callbacks_rate_limited', {
        'acceptedChanges': 11,
        'firstTenDispatches': 1,
        'newActionAt120MsDispatches': 1,
      });
      await _dispose(t);
    },
  );

  for (final mode in ['web', 'desktop']) {
    testWidgets('Search $mode accepts actions with no driver dispatch', (
      t,
    ) async {
      await initialize();
      final f = _Fixture(
        isWeb: mode == 'web',
        platform: mode == 'web'
            ? TargetPlatform.android
            : TargetPlatform.windows,
      );
      await _mount(t);
      await t.tap(_key('discover_view_all'));
      await t.pumpAndSettle();
      expect(_key('discover_story_bahubali'), findsOneWidget);
      expect(f.service.attempts, hasLength(1));
      expect(f.driver.dispatches, isEmpty);
      f.record('search_${mode}_unsupported_dispatch');
      await _dispose(t);
    });
  }

  for (final failure in ['sync_driver', 'async_driver', 'service']) {
    testWidgets('Search $failure error never blocks navigation', (t) async {
      await initialize();
      final f = _Fixture();
      f.service.throwOnRequest = failure == 'service';
      if (failure == 'sync_driver') {
        f.driver.result = () => throw StateError('fake');
      }
      if (failure == 'async_driver') {
        f.driver.result = () => Future<void>.error(StateError('fake'));
      }
      final routes = _Routes();
      await _mount(t, observer: routes);
      final before = routes.pushes;
      await t.tap(_key('discover_view_all'));
      await t.pump();
      expect(routes.pushes, before);
      await t.pumpAndSettle();
      expect(_key('discover_story_bahubali'), findsOneWidget);
      expect(f.service.attempts, hasLength(1));
      f.record('search_${failure}_immediate_navigation', {'routePushes': 0});
      await _dispose(t);
    });
  }

  testWidgets('Search absent optional service preserves navigation', (t) async {
    await initialize();
    expect(Get.isRegistered<BalnaduHapticService>(), isFalse);
    await _mount(t);
    await t.tap(_key('discover_view_all'));
    await t.pumpAndSettle();
    expect(_key('discover_story_bahubali'), findsOneWidget);
    _observations.add({
      'scenario': 'search_missing_optional_service',
      'result': 'passed assertions',
      'requestAttempts': 0,
      'driverDispatches': 0,
      'destination': 'Inline catalogue',
    });
    await _dispose(t);
  });

  testWidgets('About contributors retain each exact external URL, one light owner', (
    t,
  ) async {
    await initialize();
    final f = _Fixture();
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_url, (call) async {
      calls.add(call);
      return true;
    });
    await _mount(t, about: true);
    const urls = {
      'K':
          'https://www.linkedin.com/in/kritharthjain?utm_source=share_via&utm_content=profile&utm_medium=member_android',
      'P':
          'https://www.linkedin.com/in/pranith-d-jain-33742132b?utm_source=share_via&utm_content=profile&utm_medium=member_android',
      'AJ':
          'https://www.linkedin.com/in/dr-akarsha-b-2aa756126?utm_source=share_via&utm_content=profile&utm_medium=member_ios',
    };
    for (final entry in urls.entries) {
      final target = _key('about_contributor_${entry.key}');
      await _show(t, target);
      final before = f.service.attempts.length;
      final g = await _down(t, target);
      expect(f.service.attempts.length, before);
      await g.up();
      await t.pumpAndSettle();
      expect(f.service.attempts.length, before + 1);
      expect(calls.last.arguments['url'], entry.value);
      expect(calls.last.arguments['useWebView'], isNot(isTrue));
      f.clock.advance();
    }
    expect(calls, hasLength(3));
    expect(f.driver.dispatches, hasLength(3));
    expect(f.service.attempts.every((a) => a['event'] == 'light'), isTrue);
    f.record('about_three_contributors', {'externalHandlerInvocations': 3});
    await _dispose(t);
  });

  testWidgets('About contact and report retain mail recipient and subject', (
    t,
  ) async {
    await initialize();
    final f = _Fixture();
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_url, (call) async {
      calls.add(call);
      return true;
    });
    await _mount(t, about: true);
    for (final id in ['contact', 'report']) {
      await _show(t, _key('about_$id'));
      await t.tap(_key('about_$id'));
      await t.pumpAndSettle();
      final uri = Uri.parse(calls.last.arguments['url'] as String);
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'balnadu.studio@gmail.com');
      expect(uri.queryParameters['subject'], 'about_${id}_subject'.tr);
      f.clock.advance();
    }
    expect(calls, hasLength(2));
    expect(f.service.attempts, hasLength(2));
    expect(f.driver.dispatches, hasLength(2));
    f.record('about_contact_report_handlers', {'mailHandlerInvocations': 2});
    await _dispose(t);
  });

  testWidgets(
    'About Android APK share preserves payload, busy duplicate silent',
    (t) async {
      await initialize();
      final f = _Fixture();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final apkCalls = <MethodCall>[];
      final shares = <MethodCall>[];
      final completion = Completer<Map<String, Object>>();
      messenger.setMockMethodCallHandler(_apk, (call) async {
        apkCalls.add(call);
        return completion.future;
      });
      messenger.setMockMethodCallHandler(_share, (call) async {
        shares.add(call);
        return 'dev.fluttercommunity.plus/share/unavailable';
      });
      await _mount(t, about: true);
      final control = _key('about_share');
      await _show(t, control);
      await t.tap(control);
      await t.pump();
      await t.tap(control);
      await t.pump();
      expect(f.service.attempts, hasLength(1));
      expect(apkCalls, hasLength(1));
      expect(apkCalls.single.method, 'prepareShare');
      expect(shares, isEmpty);
      completion.complete({
        'status': 'ready',
        'path': '/test-only/Balnadu.apk',
      });
      await t.pumpAndSettle();
      expect(shares, hasLength(1));
      expect(shares.single.method, 'share');
      expect(shares.single.arguments['paths'], ['/test-only/Balnadu.apk']);
      expect(shares.single.arguments['mimeTypes'], [
        'application/vnd.android.package-archive',
      ]);
      expect(shares.single.arguments['text'], 'about_share_message'.tr);
      expect(f.service.attempts, hasLength(1));
      f.record('about_android_share_busy_and_original_payload', {
        'apkPrepareCalls': 1,
        'shareHandlerCalls': 1,
        'busyRejectedAttempts': 0,
        'additionalSuccessRequests': 0,
        'externalDelivery': 'mock platform only; no actual share occurred',
      });
      await _dispose(t);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  for (final mode in ['off', 'web', 'desktop']) {
    testWidgets('About FAQ $mode actions preserve state without dispatch', (
      t,
    ) async {
      await initialize();
      final f = _Fixture(
        enabled: mode != 'off',
        isWeb: mode == 'web',
        platform: mode == 'desktop'
            ? TargetPlatform.windows
            : TargetPlatform.android,
      );
      await _mount(t, about: true);
      await _openFaq(t);
      f.clock.advance();
      await t.tap(_question(1));
      await t.pumpAndSettle();
      expect(_faqState(t, 1), CrossFadeState.showSecond);
      expect(f.service.attempts.map((a) => a['event']), ['light', 'selection']);
      expect(f.driver.dispatches, isEmpty);
      f.record('about_faq_${mode}_eligible_callbacks_no_dispatch', {
        'entryOpened': true,
        'answerExpanded': true,
      });
      await _dispose(t);
    });
  }

  testWidgets(
    'About keyboard contributor has one light owner and unchanged URL',
    (t) async {
      await initialize();
      final f = _Fixture();
      var externalCalls = 0;
      messenger.setMockMethodCallHandler(_url, (_) async {
        externalCalls++;
        return true;
      });
      await _mount(t, about: true);
      await _show(t, _key('about_contributor_K'));
      Focus.of(t.element(find.text('Kritharth Jain'))).requestFocus();
      await t.pump();
      await t.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await t.pump();
      await t.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(externalCalls, 1);
      expect(f.service.attempts, hasLength(1));
      expect(f.driver.dispatches, hasLength(1));
      f.record('about_keyboard_contributor_native_owner', {
        'externalHandlerInvocations': externalCalls,
        'duplicateSemanticsParentRequests': 0,
      });
      await _dispose(t);
    },
  );

  testWidgets('About static and disabled rows stay silent', (t) async {
    await initialize();
    final f = _Fixture();
    await _mount(t, about: true);
    for (final id in [
      'about_rate',
      'about_mission',
      'about_stories',
      'about_languages',
      'about_privacy',
    ]) {
      final target = find.text(id.tr);
      await _show(t, target);
      await t.tap(target);
      await t.pumpAndSettle();
    }
    expect(f.service.attempts, isEmpty);
    expect(f.driver.dispatches, isEmpty);
    f.record('about_static_unavailable_rows_excluded', {
      'rows': ['Rate', 'Mission', 'Stories', 'Languages', 'Privacy'],
    });
    await _dispose(t);
  });

  testWidgets('About license activation light preserves native page and back', (
    t,
  ) async {
    await initialize();
    final f = _Fixture();
    await _mount(t, about: true);
    await _show(t, _key('about_licenses'));
    await t.tap(_key('about_licenses'));
    await t.pumpAndSettle();
    expect(find.byType(BalnaduLicensesPage), findsOneWidget);
    expect(f.service.attempts, hasLength(1));
    expect(f.service.attempts.single['event'], 'light');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    expect(f.service.attempts, hasLength(1));
    f.record('about_licenses_native_route_and_back', {'backRequests': 0});
    await _dispose(t);
  });

  for (final locale in LanguageService.supported) {
    testWidgets(
      'About twelve FAQ headers expand/collapse selection ${locale.languageCode}',
      (t) async {
        await initialize();
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        final f = _Fixture();
        await _mount(t, about: true);
        await _openFaq(t);
        expect(f.service.attempts, hasLength(1));
        expect(f.service.attempts.single['event'], 'light');
        for (var n = 1; n <= 12; n++) {
          await _show(t, _question(n));
          expect(_faqState(t, n), CrossFadeState.showFirst);
          f.clock.advance();
          await t.tap(_question(n));
          await t.pumpAndSettle();
          expect(_faqState(t, n), CrossFadeState.showSecond);
          expect(find.text('settings_faq_a$n'.tr), findsOneWidget);
          final count = f.service.attempts.length;
          await t.pump(const Duration(seconds: 1));
          expect(f.service.attempts.length, count);
          f.clock.advance();
          await t.tap(_question(n));
          await t.pumpAndSettle();
          expect(_faqState(t, n), CrossFadeState.showFirst);
        }
        expect(f.service.attempts, hasLength(25));
        expect(
          f.service.attempts.skip(1).every((a) => a['event'] == 'selection'),
          isTrue,
        );
        expect(f.driver.dispatches, hasLength(25));
        await t.tapAt(const Offset(8, 8));
        await t.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
        expect(f.service.attempts, hasLength(25));
        f.record('about_all_twelve_faq_${locale.languageCode}', {
          'entryLightAttempts': 1,
          'headerSelectionAttempts': 24,
          'animationFrameAttempts': 0,
          'nativeDismissAttempts': 0,
        });
        await _dispose(t);
      },
    );
  }

  testWidgets(
    'FAQ pointer cancel, native scrolling and sheet dismissal are silent',
    (t) async {
      await initialize();
      final f = _Fixture();
      await _mount(t, about: true);
      await _openFaq(t);
      final g = await _down(t, _question(2));
      await t.pump(const Duration(milliseconds: 700));
      await g.cancel();
      await t.pumpAndSettle();
      expect(f.service.attempts, hasLength(1));
      final dragged = await _down(t, _question(2));
      await dragged.moveBy(const Offset(0, -24));
      await t.pump(const Duration(milliseconds: 16));
      await dragged.moveBy(const Offset(0, -120));
      await dragged.up();
      await t.pumpAndSettle();
      final state = t.state<ScrollableState>(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );
      expect(state.position.pixels, greaterThan(0));
      expect(_faqState(t, 2), CrossFadeState.showFirst);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(f.service.attempts, hasLength(1));
      f.record('faq_hold_cancel_scroll_and_native_dismiss', {
        'entryLightAttempts': 1,
        'cancelScrollDismissAttempts': 0,
      });
      await _dispose(t);
    },
  );

  testWidgets(
    'Reduced motion preserves Search spring policy and accepted light',
    (t) async {
      await initialize();
      final f = _Fixture();
      await _mount(t, reduced: true);
      final control = _key('discover_view_all');
      final spring = control;
      final g = await _down(t, control);
      await t.pump(const Duration(milliseconds: 200));
      final transform = t.widget<Transform>(
        find.descendant(of: spring, matching: find.byType(Transform)).first,
      );
      expect(transform.transform.storage[0], 1);
      expect(f.service.attempts, isEmpty);
      await g.up();
      await t.pumpAndSettle();
      expect(_key('discover_story_bahubali'), findsOneWidget);
      expect(f.service.attempts, hasLength(1));
      f.record('search_reduced_motion_accepted_action', {'heldScale': 1});
      await _dispose(t);
    },
  );
}
