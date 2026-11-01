import 'dart:ui' show SemanticsAction;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/licenses_page.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

const _urlChannel = MethodChannel('plugins.flutter.io/url_launcher');
const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
const _apkChannel = MethodChannel('balnadu/installed_apk');

Finder _key(String id) => find.byKey(ValueKey(id));

Finder _feedback(Finder control) {
  if (control.evaluate().single.widget is SpringPressFeedback) return control;
  final parent = find.ancestor(
    of: control,
    matching: find.byType(SpringPressFeedback),
  );
  return parent.evaluate().isNotEmpty
      ? parent.first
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

Future<AppThemeService> _mount(
  WidgetTester tester, {
  bool reduced = false,
  double width = 390,
}) async {
  SharedPreferences.setMockInitialValues({});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  final language = await Get.putAsync(() => LanguageService().init());
  final theme = await Get.putAsync(() => AppThemeService().init());
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    Obx(
      () => GetMaterialApp(
        translations: AppTranslations(),
        locale: language.currentLocale.value,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: const AboutPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return theme;
}

Future<void> _show(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .4);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
}

Future<TestGesture> _press(WidgetTester tester, Finder target) async {
  final gesture = await tester.startGesture(tester.getCenter(target));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  return gesture;
}

Future<void> _openFaq(WidgetTester tester) async {
  await _show(tester, _key('about_faq'));
  await tester.tap(_key('about_faq'));
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsOneWidget);
}

Finder _question(int number) => _key('about_faq_header_settings_faq_q$number');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final channel in [_urlChannel, _shareChannel, _apkChannel]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    Get.reset();
  });

  testWidgets(
    'contributors compress without changing bounds and launch each exact external profile once',
    (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_urlChannel, (call) async {
        calls.add(call);
        return true;
      });
      await _mount(tester);
      const expected = {
        'K':
            'https://www.linkedin.com/in/kritharthjain?utm_source=share_via&utm_content=profile&utm_medium=member_android',
        'P':
            'https://www.linkedin.com/in/pranith-d-jain-33742132b?utm_source=share_via&utm_content=profile&utm_medium=member_android',
        'AJ':
            'https://www.linkedin.com/in/dr-akarsha-b-2aa756126?utm_source=share_via&utm_content=profile&utm_medium=member_ios',
      };
      for (final entry in expected.entries) {
        final target = _key('about_contributor_${entry.key}');
        await _show(tester, target);
        final bounds = tester.getRect(target);
        final previousCalls = calls.length;
        final press = await _press(tester, target);
        expect(_scale(tester, target), inExclusiveRange(.97, 1));
        expect(tester.getRect(target), bounds);
        expect(calls.length, previousCalls);
        await press.up();
        await tester.pump();
        expect(calls.length, previousCalls + 1);
        expect(calls.last.arguments['url'], entry.value);
        expect(calls.last.arguments['useWebView'], isFalse);
        expect(calls.last.arguments['useSafariVC'], isFalse);
        await tester.pumpAndSettle();
        expect(_scale(tester, target), 1);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'contributor pointer cancellation and native scrolling never launch links',
    (tester) async {
      var calls = 0;
      messenger.setMockMethodCallHandler(_urlChannel, (_) async {
        calls++;
        return true;
      });
      await _mount(tester);
      final target = _key('about_contributor_K');
      await _show(tester, target);
      final cancelled = await _press(tester, target);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(_scale(tester, target), 1);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final beforeOffset = scroll.position.pixels;
      final dragged = await _press(tester, target);
      await dragged.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
      await dragged.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 100));
      await dragged.up();
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(beforeOffset));
      expect(_scale(tester, target), 1);
      expect(calls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unchanged contributor hold has no extra long-press action and activates once on release',
    (tester) async {
      var calls = 0;
      messenger.setMockMethodCallHandler(_urlChannel, (_) async {
        calls++;
        return true;
      });
      await _mount(tester);
      final target = _key('about_contributor_P');
      await _show(tester, target);
      final gesture = await _press(tester, target);
      await tester.pump(const Duration(milliseconds: 750));
      expect(_scale(tester, target), closeTo(.97, .001));
      expect(calls, 0);
      final native = tester.widget<InkWell>(
        find.descendant(of: target, matching: find.byType(InkWell)),
      );
      expect(native.onLongPress, isNull);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(_scale(tester, target), 1);
    },
  );

  testWidgets(
    'Help contact and issue report preserve mail recipients and subjects',
    (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_urlChannel, (call) async {
        calls.add(call);
        return true;
      });
      await _mount(tester);
      for (final (id, subjectKey) in [
        ('about_contact', 'about_contact_subject'),
        ('about_report', 'about_report_subject'),
      ]) {
        final target = _key(id);
        await _show(tester, target);
        final gesture = await _press(tester, target);
        expect(_scale(tester, target), lessThan(1));
        final count = calls.length;
        await gesture.up();
        await tester.pumpAndSettle();
        expect(calls.length, count + 1);
        final uri = Uri.parse(calls.last.arguments['url'] as String);
        expect(uri.scheme, 'mailto');
        expect(uri.path, 'balnadu.studio@gmail.com');
        expect(uri.queryParameters['subject'], subjectKey.tr);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'share cancellation stays silent and each valid tap keeps the native payload',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      var preparations = 0;
      final shares = <MethodCall>[];
      messenger.setMockMethodCallHandler(_apkChannel, (_) async {
        preparations++;
        return {'status': 'ready', 'path': '/cache/share/Balnadu.apk'};
      });
      messenger.setMockMethodCallHandler(_shareChannel, (call) async {
        shares.add(call);
        return 'sent';
      });
      await _mount(tester);
      final target = _key('about_share');
      await _show(tester, target);
      final cancelled = await _press(tester, target);
      expect(_scale(tester, target), lessThan(1));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(preparations, 0);
      for (var count = 1; count <= 2; count++) {
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(preparations, count);
        expect(shares, hasLength(count));
        expect(shares.last.arguments['text'], 'about_share_message'.tr);
        expect(shares.last.arguments['paths'], ['/cache/share/Balnadu.apk']);
      }
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'FAQ headers alone compress and retain open-close state and rapid-toggle behavior',
    (tester) async {
      await _mount(tester);
      await _openFaq(tester);
      final question = _question(1);
      final answer = find.text('settings_faq_a1'.tr);
      expect(
        find.ancestor(of: answer, matching: find.byType(SpringPressFeedback)),
        findsNothing,
      );
      final cancelled = await _press(tester, question);
      expect(_scale(tester, question), lessThan(1));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).first)
            .crossFadeState,
        CrossFadeState.showFirst,
      );
      await tester.tap(question);
      await tester.pump();
      expect(
        tester
            .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).first)
            .crossFadeState,
        CrossFadeState.showSecond,
      );
      await tester.pumpAndSettle();
      final rotation = tester.widget<AnimatedRotation>(
        find.byType(AnimatedRotation).first,
      );
      expect(rotation.turns, .5);
      expect(rotation.duration, const Duration(milliseconds: 180));
      for (var tap = 0; tap < 5; tap++) {
        await tester.tap(question);
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).first)
            .crossFadeState,
        CrossFadeState.showFirst,
      );
      expect(_scale(tester, question), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FAQ native scrolling cancels press and modal barrier and back dismissal still work',
    (tester) async {
      await _mount(tester);
      await _openFaq(tester);
      final question = _question(2);
      final scrollable = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      );
      final state = tester.state<ScrollableState>(scrollable);
      final gesture = await _press(tester, question);
      await gesture.moveBy(const Offset(0, -24));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(state.position.pixels, greaterThan(0));
      expect(_scale(tester, question), 1);
      expect(
        tester
            .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).at(1))
            .crossFadeState,
        CrossFadeState.showFirst,
      );
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await _openFaq(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(AboutPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('licenses native navigation and back return remain unchanged', (
    tester,
  ) async {
    await _mount(tester);
    final target = _key('about_licenses');
    await _show(tester, target);
    final gesture = await _press(tester, target);
    expect(_scale(tester, target), lessThan(1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(BalnaduLicensesPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BalnaduLicensesPage), findsNothing);
    expect(find.byType(AboutPage), findsOneWidget);
    expect(_scale(tester, target), 1);
  });

  testWidgets(
    'native contributor semantics and keyboard action execute once without pointer compression',
    (tester) async {
      var calls = 0;
      messenger.setMockMethodCallHandler(_urlChannel, (_) async {
        calls++;
        return true;
      });
      await _mount(tester);
      final semantics = tester.ensureSemantics();
      final target = _key('about_contributor_K');
      await _show(tester, target);
      final label = find.text('Kritharth Jain');
      final node = tester.getSemantics(label).getSemanticsData();
      expect(node.label, contains('Kritharth Jain'));
      expect(node.hint, 'about_external_profile'.tr);
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.hasAction(SemanticsAction.tap), isTrue);
      Focus.of(tester.element(label)).requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(calls, 1);
      expect(_scale(tester, target), 1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(calls, 1);
      semantics.dispose();
    },
  );

  testWidgets(
    'reduced motion keeps About and FAQ at scale one while actions remain immediate',
    (tester) async {
      await _mount(tester, reduced: true);
      final target = _key('about_faq');
      await _show(tester, target);
      final gesture = await _press(tester, target);
      expect(_scale(tester, target), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      final question = _question(1);
      final header = await _press(tester, question);
      expect(_scale(tester, question), 1);
      await header.up();
      await tester.pump();
      expect(
        tester
            .widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade).first)
            .crossFadeState,
        CrossFadeState.showSecond,
      );
      await tester.pumpAndSettle();
      expect(_scale(tester, question), 1);
    },
  );

  testWidgets(
    'static About rows stay still and Back uses one shared press feedback',
    (tester) async {
      await _mount(tester);
      for (final translation in [
        'about_rate',
        'about_privacy',
        'about_mission',
        'about_stories',
        'about_languages',
        'settings_version',
      ]) {
        final label = find.text(translation.tr);
        expect(
          find.ancestor(of: label, matching: find.byType(SpringPressFeedback)),
          findsNothing,
        );
        expect(
          find.ancestor(of: label, matching: find.byType(InkWell)),
          findsNothing,
        );
      }
      expect(
        find.ancestor(
          of: _key('about_back_button'),
          matching: find.byType(SpringPressFeedback),
        ),
        findsOneWidget,
      );
      expect(find.byType(SpringPressFeedback), findsNWidgets(9));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'all new FAQ solutions are readable and can close in three languages at 320 and 390dp',
    (tester) async {
      for (final width in [320.0, 390.0]) {
        await _mount(tester, width: width);
        final language = Get.find<LanguageService>();
        for (final locale in LanguageService.supported) {
          language.setLanguage(locale);
          await tester.pumpAndSettle();
          await _openFaq(tester);
          final scrollable = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          );
          for (var number = 5; number <= 12; number++) {
            final question = _question(number);
            await _show(tester, question);
            await tester.tap(question);
            await tester.pumpAndSettle();
            final answer = find.text('settings_faq_a$number'.tr);
            // Long localized answers may exceed the sheet's viewport. Verify
            // that native scrolling exposes both ends, rather than requiring
            // an entire paragraph to fit on the screen at once.
            await Scrollable.ensureVisible(
              tester.element(answer),
              alignment: 0,
            );
            await tester.pumpAndSettle();
            final viewport = tester.getRect(scrollable);
            expect(
              tester.getRect(answer).top,
              greaterThanOrEqualTo(viewport.top - 1),
              reason: '$width/${locale.languageCode}/FAQ$number start',
            );
            expect(
              tester.getSize(answer).width,
              lessThanOrEqualTo(viewport.width),
            );
            final scroll = tester.state<ScrollableState>(scrollable);
            expect(scroll.position.maxScrollExtent, greaterThan(0));
            if (tester.getSize(answer).height > viewport.height) {
              final start = scroll.position.pixels;
              await tester.drag(scrollable, const Offset(0, -120));
              await tester.pumpAndSettle();
              expect(
                scroll.position.pixels,
                greaterThan(start),
                reason: '$width/${locale.languageCode}/FAQ$number drag',
              );
            }
            await Scrollable.ensureVisible(
              tester.element(answer),
              alignment: 1,
            );
            await tester.pumpAndSettle();
            expect(
              tester.getRect(answer).bottom,
              lessThanOrEqualTo(viewport.bottom + 1),
              reason: '$width/${locale.languageCode}/FAQ$number end',
            );
            expect(
              find.ancestor(
                of: answer,
                matching: find.byType(SpringPressFeedback),
              ),
              findsNothing,
            );
            await _show(tester, question);
            await tester.tap(question);
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<AnimatedCrossFade>(
                    find.byType(AnimatedCrossFade).at(number - 1),
                  )
                  .crossFadeState,
              CrossFadeState.showFirst,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$width/${locale.languageCode}/FAQ$number',
            );
          }
          Navigator.of(tester.element(find.byType(BottomSheet))).pop();
          await tester.pumpAndSettle();
        }
      }
    },
  );

  testWidgets(
    'About and all twelve FAQs support three languages eight palettes and both appearances',
    (tester) async {
      final theme = await _mount(tester, width: 320);
      final language = Get.find<LanguageService>();
      for (final palette in AppColorTheme.values) {
        theme.setColorTheme(palette);
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          theme.setMode(mode);
          for (final locale in LanguageService.supported) {
            language.setLanguage(locale);
            await tester.pumpAndSettle();
            expect(find.text('about_title'.tr), findsOneWidget);
            await _openFaq(tester);
            expect(find.byType(AnimatedCrossFade), findsNWidgets(12));
            for (var number = 1; number <= 12; number++) {
              final question = _question(number);
              await _show(tester, question);
              expect(find.text('settings_faq_q$number'.tr), findsOneWidget);
              expect(
                'settings_faq_q$number'.tr,
                isNot('settings_faq_q$number'),
              );
              expect(
                'settings_faq_a$number'.tr,
                isNot('settings_faq_a$number'),
              );
              expect(_scale(tester, question), 1);
            }
            expect(
              tester.takeException(),
              isNull,
              reason: '${palette.name}/${mode.name}/${locale.languageCode}',
            );
            Navigator.of(tester.element(find.byType(BottomSheet))).pop();
            await tester.pumpAndSettle();
          }
        }
      }
    },
  );
}
