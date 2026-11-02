import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'color_theme_test.dart' show initialize;

Widget app(Widget child, {Locale locale = const Locale('en', 'US')}) =>
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      theme: AppTheme.forLocale(locale, AppPalette.light),
      home: child,
    );

void main() {
  tearDown(Get.reset);
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'Home wordmark has a local floating lens and menu remains actionable',
    (tester) async {
      await initialize();
      phone(tester);
      await tester.pumpWidget(app(HomeScreen()));
      await tester.pumpAndSettle();
      final header = find.byKey(const ValueKey('home_brand_header'));
      final row = tester.widget<Row>(header);
      expect(row.children.first, isA<IgnorePointer>());
      expect(
        (row.children.first as IgnorePointer).child,
        isA<LiquidNavigationGlass>(),
      );
      expect(row.children[1], isA<Spacer>());
      final menu = find.descendant(
        of: header,
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(menu).onPressed, isNotNull);
    },
  );
  for (final locale in LanguageService.supported) {
    testWidgets(
      '${locale.languageCode} Profile actions share compact header at 320dp',
      (tester) async {
        await initialize();
        phone(tester);
        Get.locale = locale;
        await tester.pumpWidget(
          app(const Scaffold(body: ProfileTab()), locale: locale),
        );
        await tester.pumpAndSettle();
        final header = find.byKey(const ValueKey('profile_compact_header'));
        expect(
          tester.getSize(header).height,
          FloatingPageOverlay.expandedHeaderHeight(tester.element(header)),
        );
        final actions = find.descendant(
          of: header,
          matching: find.byType(IconButton),
        );
        expect(actions, findsNWidgets(3));
        final centers = [
          for (var i = 0; i < 3; i++) tester.getCenter(actions.at(i)).dy,
        ];
        expect(centers.toSet(), hasLength(1));
        for (var i = 0; i < 3; i++) {
          expect(tester.widget<IconButton>(actions.at(i)).onPressed, isNotNull);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Settings has historical title without title capsule', (
    tester,
  ) async {
    await initialize();
    phone(tester);
    await tester.pumpWidget(app(const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(GlassTitlePill), findsNothing);
    expect(find.byKey(const ValueKey('settings_back_button')), findsOneWidget);
  });
  testWidgets('Comic header has independent glass controls and a plain title', (
    tester,
  ) async {
    await initialize();
    phone(tester);
    await tester.pumpWidget(app(ComicReaderScreen(storyId: 'vidyucchora')));
    await tester.pump(const Duration(milliseconds: 600));
    final header = find.byKey(const ValueKey('comic_floating_header'));
    final rect = tester.getRect(header);
    expect(rect.left, 18);
    expect(rect.right, 302);
    expect(rect.top, 8);
    expect(find.byType(AppBar), findsNothing);
    final title = find.byKey(const ValueKey('comic_header_title'));
    expect(
      find.ancestor(of: title, matching: find.byType(GlassSurface)),
      findsNothing,
    );
    final panes = tester.widgetList<GlassSurface>(
      find.descendant(of: header, matching: find.byType(GlassSurface)),
    );
    expect(panes, hasLength(2));
    for (final pane in panes) {
      expect(pane.blurSigma, greaterThan(0));
      expect(pane.fill!.a, lessThanOrEqualTo(.22));
      for (final shadow in pane.boxShadow!) {
        expect(shadow.color.a, lessThanOrEqualTo(.06));
        expect(shadow.blurRadius, lessThanOrEqualTo(8));
      }
    }
    expect(tester.takeException(), isNull);
  });
  for (final locale in LanguageService.supported) {
    testWidgets(
      '${locale.languageCode} Test voice and Story Reader apply same persisted configuration',
      (tester) async {
        await initialize();
        phone(tester);
        final settings = Get.find<SettingsService>();
        settings.setNarrationVoiceGender(NarrationVoiceGender.female);
        settings.setNarrationSpeechRate(.6);
        settings.setNarrationPitch(1.1);
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.locale = locale;
        final calls = <MethodCall>[];
        const channel = MethodChannel('flutter_tts');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            calls.add(call);
            if (call.method == 'getVoices') {
              return [
                {
                  'name': 'Narrator female',
                  'locale': ReaderController.ttsLocaleFor(locale),
                },
                {
                  'name': 'Narrator male',
                  'locale': ReaderController.ttsLocaleFor(locale),
                },
              ];
            }
            return 1;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        await tester.pumpWidget(app(const SettingsScreen(), locale: locale));
        await tester.pumpAndSettle();
        // The localized label is shared with the restored Settings row.
        final expand = find.byIcon(Icons.tune_rounded);
        await tester.scrollUntilVisible(
          expand,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(expand);
        await tester.pumpAndSettle();
        final preview = find.text('settings_test_voice'.tr);
        await tester.ensureVisible(preview);
        await tester.pumpAndSettle();
        calls.clear();
        await tester.tap(preview);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final previewConfig = calls
            .where(
              (c) => [
                'setLanguage',
                'setVoice',
                'setSpeechRate',
                'setPitch',
              ].contains(c.method),
            )
            .map((c) => '${c.method}:${c.arguments}')
            .toList();
        expect(previewConfig, hasLength(4));
        expect(calls.first.method, 'stop');
        expect(calls.last.method, 'speak');
        await tester.pumpWidget(app(const SizedBox.shrink(), locale: locale));
        await tester.pump();
        settings.setAudioNarrationEnabled(true);
        settings.setAutoplayNarration(false);
        final reader = Get.put(ReaderController('vidyucchora'));
        await tester.pump();
        calls.clear();
        await reader.toggleNarration();
        final readerConfig = calls
            .where(
              (c) => [
                'setLanguage',
                'setVoice',
                'setSpeechRate',
                'setPitch',
              ].contains(c.method),
            )
            .map((c) => '${c.method}:${c.arguments}')
            .toList();
        expect(readerConfig, previewConfig);
        expect(calls.last.method, 'speak');
        await reader.stopNarration();
        await tester.pump();
      },
    );
  }
}
