import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

const _prefix = 'settings_dyslexia_font_switch';
final _thumb = find.byKey(const ValueKey('${_prefix}_thumb'));
final _control = find.byWidgetPredicate(
  (widget) =>
      widget is SettingsLiquidGlassSwitch && widget.keyPrefix == _prefix,
);
final _native = find.descendant(of: _control, matching: find.byType(Switch));

class _Haptics implements HapticDriver {
  final signals = <HapticSignal>[];

  @override
  Future<void> play(HapticSignal signal) async => signals.add(signal);
}

Future<SettingsService> _mount(
  WidgetTester tester, {
  bool dark = false,
  HapticDriver? touchFeedbackDriver,
  Locale locale = LanguageService.english,
  double scale = 1,
  bool disableAnimations = false,
  bool accessibleNavigation = false,
}) async {
  final theme = await initialize();
  final settings = Get.find<SettingsService>();
  if (touchFeedbackDriver != null) {
    Get.put(
      BalnaduHapticService(
        enabled: settings.appTouchFeedbackEnabled,
        driver: touchFeedbackDriver,
        platform: TargetPlatform.android,
        isWeb: false,
        mapping: HapticEventMapping.confirmedActions,
      ),
    );
  }
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  Get.find<LanguageService>().currentLocale.value = locale;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      locale: locale,
      translations: AppTranslations(),
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: disableAnimations,
          accessibleNavigation: accessibleNavigation,
        ),
        child: child!,
      ),
      home: const SettingsScreen(),
    ),
  );
  await tester.pumpAndSettle();
  final control = touchFeedbackDriver == null
      ? _native
      : find.byKey(const ValueKey('settings_app_touch_feedback_switch'));
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(control, 140);
  }
  await Scrollable.ensureVisible(tester.element(control), alignment: .52);
  await tester.pumpAndSettle();
  return settings;
}

void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);
  _testTouchFeedbackRollout();

  for (final dark in [false, true]) {
    testWidgets(
      'thumb compresses on press and settles on release (dark=$dark)',
      (tester) async {
        final settings = await _mount(tester, dark: dark);
        final rest = tester.getRect(_thumb);
        final target = tester.getRect(_native);
        expect(tester.getSize(_native).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(_native).width, greaterThanOrEqualTo(48));
        expect(rest.width, closeTo(26, .01));
        final gesture = await tester.startGesture(target.center);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getRect(_thumb).width, lessThan(rest.width));
        expect(settings.dyslexiaFriendlyFont.value, isFalse);
        await tester.pump(const Duration(milliseconds: 104));
        expect(tester.getRect(_thumb).width, closeTo(26 * .97, .03));
        await gesture.up();
        await tester.pump();
        expect(settings.dyslexiaFriendlyFont.value, isTrue);
        await tester.pump(const Duration(milliseconds: 160));
        expect(
          tester.getRect(_thumb).center.dx,
          closeTo(rest.center.dx + 20, .05),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.getRect(_thumb).width, closeTo(26, .01));
        expect(tester.getRect(_native), target);
      },
    );
  }

  testWidgets(
    'rapid retargeting and cancelled drag preserve the saved value and haptic owner',
    (tester) async {
      final settings = await _mount(tester);
      final haptics = _Haptics();
      Get.put(
        BalnaduHapticService(
          enabled: true.obs,
          driver: haptics,
          platform: TargetPlatform.android,
          isWeb: false,
          mapping: HapticEventMapping.confirmedActions,
        ),
      );
      final restingX = tester.getCenter(_thumb).dx;
      final origin = tester.getCenter(_native);
      for (var index = 0; index < 3; index++) {
        final position = tester.getCenter(_thumb).dx;
        await tester.tapAt(origin);
        await tester.pump();
        expect(tester.getCenter(_thumb).dx, closeTo(position, .05));
        expect(settings.dyslexiaFriendlyFont.value, index.isEven);
        await tester.pump(const Duration(milliseconds: 36));
        expect(
          tester.getCenter(_thumb).dx,
          inInclusiveRange(restingX, restingX + 20),
        );
      }
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(origin);
      await gesture.moveBy(const Offset(-19, 0));
      await gesture.moveBy(const Offset(-9, 0));
      await tester.pump();
      expect(tester.getCenter(_thumb).dx, lessThan(restingX + 20));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getCenter(_thumb).dx, closeTo(restingX + 20, .05));
      expect(settings.dyslexiaFriendlyFont.value, isTrue);
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().singleWhere(
        (key) => key.endsWith('settings_dyslexia_font'),
      );
      expect(prefs.getBool(key), isTrue);
      expect(haptics.signals, isEmpty);
    },
  );

  for (final accessibleNavigation in [false, true]) {
    testWidgets(
      'reduced motion keeps semantic and keyboard input immediate (accessibility=$accessibleNavigation)',
      (tester) async {
        final settings = await _mount(
          tester,
          disableAnimations: !accessibleNavigation,
          accessibleNavigation: accessibleNavigation,
        );
        final semantics = tester.ensureSemantics();
        final rest = tester.getRect(_thumb);
        final gesture = await tester.startGesture(tester.getCenter(_native));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.getRect(_thumb), rest);
        await gesture.cancel();

        final nativeFocusContext = tester.element(
          find
              .descendant(of: _native, matching: find.byType(GestureDetector))
              .last,
        );
        Focus.of(nativeFocusContext).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(settings.dyslexiaFriendlyFont.value, isTrue);
        expect(
          tester.widget<SettingsLiquidGlassSwitch>(_control).semanticLabel,
          'settings_dyslexia_font'.tr,
        );
        expect(tester.getRect(_thumb), rest.shift(const Offset(20, 0)));
        expect(tester.getSemantics(_native), isSemantics(isToggled: true));
        semantics.dispose();
      },
    );
  }

  for (final locale in LanguageService.supported) {
    testWidgets(
      '${locale.languageCode} label and switch fit at 160 percent text',
      (tester) async {
        await _mount(tester, locale: locale, scale: 1.6);
        final label = find.text('settings_dyslexia_font'.tr);
        expect(label, findsOneWidget);
        final rect = tester.getRect(label);
        final switchRect = tester.getRect(_native);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(switchRect.left));
        expect(switchRect.right, lessThanOrEqualTo(390));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('removing Settings during release disposes active tickers', (
    tester,
  ) async {
    await _mount(tester);
    final gesture = await tester.startGesture(tester.getCenter(_native));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await gesture.up();
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, isZero);
  });
}

void _testTouchFeedbackRollout() {
  final native = find.byKey(
    const ValueKey('settings_app_touch_feedback_switch'),
  );
  final thumb = find.byKey(
    const ValueKey('settings_app_touch_feedback_switch_thumb'),
  );

  for (final dark in [false, true]) {
    testWidgets(
      'App Touch Feedback presses, releases and persists (dark=$dark)',
      (tester) async {
        final haptics = _Haptics();
        final settings = await _mount(
          tester,
          dark: dark,
          touchFeedbackDriver: haptics,
        );
        final rest = tester.getRect(thumb);
        expect(tester.getSize(native), const Size(60, 48));
        final gesture = await tester.startGesture(tester.getCenter(native));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getRect(thumb).width, lessThan(rest.width));
        expect(settings.appTouchFeedbackEnabled.value, isFalse);
        await tester.pump(const Duration(milliseconds: 104));
        expect(tester.getRect(thumb).width, closeTo(rest.width * .97, .03));
        await gesture.up();
        await tester.pump();
        expect(settings.appTouchFeedbackEnabled.value, isTrue);
        await tester.pump(const Duration(milliseconds: 160));
        expect(tester.getCenter(thumb).dx, closeTo(rest.center.dx + 20, .05));
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.getRect(thumb).width, closeTo(rest.width, .01));
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(SettingsService.appTouchFeedbackPreferenceKey),
          isTrue,
        );
        expect(haptics.signals, isEmpty);
      },
    );
  }

  testWidgets('App Touch Feedback rapid taps and cancelled drag stay silent', (
    tester,
  ) async {
    final haptics = _Haptics();
    final settings = await _mount(tester, touchFeedbackDriver: haptics);
    final off = tester.getCenter(thumb).dx;
    final origin = tester.getCenter(native);
    for (var tap = 0; tap < 3; tap++) {
      final was = tester.getCenter(thumb).dx;
      await tester.tapAt(origin);
      await tester.pump();
      expect(tester.getCenter(thumb).dx, closeTo(was, .05));
      expect(settings.appTouchFeedbackEnabled.value, tap.isEven);
      await tester.pump(const Duration(milliseconds: 36));
      expect(tester.getCenter(thumb).dx, inInclusiveRange(off, off + 20));
    }
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(origin);
    await drag.moveBy(const Offset(-19, 0));
    await drag.moveBy(const Offset(-9, 0));
    await tester.pump();
    expect(tester.getCenter(thumb).dx, lessThan(off + 20));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(thumb).dx, closeTo(off + 20, .05));
    expect(settings.appTouchFeedbackEnabled.value, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getBool(SettingsService.appTouchFeedbackPreferenceKey),
      isTrue,
    );
    expect(haptics.signals, isEmpty);
  });

  for (final accessibleNavigation in [false, true]) {
    testWidgets(
      'App Touch Feedback uses native keyboard and reduced motion (accessibility=$accessibleNavigation)',
      (tester) async {
        final haptics = _Haptics();
        final settings = await _mount(
          tester,
          touchFeedbackDriver: haptics,
          disableAnimations: !accessibleNavigation,
          accessibleNavigation: accessibleNavigation,
        );
        final rest = tester.getRect(thumb);
        final gesture = await tester.startGesture(tester.getCenter(native));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.getRect(thumb), rest);
        await gesture.cancel();

        final focusContext = tester.element(
          find
              .descendant(of: native, matching: find.byType(GestureDetector))
              .last,
        );
        Focus.of(focusContext).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(settings.appTouchFeedbackEnabled.value, isTrue);
        expect(tester.getSemantics(native), isSemantics(isToggled: true));
        expect(tester.getRect(thumb), rest.shift(const Offset(20, 0)));
        expect(haptics.signals, isEmpty);
      },
    );
  }

  for (final locale in LanguageService.supported) {
    testWidgets(
      'App Touch Feedback fits ${locale.languageCode} at 160 percent',
      (tester) async {
        await _mount(
          tester,
          locale: locale,
          scale: 1.6,
          touchFeedbackDriver: _Haptics(),
        );
        final label = find.text('settings_app_touch_feedback'.tr);
        final hint = find.text('settings_app_touch_feedback_hint'.tr);
        final target = tester.getRect(native);
        for (final text in [label, hint]) {
          final rect = tester.getRect(text);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(target.left));
        }
        expect(target.right, lessThanOrEqualTo(390));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
