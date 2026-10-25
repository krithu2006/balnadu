import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/haptic_settings_translations.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/language_toggle_button.dart';
import 'package:jain_stories_app/widgets/reading_style_selector.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';

import 'color_theme_test.dart' show initialize;

final _observations = <Map<String, Object?>>[];
Finder _key(String name) => find.byKey(ValueKey(name));

class _Observer extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

class _Driver implements HapticDriver {
  _Driver(this.clock);
  final Duration Function() clock;
  final calls = <Map<String, Object?>>[];
  Future<void> Function()? result;
  @override
  Future<void> play(HapticSignal signal) {
    calls.add({'signal': signal.name, 'atMs': clock().inMilliseconds});
    return result?.call() ?? Future<void>.value();
  }
}

class _Service extends BalnaduHapticService {
  _Service({
    required super.enabled,
    required super.driver,
    required super.clock,
    required this.readClock,
    super.platform = TargetPlatform.android,
    super.isWeb = false,
  });
  final Duration Function() readClock;
  final attempts = <Map<String, Object?>>[];
  final tokens = <Object>[];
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
    final known = tokens.indexWhere((item) => identical(item, token));
    if (known < 0) tokens.add(token);
    attempts.add({
      'event': event.name,
      'atMs': readClock().inMilliseconds,
      'tokenId': known < 0 ? tokens.length : known + 1,
      'accepted': accepted,
      'actionEnabled': actionEnabled,
      'valueChanged': valueChanged,
      'cancelled': cancelled,
    });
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
    final settings = Get.find<SettingsService>();
    settings.appTouchFeedbackEnabled.value = enabled;
    driver = _Driver(() => now);
    service = _Service(
      enabled: settings.appTouchFeedbackEnabled,
      driver: driver,
      clock: () => now,
      readClock: () => now,
      platform: platform,
      isWeb: isWeb,
    );
    Get.put<BalnaduHapticService>(service);
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }
  Duration now = Duration.zero;
  late final _Driver driver;
  late final _Service service;
  void advance([int milliseconds = 200]) =>
      now += Duration(milliseconds: milliseconds);
  List<String> get events =>
      service.attempts.map((attempt) => attempt['event']! as String).toList();
  void record(String scenario, [Map<String, Object?> facts = const {}]) {
    _observations.add({
      'scenario': scenario,
      'result': 'passed assertions',
      'attempts': [...service.attempts],
      'driverDispatches': [...driver.calls],
      'facts': facts,
      'physicalVibrationVerified': false,
    });
  }
}

Future<_Fixture> _mount(
  WidgetTester tester, {
  bool enabled = true,
  TargetPlatform platform = TargetPlatform.android,
  bool isWeb = false,
  bool reduced = false,
  Widget? home,
  NavigatorObserver? observer,
  RxDouble? textScale,
}) async {
  final theme = await initialize();
  final language = Get.find<LanguageService>();
  await language.init();
  final fixture = _Fixture(enabled: enabled, platform: platform, isWeb: isWeb);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    Obx(() {
      final scale = textScale?.value ?? 1.0;
      return GetMaterialApp(
        translations: AppTranslations(),
        locale: language.currentLocale.value,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        navigatorObservers: [?observer],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduced,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: home ?? const SettingsScreen(),
      );
    }),
  );
  await tester.pumpAndSettle();
  return fixture;
}

Future<void> _show(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      control,
      300,
      scrollable: find
          .descendant(
            of: _key('settings_main_scroll'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await Scrollable.ensureVisible(tester.element(control), alignment: .4);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

Future<void> _tap(WidgetTester tester, _Fixture f, Finder control) async {
  f.advance();
  await _show(tester, control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Widget _sharedHarness({bool readerOptions = false}) => Scaffold(
  body: Builder(
    builder: (context) => Column(
      children: [
        TextButton(
          key: const ValueKey('open_shared_theme'),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => const ThemePicker(),
          ),
          child: const Text('theme'),
        ),
        TextButton(
          key: const ValueKey('open_shared_style'),
          onPressed: () => showReadingStyleSelector(
            context,
            readerOptions: readerOptions,
            // Even an accidental opt-in cannot instrument the reader branch.
            enableHaptics: readerOptions,
          ),
          child: const Text('style'),
        ),
        const LanguageToggleButton(
          popupKey: ValueKey('shared_language'),
          enablePressFeedback: true,
        ),
      ],
    ),
  ),
);

void main() {
  setUp(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          (_) async => 1,
        );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
    Get.reset();
  });
  tearDownAll(() {
    final file = File('.codex-review/h2b_haptic/settings_trace.json');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'source': 'test/h2b_settings_haptic_test.dart',
        'clock': 'injected monotonic deterministic clock',
        'driver': 'recording fake; not physical Android',
        'scenarios': _observations,
      }),
    );
  });

  testWidgets(
    'Settings theme entry, palette change and Done have one owner each',
    (tester) async {
      final f = await _mount(tester);
      final theme = Get.find<AppThemeService>();
      await _tap(tester, f, _key('settings_color_theme'));
      expect(find.byType(ThemePicker), findsOneWidget);
      expect(f.events, ['light']);
      await _tap(tester, f, _key('color_theme_signature'));
      expect(f.events, ['light']);
      await _tap(tester, f, _key('color_theme_peacock'));
      expect(theme.colorTheme.value, AppColorTheme.peacock);
      expect(f.events, ['light', 'selection']);
      await _tap(tester, f, _key('color_theme_peacock'));
      expect(f.events, ['light', 'selection']);
      // This segmented control changes gallery preview only and stays excluded.
      final preview = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      preview.onSelectionChanged!({true});
      await tester.pumpAndSettle();
      expect(f.events, ['light', 'selection']);
      await _tap(tester, f, _key('theme_picker_done'));
      expect(find.byType(ThemePicker), findsNothing);
      expect(f.events, ['light', 'selection', 'light']);
      theme.reloadFromStorage();
      expect(theme.colorTheme.value, AppColorTheme.peacock);
      expect(f.driver.calls, hasLength(3));
      f.record(
        'Settings theme entry / same palette silent / changed palette / preview excluded / Done',
        {'palettePersisted': true},
      );
    },
  );

  testWidgets(
    'appearance, text size and line spacing request only actual changes and persist',
    (tester) async {
      final f = await _mount(tester);
      final theme = Get.find<AppThemeService>();
      final settings = Get.find<SettingsService>();
      for (final id in [
        'settings_appearance_1',
        'settings_appearance_1',
        'settings_text_size_2',
        'settings_text_size_2',
        'settings_line_spacing_2',
        'settings_line_spacing_2',
      ]) {
        await _tap(tester, f, _key(id));
      }
      expect(f.events, ['selection', 'selection', 'selection']);
      settings.reloadFromStorage();
      theme.reloadFromStorage();
      expect(theme.mode.value, AppThemeMode.dark);
      expect(settings.textSize.value, ReaderTextSize.large);
      expect(settings.lineSpacing.value, LineSpacing.relaxed);
      f.record(
        'Settings accepted value changes only: appearance, text size, line spacing',
        {'persisted': true, 'sameValueAttempts': 0},
      );
    },
  );

  testWidgets(
    'reading-style entry uses light and accepted changed style uses selection',
    (tester) async {
      final f = await _mount(tester);
      final settings = Get.find<SettingsService>();
      await _tap(tester, f, _key('settings_reader_style'));
      expect(f.events, ['light']);
      await _tap(tester, f, _key('reader_style_pageFlip'));
      expect(f.events, ['light']);
      await _tap(tester, f, _key('settings_reader_style'));
      await _tap(tester, f, _key('reader_style_verticalFlow'));
      expect(f.events, ['light', 'light', 'selection']);
      settings.reloadFromStorage();
      expect(settings.readerStyle.value, ReaderStyle.verticalFlow);
      f.record(
        'Settings reading-style entry and selection; same style silent',
        {'persisted': true},
      );
    },
  );

  testWidgets(
    'narration gender changes once; expansion and sliders remain silent',
    (tester) async {
      final f = await _mount(tester);
      final settings = Get.find<SettingsService>();
      await _tap(tester, f, find.text('settings_advanced_narration'.tr));
      expect(f.events, isEmpty);
      await _tap(tester, f, _key('settings_voice_female'));
      await _tap(tester, f, _key('settings_voice_female'));
      expect(f.events, ['selection']);
      final sliders = tester.widgetList<Slider>(find.byType(Slider));
      expect(sliders, hasLength(2));
      sliders.first.onChanged!(.55);
      sliders.last.onChanged!(1.1);
      await tester.pumpAndSettle();
      expect(f.events, ['selection']);
      settings.reloadFromStorage();
      expect(settings.narrationVoiceGender.value, NarrationVoiceGender.female);
      expect(settings.narrationSpeechRate.value, .55);
      expect(settings.narrationPitch.value, 1.1);
      f.record(
        'Settings narration gender and excluded expansion/native sliders',
        {'persisted': true},
      );
    },
  );

  testWidgets(
    'language popup light; same locale silent and allowed locale selection persists',
    (tester) async {
      final f = await _mount(tester);
      final language = Get.find<LanguageService>();
      await _tap(tester, f, _key('settings_language_button'));
      expect(f.events, ['light']);
      await _tap(tester, f, _key('language_menu_en'));
      expect(f.events, ['light']);
      await _tap(tester, f, _key('settings_language_button'));
      await _tap(tester, f, _key('language_menu_hi'));
      expect(language.currentLocale.value, LanguageService.hindi);
      expect(f.events, ['light', 'light', 'selection']);
      language.reloadFromStorage();
      expect(language.currentLocale.value, LanguageService.hindi);
      f.record(
        'Settings language trigger / same language silent / accepted Hindi',
        {'persisted': true},
      );
    },
  );

  testWidgets(
    'locked language trigger, lock during popup, and invalid locale are silent',
    (tester) async {
      final f = await _mount(tester);
      final parent = Get.find<ParentService>();
      final language = Get.find<LanguageService>();
      parent.languageLocked.value = true;
      await tester.pumpAndSettle();
      await _tap(tester, f, _key('settings_language_button'));
      expect(_key('language_menu_hi'), findsNothing);
      expect(f.events, isEmpty);
      parent.languageLocked.value = false;
      await tester.pumpAndSettle();
      await _tap(tester, f, _key('settings_language_button'));
      final originalMenu = tester.widget<LanguageSelectorMenu>(
        find.byType(LanguageSelectorMenu),
      );
      originalMenu.onSelected(const Locale('xx'));
      expect(f.events, ['light']);
      parent.languageLocked.value = true;
      await tester.pumpAndSettle();
      await _tap(tester, f, _key('language_menu_hi'));
      expect(language.currentLocale.value, LanguageService.english);
      expect(f.events, ['light']);
      f.record(
        'Settings language rejected: initially locked, lock during open popup, invalid locale',
        {'languageUnchanged': true},
      );
    },
  );

  testWidgets(
    'App Touch Feedback native On/Off switch remains silent and persists',
    (tester) async {
      final f = await _mount(tester, enabled: false);
      final settings = Get.find<SettingsService>();
      for (final expected in [true, false]) {
        await _tap(tester, f, _key('settings_app_touch_feedback_switch'));
        expect(settings.appTouchFeedbackEnabled.value, expected);
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(SettingsService.appTouchFeedbackPreferenceKey),
          expected,
        );
      }
      expect(f.events, isEmpty);
      expect(f.driver.calls, isEmpty);
      f.record('Settings App Touch Feedback toggle silent On and Off', {
        'deviceLocalSaved': true,
      });
    },
  );

  testWidgets(
    'About entry navigates immediately with one light despite pending driver',
    (tester) async {
      final observer = _Observer();
      final f = await _mount(tester, observer: observer);
      f.driver.result = () => Completer<void>().future;
      await _show(tester, _key('settings_about'));
      final pushesBefore = observer.pushes;
      await tester.tap(_key('settings_about'));
      await tester.pump();
      expect(observer.pushes, pushesBefore + 1);
      expect(f.events, ['light']);
      expect(f.driver.calls, hasLength(1));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);
      f.record('Settings About immediate original route with pending driver', {
        'route': 'AboutPage',
        'awaitedHaptic': false,
      });
    },
  );

  testWidgets(
    'pointer-down, long hold cancellation and vertical scroll over entries are silent',
    (tester) async {
      final f = await _mount(tester);
      for (final name in [
        'settings_reader_style',
        'settings_language_button',
        'settings_color_theme',
      ]) {
        await _show(tester, _key(name));
        final gesture = await tester.startGesture(tester.getCenter(_key(name)));
        await tester.pump(const Duration(milliseconds: 900));
        expect(f.events, isEmpty);
        await gesture.cancel();
        await tester.pumpAndSettle();
      }
      await _show(tester, _key('settings_color_theme'));
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: _key('settings_main_scroll'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final before = scroll.position.pixels;
      final gesture = await tester.startGesture(
        tester.getCenter(_key('settings_color_theme')),
      );
      await gesture.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(before));
      expect(f.events, isEmpty);
      expect(find.byType(ThemePicker), findsNothing);
      f.record(
        'Settings entry press/cancel/long hold and real vertical scrolling',
        {'scrollAdvanced': true, 'routeOpened': false},
      );
    },
  );

  for (final host in ['off', 'web', 'windows', 'ios']) {
    testWidgets('Settings callbacks retained with $host driver suppression', (
      tester,
    ) async {
      final f = await _mount(
        tester,
        enabled: host != 'off',
        isWeb: host == 'web',
        platform: host == 'windows'
            ? TargetPlatform.windows
            : host == 'ios'
            ? TargetPlatform.iOS
            : TargetPlatform.android,
      );
      await _tap(tester, f, _key('settings_text_size_2'));
      expect(Get.find<SettingsService>().textSize.value, ReaderTextSize.large);
      await _tap(tester, f, _key('settings_reader_style'));
      expect(_key('reader_style_glass_sheet'), findsOneWidget);
      expect(f.events, ['selection', 'light']);
      expect(f.driver.calls, isEmpty);
      f.record(
        'Settings $host eligibility suppression preserves preference and dialog',
        {'callbackPreserved': true},
      );
    });
  }

  testWidgets(
    'Settings missing optional service preserves preference and dialog',
    (tester) async {
      final f = await _mount(tester);
      Get.delete<BalnaduHapticService>(force: true);
      await _tap(tester, f, _key('settings_text_size_2'));
      await _tap(tester, f, _key('settings_reader_style'));
      expect(Get.find<SettingsService>().textSize.value, ReaderTextSize.large);
      expect(_key('reader_style_glass_sheet'), findsOneWidget);
      expect(f.events, isEmpty);
      f.record('Settings missing service remains safe', {
        'callbackPreserved': true,
      });
    },
  );

  for (final failure in ['synchronous', 'asynchronous']) {
    testWidgets(
      'Settings $failure driver error never blocks selection or dialog',
      (tester) async {
        final f = await _mount(tester);
        f.driver.result = failure == 'synchronous'
            ? () => throw StateError('fake haptic error')
            : () => Future<void>.error(StateError('fake haptic error'));
        await _tap(tester, f, _key('settings_text_size_2'));
        await _tap(tester, f, _key('settings_reader_style'));
        expect(
          Get.find<SettingsService>().textSize.value,
          ReaderTextSize.large,
        );
        expect(_key('reader_style_glass_sheet'), findsOneWidget);
        expect(f.events, ['selection', 'light']);
        expect(tester.takeException(), isNull);
        f.record('Settings $failure optional driver error', {
          'callbacksPreserved': true,
        });
      },
    );
  }

  testWidgets(
    'rapid real selection callbacks retain state writes, fresh tokens and 120ms gate',
    (tester) async {
      final f = await _mount(tester);
      await _show(tester, _key('settings_appearance_0'));
      InkWell action(int index) => tester.widget<InkWell>(
        find
            .descendant(
              of: _key('settings_appearance_$index'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      final zero = action(0).onTap!;
      final one = action(1).onTap!;
      for (var index = 0; index < 10; index++) {
        (index.isEven ? zero : one)();
        expect(
          Get.find<AppThemeService>().mode.value,
          index.isEven ? AppThemeMode.light : AppThemeMode.dark,
        );
      }
      await tester.pumpAndSettle();
      expect(f.events, List.filled(10, 'selection'));
      expect(f.service.tokens, hasLength(10));
      expect(f.driver.calls, hasLength(1));
      f.advance(119);
      zero();
      await tester.pump();
      expect(f.driver.calls, hasLength(1));
      f.advance(1);
      one();
      await tester.pump();
      expect(f.driver.calls, hasLength(2));
      expect(f.service.tokens, hasLength(12));
      f.record(
        'Settings rapid original appearance callbacks at 0, 119, 120ms',
        {'callbackCount': 12, 'dispatchCount': 2, 'freshTokens': 12},
      );
    },
  );

  testWidgets('shared picker callers without opt-in remain silent', (
    tester,
  ) async {
    final f = await _mount(tester, home: _sharedHarness());
    await _tap(tester, f, _key('open_shared_theme'));
    await _tap(tester, f, _key('color_theme_peacock'));
    await _tap(tester, f, _key('theme_picker_done'));
    await _tap(tester, f, _key('open_shared_style'));
    await _tap(tester, f, _key('reader_style_verticalFlow'));
    await _tap(tester, f, _key('shared_language'));
    // Spring opt-in independently retains stable existing menu keys.
    await _tap(tester, f, _key('language_menu_hi'));
    expect(
      Get.find<SettingsService>().readerStyle.value,
      ReaderStyle.verticalFlow,
    );
    expect(
      Get.find<LanguageService>().currentLocale.value,
      LanguageService.hindi,
    );
    expect(Get.find<AppThemeService>().colorTheme.value, AppColorTheme.peacock);
    expect(f.events, isEmpty);
    f.record(
      'Shared ThemePicker, language and reading-style callers default to no haptics',
      {'originalChangesPreserved': true},
    );
  });

  testWidgets(
    'protected reader-options branch remains silent even if opt-in supplied',
    (tester) async {
      final f = await _mount(tester, home: _sharedHarness(readerOptions: true));
      await _tap(tester, f, _key('open_shared_style'));
      await _tap(tester, f, _key('reader_style_verticalFlow'));
      expect(
        Get.find<SettingsService>().readerStyle.value,
        ReaderStyle.verticalFlow,
      );
      expect(f.events, isEmpty);
      f.record('Reader-options reading-style presentation excluded', {
        'readerBranchUnchanged': true,
      });
    },
  );

  testWidgets(
    'reduced motion keeps Settings entry transform at rest while callback succeeds',
    (tester) async {
      final f = await _mount(tester, reduced: true);
      await _show(tester, _key('settings_reader_style'));
      final feedback = find
          .ancestor(
            of: _key('settings_reader_style'),
            matching: find.byType(SpringPressFeedback),
          )
          .first;
      final gesture = await tester.startGesture(
        tester.getCenter(_key('settings_reader_style')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final transform = tester.widget<Transform>(
        find.descendant(of: feedback, matching: find.byType(Transform)).first,
      );
      expect(transform.transform.storage[0], 1);
      expect(f.events, isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_key('reader_style_glass_sheet'), findsOneWidget);
      expect(f.events, ['light']);
      f.record(
        'Settings reduced motion preserves no-scale press and accepted callback',
      );
    },
  );

  test(
    'compact haptic descriptions exactly match supplied translations with no foundation paragraph',
    () {
      expect(
        hapticSettingsEnglish['settings_app_touch_feedback_hint'],
        'Gentle vibration for buttons and selections on Android.',
      );
      expect(
        hapticSettingsHindi['settings_app_touch_feedback_hint'],
        'Android पर बटन और विकल्प चुनने के लिए हल्का कंपन।',
      );
      expect(
        hapticSettingsKannada['settings_app_touch_feedback_hint'],
        'Android ನಲ್ಲಿ ಬಟನ್‌ಗಳು ಮತ್ತು ಆಯ್ಕೆಗಳಿಗೆ ಸೌಮ್ಯ ಕಂಪನ.',
      );
      for (final map in [
        hapticSettingsEnglish,
        hapticSettingsHindi,
        hapticSettingsKannada,
      ]) {
        expect(
          map.containsKey('settings_app_touch_feedback_foundation'),
          isFalse,
        );
        expect(map['settings_app_touch_feedback_hint'], isNot(contains('\n')));
      }
    },
  );

  testWidgets(
    'compact feedback row fits 192 palette, mode, locale, width and text-scale fixtures',
    (tester) async {
      final textScale = 1.0.obs;
      final f = await _mount(tester, textScale: textScale);
      final theme = Get.find<AppThemeService>();
      final language = Get.find<LanguageService>();
      var fixtures = 0;
      final geometry = <Map<String, Object?>>[];
      for (final palette in AppColorTheme.values) {
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          for (final locale in LanguageService.supported) {
            for (final width in [320.0, 390.0]) {
              for (final scale in [1.0, 1.6]) {
                theme.setColorTheme(palette);
                theme.setMode(mode);
                language.setLanguage(locale);
                tester.view.physicalSize = Size(width, 844);
                textScale.value = scale;
                await tester.pumpAndSettle();
                // A smaller next fixture can move this lazy row above the
                // previous scroll position. Start each layout at the top.
                tester
                    .state<ScrollableState>(
                      find
                          .descendant(
                            of: _key('settings_main_scroll'),
                            matching: find.byType(Scrollable),
                          )
                          .first,
                    )
                    .position
                    .jumpTo(0);
                await tester.pumpAndSettle();
                final row = _key('settings_app_touch_feedback_row');
                await _show(tester, _key('settings_app_touch_feedback_switch'));
                final description = find.descendant(
                  of: row,
                  matching: find.text('settings_app_touch_feedback_hint'.tr),
                );
                expect(description, findsOneWidget);
                expect(
                  find.descendant(of: row, matching: find.byType(Text)),
                  findsNWidgets(2),
                );
                final bounds = tester.getRect(row);
                final descriptionBounds = tester.getRect(description);
                expect(bounds.contains(descriptionBounds.topLeft), isTrue);
                expect(bounds.contains(descriptionBounds.bottomRight), isTrue);
                final nativeSwitch = _key('settings_app_touch_feedback_switch');
                expect(
                  tester.getSize(nativeSwitch).width,
                  greaterThanOrEqualTo(48),
                );
                expect(
                  tester.getSize(nativeSwitch).height,
                  greaterThanOrEqualTo(48),
                );
                expect(
                  tester.widget<Padding>(row).padding,
                  const EdgeInsets.symmetric(vertical: 12),
                );
                expect(
                  tester.takeException(),
                  isNull,
                  reason:
                      '${palette.name}/${mode.name}/${locale.languageCode}/$width/$scale',
                );
                geometry.add({
                  'palette': palette.name,
                  'mode': mode.name,
                  'locale': locale.languageCode,
                  'widthDp': width,
                  'textScale': scale,
                  'rowHeightDp': bounds.height,
                  'descriptionHeightDp': descriptionBounds.height,
                  'switchWidthDp': tester.getSize(nativeSwitch).width,
                  'switchHeightDp': tester.getSize(nativeSwitch).height,
                });
                fixtures++;
              }
            }
          }
        }
      }
      expect(fixtures, 192);
      expect(f.events, isEmpty);
      f.record('Compact Settings description 192 real widget layout fixtures', {
        'palettes': 8,
        'modes': 2,
        'locales': ['en', 'hi', 'kn'],
        'widthsDp': [320, 390],
        'textScales': [1, 1.6],
        'fixtures': fixtures,
        'descriptionCount': 1,
        'titleAndDescriptionTextCount': 2,
        'switchMinimumTouchTargetDp': 48,
        'rowVerticalPaddingDp': 12,
        'overflowExceptions': 0,
        'geometry': geometry,
      });
    },
  );
}
