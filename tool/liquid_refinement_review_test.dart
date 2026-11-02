// Opt-in visual evidence for the November Liquid Glass refinement.
// Kept outside test/ so normal widget tests never write review artifacts.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';

import '../test/auth/fake_auth_backend.dart';
import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'liquid_top_header_review_test.dart' as helper;

const phase = String.fromEnvironment('REFINEMENT_PHASE', defaultValue: 'after');
const filter = String.fromEnvironment('REFINEMENT_SCREEN');
const root = '.codex-review/liquid_refinement';
final evidence = <String, Object?>{};

class _Case {
  const _Case(this.id, this.make);
  final String id;
  final Widget Function() make;
}

List<_Case> get _cases => [
  _Case('home', () => HomeScreen()),
  _Case('profile', () => HomeScreen()),
  _Case('auth', () => AuthScreen(auth: Get.find<AuthService>())),
  _Case('settings', () => const SettingsScreen()),
  _Case('about', () => const AboutPage()),
  _Case('family', () => const FamilyDashboardScreen()),
  _Case('detail', () => const BahubaliDetailScreen()),
  if (phase == 'after')
    _Case('detail_short', () => const BahubaliDetailScreen()),
];

Future<void> capture(
  WidgetTester tester,
  GlobalKey key,
  String stem,
  Map<String, Object?> info,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final failures = <String>[];
  final geometry = <String, Object?>{};
  for (final name in [
    'home_brand_header',
    'home_utility_menu_button',
    'profile_compact_header',
    'profile_header_title',
    'auth_fixed_header',
    'auth_back',
  ]) {
    final finder = find.byKey(ValueKey(name));
    if (finder.evaluate().isNotEmpty) {
      final bounds = tester.getRect(finder.first);
      geometry[name] = helper.rectList(bounds);
      if (bounds.top < 23 && name != 'auth_fixed_header') {
        failures.add('$name enters status-bar area');
      }
    }
  }
  final inner = helper.headerRects(tester, info['screen'] as String);
  geometry.addAll(inner.map((k, v) => MapEntry(k, helper.rectList(v))));
  if (inner['title'] != null &&
      inner['back'] != null &&
      inner['title']!.overlaps(inner['back']!)) {
    failures.add('title overlaps Back');
  }
  if (inner['title'] != null &&
      inner['action'] != null &&
      inner['title']!.overlaps(inner['action']!)) {
    failures.add('title overlaps action');
  }
  final nav = find.byType(GlassNavCluster);
  if (nav.evaluate().isNotEmpty) {
    geometry['bottomNav'] = helper.rectList(tester.getRect(nav));
  }
  final header = find.byType(FloatingPageHeader);
  final title = find.byKey(const ValueKey('profile_header_title'));
  if (phase == 'after' &&
      info['screen'] == 'profile' &&
      info['state'] == 'expanded' &&
      title.evaluate().isNotEmpty) {
    final center = tester.getRect(title).center.dx;
    if ((center - (info['width'] as double) / 2).abs() > 2) {
      failures.add('expanded Profile title is not screen-centered');
    }
  }
  evidence[stem] = {
    ...info,
    'geometry': geometry,
    'failures': failures,
    'floatingHeaderCount': header.evaluate().length,
    'backdropFilterCount': find.byType(BackdropFilter).evaluate().length,
  };
  await tester.runAsync(() async {
    final frame = await boundary.toImage(pixelRatio: 1);
    final data = await frame.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '$root/screenshots/$phase/$stem.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    frame.dispose();
  });
  if (phase == 'after') expect(failures, isEmpty, reason: stem);
}

Future<void> loadVisibleImages(WidgetTester tester) async {
  final images = find.byType(Image).evaluate().toList();
  var ready = false;
  await tester.runAsync(() async {
    Future.wait(
      images.map(
        (e) => precacheImage((e.widget as Image).image, e, onError: (_, _) {}),
      ),
    ).then((_) => ready = true);
  });
  for (var i = 0; i < 100 && !ready; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(
    ready,
    isTrue,
    reason: 'Production artwork must decode before capture',
  );
  await helper.settle(tester);
}

void main() {
  setUpAll(() async {
    await Directory('$root/screenshots/$phase').create(recursive: true);
    await Directory('$root/geometry').create(recursive: true);
    final old = File('$root/geometry/$phase.json');
    if (old.existsSync()) {
      evidence.addAll(
        Map<String, Object?>.from(jsonDecode(old.readAsStringSync()) as Map),
      );
    }
    await loadFonts();
  });
  tearDown(Get.reset);
  for (final spec in _cases.where(
    (c) => filter.isEmpty || filter.split(',').contains(c.id),
  )) {
    for (final width in [390.0, 320.0]) {
      for (final dark in [false, true]) {
        testWidgets(
          'refinement ${spec.id} w$width ${dark ? 'dark' : 'light'} $phase',
          (tester) async {
            final theme = await initialize();
            final index = _cases.indexWhere((c) => c.id == spec.id);
            final palette = width == 390
                ? AppColorTheme.signature
                : AppColorTheme.values[(index + 1) % 8];
            theme.setColorTheme(palette);
            theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
            final language = width == 390 || spec.id == 'auth'
                ? 'en'
                : index.isEven
                ? 'hi'
                : 'kn';
            final locale = Locale(language);
            Get.locale = locale;
            Get.find<LanguageService>().currentLocale.value = locale;
            FakeAuthBackend? backend;
            if (spec.id == 'auth') {
              backend = FakeAuthBackend();
              Get.put(await AuthService(backend: backend).init());
              backend.resolve();
              addTearDown(backend.changes.close);
            }
            final height = spec.id == 'detail_short'
                ? 430.0
                : spec.id == 'detail'
                ? 600.0
                : width == 320
                ? 700.0
                : 844.0;
            tester.view.physicalSize = Size(width, height);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetViewInsets);
            final key = GlobalKey();
            final widget = spec.make();
            if (spec.id == 'profile') {
              Get.find<HomeController>().tabIndex.value = 2;
            }
            await tester.pumpWidget(
              GetMaterialApp(
                theme: theme.themeData,
                locale: locale,
                translations: AppTranslations(),
                builder: (context, child) => RepaintBoundary(
                  key: key,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      padding: const EdgeInsets.only(top: 24, bottom: 16),
                    ),
                    child: child!,
                  ),
                ),
                home: widget,
              ),
            );
            await helper.settle(tester);
            await loadVisibleImages(tester);
            final prefix =
                '${spec.id}_w${width.toInt()}_${dark ? 'dark' : 'light'}';
            Future<void> shot(String state) async {
              await helper.settle(tester);
              await loadVisibleImages(tester);
              await capture(tester, key, '${prefix}_$state', {
                'screen': spec.id,
                'state': state,
                'phase': phase,
                'width': width,
                'height': height,
                'brightness': dark ? 'dark' : 'light',
                'locale': language,
                'palette': palette.name,
                'actualScroll': helper.mainScroll(tester)?.pixels ?? 0,
                'maxScroll': helper.mainScroll(tester)?.maxScrollExtent ?? 0,
              });
            }

            await shot('expanded');
            if (spec.id == 'auth') {
              await tester.ensureVisible(
                find.text(authText('auth_have_account')),
              );
              await tester.tap(find.text(authText('auth_have_account')));
              await helper.settle(tester);
              await shot('email');
              final email = find.descendant(
                of: find.byKey(const ValueKey('auth_email')),
                matching: find.byType(TextFormField),
              );
              final password = find.descendant(
                of: find.byKey(const ValueKey('auth_password')),
                matching: find.byType(TextFormField),
              );
              await tester.ensureVisible(email);
              await tester.tap(email);
              tester.view.viewInsets = const FakeViewPadding(bottom: 280);
              await shot('keyboard');
              tester.view.resetViewInsets();
              FocusManager.instance.primaryFocus?.unfocus();
              await helper.settle(tester);
              await tester.enterText(email, 'parent@example.com');
              await tester.enterText(password, 'Password123');
              backend!.emailPending = Completer<void>();
              final submit = find.text(authText('auth_login')).first;
              await tester.ensureVisible(submit);
              await tester.tap(submit);
              await shot('loading');
              backend.failure = FirebaseAuthException(
                code: 'network-request-failed',
              );
              backend.emailPending!.complete();
              await helper.settle(tester);
              await shot('error');
            } else {
              final scroll = helper.mainScroll(tester);
              if (scroll != null) {
                scroll.jumpTo(52.0.clamp(0, scroll.maxScrollExtent));
                await shot('mid');
                scroll.jumpTo(150.0.clamp(0, scroll.maxScrollExtent));
                await shot('collapsed');
                if (spec.id == 'profile') {
                  scroll.jumpTo(scroll.maxScrollExtent);
                  await shot('body');
                }
                scroll.jumpTo(0);
                await shot('return');
              }
              if (spec.id == 'home') {
                await tester.tap(
                  find.byKey(const ValueKey('home_utility_menu_button')),
                );
                await helper.settle(tester);
                await shot('utility');
              }
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }
    }
  }
  tearDownAll(() async {
    await File(
      '$root/geometry/$phase.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(evidence));
  });
}
