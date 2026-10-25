import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/services/tracked_preferences.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

import 'cloud/cloud_sync_test.dart' as cloud show setup;
import 'color_theme_test.dart' show initialize;

const _preference = SettingsService.appTouchFeedbackPreferenceKey;
Finder get _row =>
    find.byKey(const ValueKey('settings_app_touch_feedback_row'));
Finder get _switch =>
    find.byKey(const ValueKey('settings_app_touch_feedback_switch'));

class _RecordingDriver implements HapticDriver {
  final signals = <HapticSignal>[];

  @override
  Future<void> play(HapticSignal signal) async => signals.add(signal);
}

Future<SettingsService> _storage([
  Map<String, Object> stored = const {},
]) async {
  SharedPreferences.setMockInitialValues(stored);
  Get.reset();
  Get.testMode = true;
  await Get.putAsync(() => ProfileService().init());
  return Get.putAsync(() => SettingsService().init());
}

Future<void> _show(WidgetTester tester) async {
  final scroll = find
      .descendant(
        of: find.byKey(const ValueKey('settings_main_scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  if (_switch.evaluate().isEmpty) {
    await tester.scrollUntilVisible(_switch, 200, scrollable: scroll);
  }
  await Scrollable.ensureVisible(tester.element(_row), alignment: .45);
  await tester.pumpAndSettle();
  expect(_switch.hitTestable(), findsOneWidget);
}

Future<({AppThemeService theme, _RecordingDriver driver})> _mount(
  WidgetTester tester, {
  bool enabled = false,
  bool web = false,
  TargetPlatform platform = TargetPlatform.android,
  double width = 390,
  double textScale = 1,
  bool reduced = false,
}) async {
  final theme = await initialize({_preference: enabled});
  await Get.find<LanguageService>().init();
  final driver = _RecordingDriver();
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      platform: platform,
      isWeb: web,
      driver: driver,
    ),
  );
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Obx(
      () => GetMaterialApp(
        translations: AppTranslations(),
        locale: Get.find<LanguageService>().currentLocale.value,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduced,
          ),
          child: child!,
        ),
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await _show(tester);
  return (theme: theme, driver: driver);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test(
    'missing and corrupt device preferences default Off; only true enables',
    () async {
      for (final value in <Object?>[null, 'true', 1, false, true]) {
        final settings = await _storage({_preference: ?value});
        expect(settings.appTouchFeedbackEnabled.value, value == true);
      }
    },
  );

  test(
    'device choice applies synchronously and writes no tracked profile mutation',
    () async {
      final settings = await _storage();
      await Future<void>.delayed(Duration.zero);
      final changes = <String>[];
      final subscription = TrackedPreferences.changes.stream.listen(
        (change) => changes.add(change.key),
      );
      addTearDown(subscription.cancel);
      final write = settings.setAppTouchFeedbackEnabled(true);
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      expect(await write, isTrue);
      final off = settings.setAppTouchFeedbackEnabled(false);
      expect(settings.appTouchFeedbackEnabled.value, isFalse);
      expect(await off, isTrue);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_preference), isFalse);
      expect(changes, isEmpty);
      expect(prefs.getKeys().where((key) => key.contains('haptic')), [
        _preference,
      ]);
    },
  );

  test('On and Off survive ordinary service reinitialization', () async {
    var settings = await _storage();
    for (final enabled in [true, false]) {
      await settings.setAppTouchFeedbackEnabled(enabled);
      Get.reset();
      await Get.putAsync(() => ProfileService().init());
      settings = await Get.putAsync(() => SettingsService().init());
      expect(settings.appTouchFeedbackEnabled.value, enabled);
    }
  });

  test(
    'child switches and profile preference reload preserve the device choice',
    () async {
      final settings = await _storage();
      final profiles = Get.find<ProfileService>();
      final first = profiles.activeProfileId.value;
      await settings.setAppTouchFeedbackEnabled(true);
      final second = await profiles.createProfile(
        name: 'Test child',
        avatarId: 'cat',
      );
      expect(second, isNotNull);
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      settings.reloadFromStorage();
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      await profiles.switchProfile(first);
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      await settings.setAppTouchFeedbackEnabled(false);
      await profiles.switchProfile(second!.id);
      expect(settings.appTouchFeedbackEnabled.value, isFalse);
    },
  );

  test(
    'backup export restore and progress reset never export or overwrite device choice',
    () async {
      await initialize();
      await Get.find<LanguageService>().init();
      final settings = Get.find<SettingsService>();
      await settings.setAppTouchFeedbackEnabled(true);
      final backup = BackupService().createBackup();
      expect(jsonEncode(backup), isNot(contains('haptic')));
      expect(jsonEncode(backup), isNot(contains('appTouchFeedback')));
      for (final enabled in [false, true]) {
        await settings.setAppTouchFeedbackEnabled(enabled);
        await BackupService().restore(
          BackupService.decodeAndValidate(jsonEncode(backup)),
        );
        expect(settings.appTouchFeedbackEnabled.value, enabled);
        await Get.find<ProgressService>().resetProgress();
        expect(settings.appTouchFeedbackEnabled.value, enabled);
        expect(
          (await SharedPreferences.getInstance()).getBool(_preference),
          enabled,
        );
      }
    },
  );

  test(
    'cloud capture restore and account-space caches exclude the device key',
    () async {
      final harness = await cloud.setup();
      final settings = Get.find<SettingsService>();
      await settings.setAppTouchFeedbackEnabled(true);
      expect(harness.local.tracks(_preference), isFalse);
      final snapshot = await harness.local.capture();
      expect(jsonEncode(snapshot.toJson()), isNot(contains('haptic')));
      expect(
        jsonEncode(snapshot.toJson()),
        isNot(contains('appTouchFeedback')),
      );
      await harness.local.switchSpace('TestAccount');
      await harness.local.restore(snapshot, 'TestAccount', () => true);
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      await harness.local.switchSpace(null);
      final cache = harness.prefs.getString(
        PreferencesAccountStore.cacheKey('TestAccount'),
      );
      expect(cache, isNotNull);
      expect(cache, isNot(contains(_preference)));
      expect(harness.prefs.getBool(_preference), isTrue);
    },
  );

  test(
    'real auth and cloud coordination preserve the device choice across login logout and UIDs',
    () async {
      final harness = await cloud.setup();
      final settings = Get.find<SettingsService>();
      for (final enabled in [true, false]) {
        await settings.setAppTouchFeedbackEnabled(enabled);
        await harness.login('A');
        expect(settings.appTouchFeedbackEnabled.value, enabled);
        await harness.auth.signOut();
        await harness.settled();
        expect(settings.appTouchFeedbackEnabled.value, enabled);
        await harness.auth.continueAsGuest();
        await harness.login('B');
        expect(settings.appTouchFeedbackEnabled.value, enabled);
        expect(harness.prefs.getBool(_preference), enabled);
        for (final record in harness.repo.accounts.values) {
          expect(
            jsonEncode(record.snapshot.toJson()),
            isNot(contains('haptic')),
          );
        }
        await harness.auth.signOut();
        await harness.settled();
      }
    },
  );

  testWidgets(
    'native switch toggles silently and rebuilds retain the saved choice',
    (tester) async {
      final fixture = await _mount(tester);
      final settings = Get.find<SettingsService>();
      expect(tester.widget<Switch>(_switch).value, isFalse);
      expect(
        find.ancestor(of: _switch, matching: find.byType(SpringPressFeedback)),
        findsNothing,
      );
      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(settings.appTouchFeedbackEnabled.value, isTrue);
      expect(tester.widget<Switch>(_switch).value, isTrue);
      fixture.theme.setMode(AppThemeMode.dark);
      await tester.pumpAndSettle();
      await _show(tester);
      expect(tester.widget<Switch>(_switch).value, isTrue);
      await tester.tap(_switch);
      await tester.pumpAndSettle();
      expect(settings.appTouchFeedbackEnabled.value, isFalse);
      expect(fixture.driver.signals, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unsupported Web including an Android target preserves saved Off and On',
    (tester) async {
      for (final enabled in [false, true]) {
        final fixture = await _mount(tester, enabled: enabled, web: true);
        final control = tester.widget<Switch>(_switch);
        expect(control.value, enabled);
        expect(control.onChanged, isNull);
        expect(
          find.text('settings_app_touch_feedback_unavailable'.tr),
          findsOneWidget,
        );
        await tester.tap(_switch);
        await tester.pumpAndSettle();
        expect(
          Get.find<SettingsService>().appTouchFeedbackEnabled.value,
          enabled,
        );
        expect(fixture.driver.signals, isEmpty);
      }
    },
  );

  testWidgets(
    'all unsupported desktop and iOS targets retain a disabled saved choice',
    (tester) async {
      for (final platform in [
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.macOS,
        TargetPlatform.iOS,
      ]) {
        final fixture = await _mount(tester, platform: platform, enabled: true);
        expect(tester.widget<Switch>(_switch).value, isTrue);
        expect(tester.widget<Switch>(_switch).onChanged, isNull);
        expect(fixture.driver.signals, isEmpty);
      }
    },
  );

  testWidgets(
    'merged switch semantics and keyboard activation stay native and silent',
    (tester) async {
      final fixture = await _mount(tester);
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(_switch),
        isSemantics(hasToggledState: true, isToggled: false, isEnabled: true),
      );
      expect(
        tester.getSemantics(_switch).getSemanticsData().label,
        contains('App Touch Feedback'),
      );
      final nativePaint = find
          .descendant(of: _switch, matching: find.byType(CustomPaint))
          .first;
      Focus.of(tester.element(nativePaint)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(Get.find<SettingsService>().appTouchFeedbackEnabled.value, isTrue);
      expect(tester.getSemantics(_switch), isSemantics(isToggled: true));
      expect(fixture.driver.signals, isEmpty);
      semantics.dispose();
    },
  );

  testWidgets(
    'native scroll cancellation does not toggle or request feedback',
    (tester) async {
      final fixture = await _mount(tester);
      final previous =
          Get.find<SettingsService>().appTouchFeedbackEnabled.value;
      final label = find.text('settings_app_touch_feedback'.tr);
      final gesture = await tester.startGesture(tester.getCenter(label));
      await gesture.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(
        Get.find<SettingsService>().appTouchFeedbackEnabled.value,
        previous,
      );
      expect(fixture.driver.signals, isEmpty);
    },
  );

  testWidgets(
    'all palettes modes and locales retain native control and correct labels',
    (tester) async {
      final fixture = await _mount(tester, enabled: true, width: 320);
      final language = Get.find<LanguageService>();
      for (final palette in AppColorTheme.values) {
        fixture.theme.setColorTheme(palette);
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          fixture.theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            language.setLanguage(locale);
            await tester.pumpAndSettle();
            await _show(tester);
            expect(find.text('settings_app_touch_feedback'.tr), findsOneWidget);
            expect(
              'settings_app_touch_feedback'.tr,
              isNot('settings_app_touch_feedback'),
            );
            expect(tester.widget<Switch>(_switch).value, isTrue);
            expect(tester.widget<Switch>(_switch).onChanged, isNotNull);
            expect(
              tester.takeException(),
              isNull,
              reason: '${palette.name}/${mode.name}/$locale',
            );
          }
        }
      }
      expect(fixture.driver.signals, isEmpty);
    },
  );

  testWidgets(
    'large localized copy is scrollable at 320px under reduced motion',
    (tester) async {
      final fixture = await _mount(
        tester,
        width: 320,
        textScale: 1.6,
        reduced: true,
      );
      final language = Get.find<LanguageService>();
      for (final locale in LanguageService.supported) {
        language.setLanguage(locale);
        await tester.pumpAndSettle();
        await _show(tester);
        await tester.tap(_switch);
        await tester.pumpAndSettle();
        expect(
          find.ancestor(
            of: _switch,
            matching: find.byType(SpringPressFeedback),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull, reason: locale.languageCode);
      }
      expect(fixture.driver.signals, isEmpty);
    },
  );
}
