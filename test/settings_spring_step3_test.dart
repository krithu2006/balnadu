import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/language_toggle_button.dart';
import 'package:jain_stories_app/widgets/reading_style_selector.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';

import 'color_theme_test.dart' show initialize;

Finder _key(String value) => find.byKey(ValueKey(value));

Finder _feedback(Finder control) {
  final ancestor = find.ancestor(
    of: control,
    matching: find.byType(SpringPressFeedback),
  );
  return ancestor.evaluate().isNotEmpty
      ? ancestor.first
      : find
            .descendant(of: control, matching: find.byType(SpringPressFeedback))
            .first;
}

double _scale(WidgetTester tester, Finder control) => tester
    .widget<Transform>(
      find
          .descendant(of: _feedback(control), matching: find.byType(Transform))
          .first,
    )
    .transform
    .storage[0];

class _Observer extends NavigatorObserver {
  int pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Future<AppThemeService> _mount(
  WidgetTester tester, {
  bool reduced = false,
  NavigatorObserver? observer,
}) async {
  final theme = await initialize();
  await Get.find<LanguageService>().init();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    Obx(
      () => GetMaterialApp(
        translations: AppTranslations(),
        locale: Get.find<LanguageService>().currentLocale.value,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        navigatorObservers: [?observer],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return theme;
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

Future<TestGesture> _press(WidgetTester tester, Finder control) async {
  final gesture = await tester.startGesture(tester.getCenter(control));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  return gesture;
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(Get.reset);

  testWidgets(
    'Settings dialog triggers compress and cancellation preserves preferences',
    (tester) async {
      final theme = await _mount(tester);
      final settings = Get.find<SettingsService>();
      for (final id in [
        'settings_reader_style',
        'settings_language_button',
        'settings_color_theme',
      ]) {
        final control = _key(id);
        await _show(tester, control);
        final bounds = tester.getRect(_feedback(control));
        final gesture = await _press(tester, control);
        expect(_scale(tester, control), inExclusiveRange(.97, 1));
        expect(tester.getRect(_feedback(control)), bounds);
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(_scale(tester, control), 1);
        expect(tester.getRect(_feedback(control)), bounds);
      }
      expect(theme.colorTheme.value, AppColorTheme.signature);
      expect(settings.readerStyle.value, ReaderStyle.pageFlip);
      expect(find.byType(ThemePicker), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Settings ordinary actions cancel during scroll and About pushes exactly once',
    (tester) async {
      final observer = _Observer();
      await _mount(tester, observer: observer);
      for (final id in [
        'settings_export_data',
        'settings_import_data',
        'settings_clear_cache',
        'settings_reset_progress',
        'settings_about',
      ]) {
        final control = _key(id);
        await _show(tester, control);
        final pushes = observer.pushes;
        final gesture = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(_scale(tester, control), 1);
        expect(observer.pushes, pushes);
      }
      final about = _key('settings_about');
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: _key('settings_main_scroll'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final beforeOffset = scroll.position.pixels;
      final beforePushes = observer.pushes;
      final cancelled = await _press(tester, about);
      await cancelled.moveBy(const Offset(0, 24));
      await tester.pump(const Duration(milliseconds: 16));
      await cancelled.moveBy(const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 100));
      await cancelled.up();
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, lessThan(beforeOffset));
      expect(observer.pushes, beforePushes);
      await _show(tester, about);
      expect(_scale(tester, about), 1);
      final press = await _press(tester, about);
      await press.up();
      await tester.pump();
      expect(observer.pushes, beforePushes + 1);
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);
      expect(observer.pushes, beforePushes + 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'appearance and reading preferences still commit immediately and persist after rapid taps',
    (tester) async {
      final theme = await _mount(tester);
      final settings = Get.find<SettingsService>();
      await _show(tester, _key('settings_appearance_0'));
      for (final id in [
        'settings_appearance_0',
        'settings_appearance_1',
        'settings_appearance_0',
      ]) {
        final control = _key(id);
        final gesture = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await gesture.up();
        expect(
          theme.mode.value,
          id.endsWith('0') ? AppThemeMode.light : AppThemeMode.dark,
        );
        await tester.pump();
      }
      await _show(tester, _key('settings_text_size_2'));
      await tester.tap(_key('settings_text_size_2'));
      expect(settings.textSize.value, ReaderTextSize.large);
      await tester.pumpAndSettle();
      await _show(tester, _key('settings_line_spacing_2'));
      await tester.tap(_key('settings_line_spacing_2'));
      expect(settings.lineSpacing.value, LineSpacing.relaxed);
      await tester.pumpAndSettle();
      settings.reloadFromStorage();
      theme.reloadFromStorage();
      expect(settings.textSize.value, ReaderTextSize.large);
      expect(settings.lineSpacing.value, LineSpacing.relaxed);
      expect(theme.mode.value, AppThemeMode.light);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narration choices keep saved selection while native sliders and expansion remain unwrapped',
    (tester) async {
      const channel = MethodChannel('flutter_tts');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => 1);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      await _mount(tester);
      final advanced = find.text('settings_advanced_narration'.tr);
      await _show(tester, advanced);
      expect(
        find.ancestor(of: advanced, matching: find.byType(SpringPressFeedback)),
        findsNothing,
      );
      await tester.tap(advanced);
      await tester.pumpAndSettle();
      final settings = Get.find<SettingsService>();
      final choice = _key('settings_voice_female');
      await _show(tester, choice);
      final press = await _press(tester, choice);
      expect(_scale(tester, choice), lessThan(1));
      await press.up();
      expect(settings.narrationVoiceGender.value, NarrationVoiceGender.female);
      await tester.pumpAndSettle();
      settings.reloadFromStorage();
      expect(settings.narrationVoiceGender.value, NarrationVoiceGender.female);
      final preview = _key('settings_test_voice');
      await _show(tester, preview);
      final cancelled = await _press(tester, preview);
      expect(_scale(tester, preview), lessThan(1));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(_scale(tester, preview), 1);
      for (final slider in tester.widgetList<Slider>(find.byType(Slider))) {
        expect(
          find.ancestor(
            of: find.byWidget(slider),
            matching: find.byType(SpringPressFeedback),
          ),
          findsNothing,
        );
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'daily reminder time alone compresses and cancelling its native picker leaves preferences unchanged',
    (tester) async {
      await _mount(tester);
      final settings = Get.find<SettingsService>();
      settings.setDailyReminderEnabled(true);
      await tester.pumpAndSettle();
      final control = _key('settings_daily_reminder_time');
      await _show(tester, control);
      final hour = settings.dailyReminderHour.value;
      final minute = settings.dailyReminderMinute.value;
      final press = await _press(tester, control);
      expect(_scale(tester, control), lessThan(1));
      await press.up();
      await tester.pumpAndSettle();
      final picker = find.byType(TimePickerDialog);
      expect(picker, findsOneWidget);
      final cancel = MaterialLocalizations.of(
        tester.element(picker),
      ).cancelButtonLabel;
      await tester.tap(
        find.descendant(of: picker, matching: find.text(cancel)),
      );
      await tester.pumpAndSettle();
      expect(settings.dailyReminderHour.value, hour);
      expect(settings.dailyReminderMinute.value, minute);
      expect(settings.dailyReminderEnabled.value, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'language trigger and all three popup options retain selection and persistence',
    (tester) async {
      await _mount(tester);
      final language = Get.find<LanguageService>();
      for (final locale in [
        LanguageService.hindi,
        LanguageService.kannada,
        LanguageService.english,
      ]) {
        final trigger = _key('settings_language_button');
        await _show(tester, trigger);
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        final row = _key('language_menu_${locale.languageCode}');
        final press = await _press(tester, row);
        expect(_scale(tester, row), lessThan(1));
        await press.up();
        await tester.pumpAndSettle();
        expect(language.currentLocale.value, locale);
        expect(Get.locale, locale);
        language.reloadFromStorage();
        expect(language.currentLocale.value, locale);
        final profile = Get.find<ProfileService>();
        final preferences = await SharedPreferences.getInstance();
        expect(
          preferences.getString(profile.scopedKey('settings_locale_code')),
          locale.languageCode,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'parent language lock suppresses spring and leaves the popup disabled',
    (tester) async {
      await _mount(tester);
      await Get.find<ParentService>().setLanguageLocked(true);
      await tester.pumpAndSettle();
      final trigger = _key('settings_language_button');
      await _show(tester, trigger);
      final press = await _press(tester, trigger);
      expect(_scale(tester, trigger), 1);
      await press.up();
      await tester.pumpAndSettle();
      expect(_key('language_menu_hi'), findsNothing);
      expect(
        Get.find<LanguageService>().currentLocale.value,
        LanguageService.english,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Settings reading-style options preserve their callback and saved value',
    (tester) async {
      await _mount(tester);
      final settings = Get.find<SettingsService>();
      for (final style in [ReaderStyle.verticalFlow, ReaderStyle.pageFlip]) {
        await _show(tester, _key('settings_reader_style'));
        await tester.tap(_key('settings_reader_style'));
        await tester.pumpAndSettle();
        final control = _key('reader_style_${style.name}');
        final press = await _press(tester, control);
        expect(_scale(tester, control), lessThan(1));
        await press.up();
        expect(settings.readerStyle.value, style);
        await tester.pumpAndSettle();
        settings.reloadFromStorage();
        expect(settings.readerStyle.value, style);
        expect(_key('reader_style_glass_sheet'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'all eight Settings theme cards keep semantics, native preview and persisted selection in both modes',
    (tester) async {
      final theme = await _mount(tester);
      for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
        theme.setMode(mode);
        await tester.pumpAndSettle();
        await _show(tester, _key('settings_color_theme'));
        await tester.tap(_key('settings_color_theme'));
        await tester.pumpAndSettle();
        for (final option in AppColorTheme.values) {
          final control = _key('theme_preview_${option.name}');
          await _show(tester, control);
          final bounds = tester.getRect(_feedback(control));
          final press = await _press(tester, control);
          expect(_scale(tester, control), lessThan(1));
          expect(tester.getRect(_feedback(control)), bounds);
          await press.up();
          expect(theme.colorTheme.value, option);
          await tester.pumpAndSettle();
          theme.reloadFromStorage();
          expect(theme.colorTheme.value, option);
          final semantics = tester.widget<Semantics>(
            _key('color_theme_${option.name}'),
          );
          expect(semantics.properties.selected, isTrue);
          expect(semantics.properties.inMutuallyExclusiveGroup, isTrue);
          expect(semantics.properties.button, isTrue);
        }
        final gallery = find.byType(ThemePicker);
        final previewSwitch = find.descendant(
          of: gallery,
          matching: find.byType(SegmentedButton<bool>),
        );
        expect(
          find.ancestor(
            of: previewSwitch,
            matching: find.byType(SpringPressFeedback),
          ),
          findsNothing,
        );
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: _key('theme_gallery_scroll'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        scroll.position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: previewSwitch,
            matching: find.text(mode == AppThemeMode.light ? 'Dark' : 'Light'),
          ),
        );
        await tester.pumpAndSettle();
        expect(theme.mode.value, mode);
        final done = _key('theme_picker_done');
        final press = await _press(tester, done);
        expect(_scale(tester, done), lessThan(1));
        await press.up();
        await tester.pumpAndSettle();
        expect(find.byType(ThemePicker), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Settings supports all palettes, appearances and localized labels without changing native controls',
    (tester) async {
      final theme = await _mount(tester);
      final language = Get.find<LanguageService>();
      for (final palette in AppColorTheme.values) {
        theme.setColorTheme(palette);
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            language.setLanguage(locale);
            await tester.pumpAndSettle();
            expect(find.text('settings_title'.tr), findsOneWidget);
            expect(find.text('settings_language'.tr), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      }
      for (final control in tester.widgetList<Switch>(find.byType(Switch))) {
        expect(
          find.ancestor(
            of: find.byWidget(control),
            matching: find.byType(SpringPressFeedback),
          ),
          findsNothing,
        );
      }
      expect(
        find.ancestor(
          of: _key('settings_back_button'),
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'reduced motion leaves Settings activation immediate and all spring scales at one',
    (tester) async {
      final theme = await _mount(tester, reduced: true);
      final choice = _key('settings_appearance_1');
      await _show(tester, choice);
      final press = await _press(tester, choice);
      expect(_scale(tester, choice), 1);
      await press.up();
      expect(theme.mode.value, AppThemeMode.dark);
      await tester.pumpAndSettle();
      final trigger = _key('settings_color_theme');
      await _show(tester, trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final card = _key('theme_preview_signature');
      final held = await _press(tester, card);
      expect(_scale(tester, card), 1);
      await held.cancel();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'shared picker defaults and reader-options branch contain no added spring wrappers',
    (tester) async {
      await initialize();
      await Get.find<LanguageService>().init();
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          home: Scaffold(
            body: Column(
              children: [
                const LanguageToggleButton(),
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showReadingStyleSelector(context, readerOptions: true),
                    child: const Text('Reader style'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SpringPressFeedback), findsNothing);
      await tester.tap(find.text('Reader style'));
      await tester.pumpAndSettle();
      expect(_key('reader_style_glass_sheet'), findsOneWidget);
      expect(find.byType(SpringPressFeedback), findsNothing);
      Navigator.of(tester.element(_key('reader_style_glass_sheet'))).pop();
      await tester.pumpAndSettle();
      await tester.pumpWidget(GetMaterialApp(home: const ThemePicker()));
      await tester.pumpAndSettle();
      expect(find.byType(SpringPressFeedback), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
