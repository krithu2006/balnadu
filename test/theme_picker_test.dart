import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';
import 'package:jain_stories_app/widgets/optical_glass.dart';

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

  testWidgets('preview is light after a legacy preference', (tester) async {
    final service = await openPicker(tester, mode: AppThemeMode.system);
    final appearance = service.isDark.value;
    final picker = find.byType(ThemePicker);
    Finder preview(AppColorTheme option) =>
        find.byKey(ValueKey('theme_preview_${option.name}'));
    for (final option in AppColorTheme.values) {
      expect(
        tester
            .widget<OpticalGlass>(
              find.descendant(
                of: preview(option),
                matching: find.byType(OpticalGlass),
              ),
            )
            .color,
        option.palette(appearance).background,
      );
    }
    expect(
      find.descendant(of: picker, matching: find.text('Dark')),
      findsNothing,
    );
    final lotus = find.byKey(const ValueKey('color_theme_lotus'));
    await Scrollable.ensureVisible(tester.element(lotus), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(lotus);
    await tester.pumpAndSettle();
    expect(service.colorTheme.value, AppColorTheme.signature);
    expect(find.text("Apply theme"), findsOneWidget);
    expect(service.mode.value, AppThemeMode.light);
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

  testWidgets('one live sample switches among three pages', (tester) async {
    await openPicker(tester);
    expect(find.text('All Stories'), findsOneWidget);
    for (final page in ['book', 'profile', 'library']) {
      await tester.tap(find.byKey(ValueKey('sample_$page')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          {
            'book': 'Storybook',
            'profile': 'Profile',
            'library': 'All Stories',
          }[page]!,
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Jina Trails scenery'), findsOneWidget);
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
            final title = find.byKey(ValueKey('color_theme_${option.name}'));
            await Scrollable.ensureVisible(
              tester.element(title),
              alignment: .5,
            );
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
      {
        const previewDark = false;
        for (final option in AppColorTheme.values) {
          final card = find.byKey(ValueKey('theme_preview_${option.name}'));
          await Scrollable.ensureVisible(
            tester.element(find.byKey(ValueKey('color_theme_${option.name}'))),
            alignment: .5,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('color_theme_${option.name}')));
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
          expect(
            (pill.decoration! as BoxDecoration).color,
            service.activePalette.buttonFill,
          );
          expect(material.color, Colors.transparent);
          final lens = tester.widget<OpticalGlass>(
            find.descendant(of: card, matching: find.byType(OpticalGlass)),
          );
          expect(lens.color, p.background);
          expect(lens.lens, Lens.card);
          final doneTheme = Theme.of(
            tester.element(find.byKey(const ValueKey('theme_picker_done'))),
          );
          expect(
            doneTheme.elevatedButtonTheme.style!.backgroundColor!.resolve({}),
            p.buttonFill,
          );
          expect(service.mode.value, AppThemeMode.light);
        }
      }
    },
  );

  testWidgets('dismissal discards the draft and Apply survives reload', (
    tester,
  ) async {
    final service = await openPicker(tester);
    final tile = find.byKey(const ValueKey('color_theme_ruby'));
    Future<void> browse() async {
      await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      service.reloadFromStorage();
      expect(service.colorTheme.value, AppColorTheme.signature);
      expect(
        AppColors.palette.background,
        AppColorTheme.signature.palette(false).background,
      );
    }

    await browse();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(service.colorTheme.value, AppColorTheme.signature);
    await tester.tap(find.text('Open gallery'));
    await tester.pumpAndSettle();
    await browse();
    await tester.tap(find.text('Apply theme'));
    await tester.pumpAndSettle();
    service.reloadFromStorage();
    expect(service.colorTheme.value, AppColorTheme.ruby);
  });

  testWidgets(
    'browsing preserves gallery position and keeps a large Kannada title',
    (tester) async {
      final service = await openPicker(
        tester,
        size: const Size(320, 640),
        scale: 1.6,
        locale: const Locale('kn'),
      );
      final tile = find.byKey(const ValueKey('color_theme_amethyst'));
      await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('theme_gallery_scroll')),
          )
          .controller!;
      final offset = scroll.offset;
      expect(offset, greaterThan(100));
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(scroll.offset, offset);
      final title = find.text('theme_compact_title'.tr);
      expect(
        tester.getRect(title).bottom,
        lessThan(
          tester
                  .getRect(find.byKey(const ValueKey('theme_gallery_scroll')))
                  .top +
              75,
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('theme_picker_done'))).width,
        lessThanOrEqualTo(56),
      );
      expect(service.colorTheme.value, AppColorTheme.signature);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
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
