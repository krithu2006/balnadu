import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';

import 'color_theme_test.dart' show initialize;

void main() {
  tearDown(Get.reset);

  Future<AppThemeService> openPicker(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
    Locale locale = LanguageService.english,
    AppThemeMode mode = AppThemeMode.dark,
  }) async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    final service = await initialize();
    service.setMode(mode);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.locale = locale;
    await tester.pumpWidget(
      Obx(
        () => GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: locale,
          theme: service.themeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  constraints: const BoxConstraints(maxWidth: 760),
                  builder: (_) => const ThemePicker(),
                ),
                child: const Text('Open gallery'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open gallery'));
    await tester.pumpAndSettle();
    return service;
  }

  testWidgets('preview is accurate and never changes saved System appearance', (
    tester,
  ) async {
    final service = await openPicker(tester, mode: AppThemeMode.system);
    final appearance = service.isDark.value;
    final picker = find.byType(ThemePicker);
    Finder preview(AppColorTheme option) =>
        find.byKey(ValueKey('theme_preview_${option.name}'));
    for (final option in AppColorTheme.values) {
      expect(
        tester.widget<Material>(preview(option)).color,
        option.palette(appearance).background,
      );
    }
    await tester.tap(
      find.descendant(
        of: picker,
        matching: find.text(appearance ? 'Light' : 'Dark'),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.mode.value, AppThemeMode.system);
    expect(service.isDark.value, appearance);
    for (final option in AppColorTheme.values) {
      expect(
        tester.widget<Material>(preview(option)).color,
        option.palette(!appearance).background,
      );
    }
    final lotus = find.text('Lotus');
    await tester.ensureVisible(lotus);
    await tester.tap(lotus);
    await tester.pumpAndSettle();
    expect(service.colorTheme.value, AppColorTheme.lotus);
    expect(service.mode.value, AppThemeMode.system);
    expect(service.isDark.value, appearance);
    expect(find.byType(ThemePicker), findsOneWidget);
    expect(find.byKey(const ValueKey('theme_selected_badge')), findsOneWidget);
    final selected = tester.widget<Semantics>(
      find.byKey(const ValueKey('color_theme_lotus')),
    );
    expect(selected.properties.selected, isTrue);
    expect(selected.properties.inMutuallyExclusiveGroup, isTrue);
    expect(
      tester
          .widget<Semantics>(
            find.byKey(const ValueKey('color_theme_signature')),
          )
          .properties
          .selected,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('theme_picker_done')));
    await tester.pumpAndSettle();
    expect(find.byType(ThemePicker), findsNothing);
    expect(service.colorTheme.value, AppColorTheme.lotus);
  });

  testWidgets('story previews show an action and four palette swatches', (
    tester,
  ) async {
    await openPicker(tester, size: const Size(390, 844));
    expect(find.text('Story of kindness'), findsNothing);
    expect(find.text('Read'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    for (final option in AppColorTheme.values) {
      final card = find.byKey(ValueKey('theme_preview_${option.name}'));
      expect(card, findsOneWidget);
      expect(tester.getSize(card).height, lessThan(240));
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.auto_stories_rounded),
        ),
        findsOneWidget,
      );
      for (final role in ['background', 'surface', 'primary', 'secondary']) {
        expect(
          find.descendant(
            of: card,
            matching: find.byKey(ValueKey('theme_swatch_$role')),
          ),
          findsOneWidget,
        );
      }
    }
  });

  testWidgets('gallery shows Mango and Ocean without retired theme names', (
    tester,
  ) async {
    await openPicker(tester);
    expect(find.text('Ruby'), findsOneWidget);
    expect(find.text('Mango'), findsOneWidget);
    expect(find.text('Ocean'), findsOneWidget);
    expect(find.text('Aurora'), findsNothing);
    expect(find.text('Monsoon'), findsNothing);
    expect(find.text('Marigold'), findsNothing);
    expect(find.text('Sandalwood'), findsNothing);
    expect(find.text('Bold & energetic'), findsOneWidget);
    for (final subtitle in [
      'Warm & golden',
      'Cool & curious',
      'Fresh & adventurous',
      'Gentle & joyful',
      'Sunny & playful',
      'Bold & energetic',
      'Magical & imaginative',
      'Bright & adventurous',
    ]) {
      expect(find.text(subtitle), findsOneWidget);
    }
  });

  for (final locale in LanguageService.supported) {
    for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
      testWidgets(
        'gallery fits 320px with large text: ${locale.languageCode}/${mode.name}',
        (tester) async {
          await openPicker(
            tester,
            size: const Size(320, 640),
            scale: 1.6,
            locale: locale,
            mode: mode,
          );
          for (final option in AppColorTheme.values) {
            final title = find.text(option.label);
            await tester.ensureVisible(title);
            await tester.pumpAndSettle();
            await tester.tap(title);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          expect(
            tester
                .getRect(find.byKey(const ValueKey('theme_picker_done')))
                .bottom,
            lessThanOrEqualTo(640),
          );
        },
      );
    }
  }

  testWidgets(
    'selected card and Done use each theme identity without changing preview mode',
    (tester) async {
      final service = await openPicker(tester);
      for (final previewDark in [true, false]) {
        if (!previewDark) {
          await tester.ensureVisible(find.text('Light'));
          await tester.tap(find.text('Light'));
          await tester.pumpAndSettle();
        }
        for (final option in AppColorTheme.values) {
          final card = find.byKey(ValueKey('theme_preview_${option.name}'));
          await tester.ensureVisible(find.text(option.label));
          await tester.tap(find.text(option.label));
          await tester.pumpAndSettle();
          final p = option.palette(previewDark);
          final material = tester.widget<Material>(card);
          expect(
            (material.shape! as RoundedRectangleBorder).side.color,
            p.primaryAccent,
          );
          final check = tester.widget<Icon>(
            find.descendant(
              of: card,
              matching: find.byIcon(Icons.check_circle),
            ),
          );
          expect(check.color, p.primaryAccent);
          final pill = tester.widget<Container>(
            find.byKey(const ValueKey('theme_selected_badge')),
          );
          expect((pill.decoration! as BoxDecoration).color, p.primaryAccent);
          for (final entry in {
            'background': p.background,
            'surface': p.surfaceVariant,
            'primary': p.primaryAccent,
            'secondary': p.secondaryAccent,
          }.entries) {
            final swatch = tester.widget<Container>(
              find.descendant(
                of: card,
                matching: find.byKey(ValueKey('theme_swatch_${entry.key}')),
              ),
            );
            expect((swatch.decoration! as BoxDecoration).color, entry.value);
          }
          final doneTheme = Theme.of(
            tester.element(find.byKey(const ValueKey('theme_picker_done'))),
          );
          expect(
            doneTheme.elevatedButtonTheme.style!.backgroundColor!.resolve({}),
            service.activePalette.buttonFill,
          );
          expect(service.mode.value, AppThemeMode.dark);
        }
      }
    },
  );

  testWidgets('wide gallery uses two columns', (tester) async {
    await openPicker(tester, size: const Size(1000, 1200));
    final first = find.byKey(const ValueKey('theme_preview_signature'));
    final second = find.byKey(const ValueKey('theme_preview_peacock'));
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
    expect(
      tester.getTopLeft(second).dx,
      greaterThan(tester.getTopLeft(first).dx),
    );
    expect(tester.takeException(), isNull);
  });
}
