// Opt-in actual Flutter About/FAQ captures. Capture "before" before edits.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;

const phase = String.fromEnvironment(
  'STEP4_REVIEW_PHASE',
  defaultValue: 'after',
);
const output = '.codex-review/about_help_spring/$phase';

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('$phase $mode About and Help production render', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final theme = await initialize();
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      Get.locale = LanguageService.english;
      Get.find<LanguageService>().currentLocale.value = LanguageService.english;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const urls = MethodChannel('plugins.flutter.io/url_launcher');
      messenger.setMockMethodCallHandler(urls, (_) async => true);
      addTearDown(() => messenger.setMockMethodCallHandler(urls, null));
      final boundary = GlobalKey();
      await t.pumpWidget(
        GetMaterialApp(
          debugShowCheckedModeBanner: false,
          translations: AppTranslations(),
          locale: LanguageService.english,
          fallbackLocale: LanguageService.english,
          theme: theme.themeData,
          builder: (_, child) => RepaintBoundary(key: boundary, child: child!),
          home: const AboutPage(),
        ),
      );
      await t.pumpAndSettle();
      await waitAssets(t);
      final c = Capture(t, boundary, '${mode}_about');
      await c.still('top_rest');
      final mainScroll = find.byType(Scrollable).first;
      final position = t.state<ScrollableState>(mainScroll).position;
      position.jumpTo(220);
      await t.pumpAndSettle();
      await waitAssets(t);
      await c.still('contributors_rest');
      final contributor = find
          .ancestor(
            of: find.text('Pranith D Jain'),
            matching: find.byType(InkWell),
          )
          .first;
      c.rect('contributor', contributor);
      if (phase == 'after') {
        await c.press('contributor', contributor);
        await c.longPress('contributor_long_press', contributor);
      }
      position.jumpTo(430);
      await t.pumpAndSettle();
      await c.still('help_rest');
      final faq = find.byKey(const ValueKey('about_faq'));
      c.rect('faq_entry', faq);
      if (phase == 'after') await c.press('faq_entry', faq);
      await t.tap(faq);
      await t.pumpAndSettle();
      expect(find.text('settings_faq_q1'.tr), findsOneWidget);
      await c.still('faq_collapsed_rest');
      final header = find
          .ancestor(
            of: find.text('settings_faq_q1'.tr),
            matching: find.byType(InkWell),
          )
          .first;
      c.rect('faq_header', header);
      if (phase == 'after') await c.press('faq_header', header);
      await t.tap(header);
      await t.pumpAndSettle();
      await c.still('faq_first_answer_rest');
      await t.tap(header);
      await t.pumpAndSettle();
      if (phase == 'after') {
        await c.scroll('faq_scroll_cancel', header, const Offset(0, -210));
        final usefulQuestion = find.text('settings_faq_q5'.tr);
        await t.ensureVisible(usefulQuestion);
        await t.pumpAndSettle();
        await t.tap(
          find
              .ancestor(of: usefulQuestion, matching: find.byType(InkWell))
              .first,
        );
        await t.pumpAndSettle();
        await Scrollable.ensureVisible(t.element(usefulQuestion), alignment: .18);
        await t.pumpAndSettle();
        await c.still('new_faq_solution_intentional_content');
        final faqScroll = find.byType(Scrollable).last;
        t
            .state<ScrollableState>(faqScroll)
            .position
            .jumpTo(
              t.state<ScrollableState>(faqScroll).position.maxScrollExtent,
            );
        await t.pumpAndSettle();
        await c.still('new_faqs_intentional_content');
      }
      Navigator.of(t.element(header)).pop();
      await t.pumpAndSettle();
      await c.still('faq_dismissed_rest');
      if (phase == 'after') {
        await c.scroll('about_scroll_cancel', faq, const Offset(0, -210));
      }
      position.jumpTo(position.maxScrollExtent);
      await t.pumpAndSettle();
      await c.still('legal_rest');
      final licenses = find.byKey(const ValueKey('about_licenses'));
      c.rect('licenses', licenses);
      if (phase == 'after') await c.press('licenses', licenses);
      await t.tap(licenses);
      await t.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      await c.still('licenses_destination_rest');
      c.save();
      expect(t.takeException(), isNull);
    });
  }
}

class Capture {
  final WidgetTester t;
  final GlobalKey boundary;
  final String stem;
  final geometry = <String, Object>{};
  Capture(this.t, this.boundary, this.stem);

  void rect(String name, Finder f) {
    final r = t.getRect(f);
    geometry[name] = [r.left, r.top, r.width, r.height];
  }

  Future<void> still(String name, {bool frame = false}) async {
    await t.pump();
    await t.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final path = frame
          ? '$output/frames/${stem}_$name.png'
          : '$output/${stem}_$name.png';
      final file = File(path);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> press(String action, Finder f) async {
    var frame = 0;
    Future<void> sample() =>
        still('$action/${(frame++).toString().padLeft(4, '0')}', frame: true);
    await sample();
    final gesture = await t.startGesture(t.getCenter(f));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await still('${action}_pressed');
    await gesture.cancel();
    for (var i = 0; i < 18; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await t.pumpAndSettle();
    await still('${action}_settled');
  }

  Future<void> longPress(String action, Finder f) async {
    rect(action, f);
    var frame = 0;
    Future<void> sample() =>
        still('$action/${(frame++).toString().padLeft(4, '0')}', frame: true);
    await sample();
    final gesture = await t.startGesture(t.getCenter(f));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await still('${action}_pressed');
    await gesture.cancel();
    for (var i = 0; i < 18; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await t.pumpAndSettle();
    await still('${action}_settled');
  }

  Future<void> scroll(String action, Finder f, Offset delta) async {
    rect(action, f);
    var frame = 0;
    Future<void> sample() =>
        still('$action/${(frame++).toString().padLeft(4, '0')}', frame: true);
    await sample();
    final gesture = await t.startGesture(t.getCenter(f));
    await t.pump(const Duration(milliseconds: 140));
    await sample();
    await gesture.moveBy(const Offset(0, -24));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(delta / 8);
      await t.pump(const Duration(milliseconds: 33));
      await sample();
    }
    await gesture.up();
    await t.pumpAndSettle();
    await still('${action}_settled');
    expect(find.byType(AboutPage), findsOneWidget);
  }

  void save() => File(
    '$output/${stem}_geometry.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(geometry));
}
