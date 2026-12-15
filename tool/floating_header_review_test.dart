import '../test/interactive_quiz_fixture.dart';
// Opt-in production-widget evidence. This is intentionally outside test/.
// flutter test tool/floating_header_review_test.dart --dart-define=FLOATING_HEADER_PHASE=before
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/licenses_page.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/auth/account_setup.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';

import '../test/color_theme_test.dart' show initialize;
import '../test/auth/fake_auth_backend.dart';
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment(
  'FLOATING_HEADER_PHASE',
  defaultValue: 'after',
);
const root = '.codex-review/floating_header/package';
const group = String.fromEnvironment(
  'FLOATING_HEADER_GROUP',
  defaultValue: 'primary',
);
const filter = String.fromEnvironment('FLOATING_HEADER_SCREEN');
const captureOnly = bool.fromEnvironment('FLOATING_HEADER_CAPTURE_ONLY');
final evidence = <String, Object?>{};

class _Screen {
  const _Screen(
    this.id,
    this.make, {
    this.width = 390,
    this.height = 844,
    this.language = 'en',
    this.scale = 1,
    this.prepare,
    this.fixed = true,
  });
  final String id;
  final Widget Function() make;
  final double width, height, scale;
  final String language;
  final bool fixed;
  final Future<void> Function(WidgetTester)? prepare;
}

List<_Screen> get _screens => [
  if (group == 'primary' || group == 'all') ...[
    _Screen('settings', () => const SettingsScreen()),
    _Screen('story_detail', () => const BahubaliDetailScreen(), height: 600),
    _Screen('about', () => const AboutPage()),
    _Screen(
      'security_setup',
      () => const SecurityQuestionSetupScreen(pin: '1234', enableLock: false),
    ),
    _Screen('search', () => const Scaffold(body: SearchTab())),
    _Screen('profile', () => const Scaffold(body: ProfileTab())),
  ],
  if (group == 'consumers' || group == 'all') ...[
    _Screen('family_dashboard', () => const FamilyDashboardScreen()),
    _Screen('all_stories', () => const AllStoriesPage()),
    _Screen('avatar', () => const MyAvatarScreen()),
    _Screen('quiz', () => QuizScreen()),
    _Screen('pin_setup', () => const PinSetupScreen()),
    _Screen('pin_unlock', () => PinUnlockScreen(onUnlocked: () {})),
    _Screen('forgot_pin', () => const ForgotPinScreen()),
    _Screen(
      'licenses',
      () => phase == 'before'
          ? const LicensePage(
              applicationName: 'Balnadu',
              applicationVersion: '1.0.0',
            )
          : const BalnaduLicensesPage(),
    ),
  ],
  if (group == 'extra' || group == 'all') ...[
    _Screen(
      'interactive_quiz',
      () => const InteractiveQuizScreen(
        storyId: 'bhaktamara_stotra',
        variant: QuizVariant.story,
      ),
    ),
    _Screen(
      'quiz_review',
      () => const QuizReviewScreen(
        storyId: 'bhaktamara_stotra',
        variant: QuizVariant.story,
        answers: {},
      ),
    ),
    _Screen(
      'interactive_quiz_result',
      () => const InteractiveQuizScreen(
        storyId: 'bhaktamara_stotra',
        variant: QuizVariant.story,
      ),
      prepare: (tester) async {
        final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
        final session = state.session as InteractiveQuizSession;
        session.answers.addAll({
          for (final question in session.questions)
            question.id: question.solution,
        });
        final progress = Get.find<ProgressService>();
        progress.earnedBadgeIds.addAll(allBadges.map((badge) => badge.id));
        progress.recordQuizResult(
          storyId: 'bhaktamara_stotra',
          storyTitle: storyForId('bhaktamara_stotra').title,
          score: session.score,
          total: session.questions.length * 10,
          quizId: quizVariantId('bhaktamara_stotra', QuizVariant.story),
          answers: session.answers,
        );
        session.finished = true;
        Get.find<LanguageService>().currentLocale.refresh();
        await settle(tester);
      },
    ),
    _Screen(
      'quiz_result',
      () => QuizScreen(),
      prepare: (tester) async {
        Get.find<QuizController>().finished.value = true;
        await settle(tester);
      },
    ),
    _Screen(
      'all_story_progress',
      () => const FamilyDashboardScreen(),
      prepare: (tester) async {
        Get.find<ProgressService>().readerPositions['bahubali'] = 1;
        await settle(tester);
        final link = find.text('dash_see_all'.tr);
        await tester.scrollUntilVisible(
          link,
          350,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(link);
        await settle(tester);
      },
    ),
    _Screen(
      'licenses_detail',
      () => phase == 'before'
          ? const LicensePage(
              applicationName: 'Balnadu',
              applicationVersion: '1.0.0',
            )
          : const BalnaduLicensesPage(),
      prepare: (tester) async {
        final row = phase == 'before'
            ? find.text('balnadu_review_registry')
            : find.byKey(
                const ValueKey('license_package_balnadu_review_registry'),
              );
        await tester.ensureVisible(row);
        await tester.tap(row);
        await settle(tester);
      },
    ),
  ],
  if (group == 'unchanged' || group == 'all') ...[
    _Screen('home', () => HomeScreen()),
    _Screen('story_reader', () => StoryReaderScreen()),
    _Screen('comic_reader', () => ComicReaderScreen()),
    _Screen('story_reader_vertical', () => StoryReaderScreen()),
    _Screen('comic_reader_vertical', () => ComicReaderScreen()),
    _Screen('auth_welcome', () => AuthScreen(auth: Get.find<AuthService>())),
    _Screen(
      'auth_login',
      () => AuthScreen(auth: Get.find<AuthService>()),
      prepare: (tester) async {
        await tester.ensureVisible(find.text('I already have an account'));
        await tester.tap(find.text('I already have an account'));
        await settle(tester);
      },
    ),
    _Screen(
      'auth_create',
      () => AuthScreen(auth: Get.find<AuthService>()),
      prepare: (tester) async {
        await tester.ensureVisible(find.text('Begin the journey'));
        await tester.tap(find.text('Begin the journey'));
        await settle(tester);
      },
    ),
    _Screen(
      'auth_setup',
      () => const Scaffold(body: AuthGatewayScope(child: AccountSetupDialog())),
      fixed: false,
    ),
    _Screen(
      'auth_reset',
      () => AuthScreen(auth: Get.find<AuthService>()),
      fixed: false,
      prepare: (tester) async {
        await tester.ensureVisible(find.text(authText('auth_have_account')));
        await tester.tap(find.text(authText('auth_have_account')));
        await settle(tester);
        await tester.ensureVisible(find.text(authText('auth_forgot')));
        await tester.tap(find.text(authText('auth_forgot')));
        await settle(tester);
      },
    ),
  ],
  if (group == 'matrix') ...[
    _Screen(
      'family_dashboard_w320',
      () => const FamilyDashboardScreen(),
      width: 320,
      language: 'en',
    ),
    _Screen(
      'family_dashboard_w360',
      () => const FamilyDashboardScreen(),
      width: 360,
      language: 'en',
    ),
    for (final width in [320, 360, 390, 412, 430, 600, 800, 1024]) ...[
      _Screen(
        'settings_w$width',
        () => const SettingsScreen(),
        width: width.toDouble(),
        language: width % 3 == 0
            ? 'hi'
            : width % 3 == 1
            ? 'kn'
            : 'en',
        scale: width == 320 || width == 800 ? 1.5 : 1,
      ),
      _Screen(
        'about_w$width',
        () => const AboutPage(),
        width: width.toDouble(),
        language: width % 3 == 0
            ? 'hi'
            : width % 3 == 1
            ? 'kn'
            : 'en',
        scale: width == 320 || width == 800 ? 1.5 : 1,
      ),
      _Screen(
        'detail_w$width',
        () => const BahubaliDetailScreen(),
        width: width.toDouble(),
        height: width < 600 ? 600 : 900,
        language: width % 3 == 0
            ? 'hi'
            : width % 3 == 1
            ? 'kn'
            : 'en',
        scale: width == 320 || width == 800 ? 1.5 : 1,
      ),
    ],
  ],
];

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

List<double> rectList(Rect r) => [r.left, r.top, r.width, r.height];

Map<String, Rect> headerRects(WidgetTester tester, String id) {
  final result = <String, Rect>{};
  final header = find.byType(FloatingPageHeader);
  if (header.evaluate().isNotEmpty) {
    final widget = tester.widget<FloatingPageHeader>(header.first);
    result['header'] = tester.getRect(header.first);
    final title = widget.titleKey != null
        ? find.byKey(widget.titleKey!)
        : find.descendant(of: header.first, matching: find.text(widget.title));
    if (title.evaluate().isNotEmpty) {
      result['title'] = tester.getRect(title.first);
    }
    final back = find.descendant(
      of: header.first,
      matching: find.byType(RoundGlassBackButton),
    );
    if (back.evaluate().isNotEmpty) result['back'] = tester.getRect(back.first);
    if (widget.trailing != null) {
      final action = find.descendant(
        of: header.first,
        matching: find.byWidget(widget.trailing!),
      );
      if (action.evaluate().isNotEmpty) {
        result['action'] = tester.getRect(action.first);
      }
    }
  } else {
    final back = find.byType(RoundGlassBackButton);
    if (back.evaluate().isNotEmpty) result['back'] = tester.getRect(back.first);
    final title = switch (id) {
      'security_setup' => find.text('pin_recovery_setup_title'.tr),
      'search' => find.byType(BalnaduWordmark),
      'profile' => find.text('profile_title'.tr),
      _ => find.byType(AppBar),
    };
    if (title.evaluate().isNotEmpty) {
      result['title'] = tester.getRect(title.first);
    }
    final authHeader = find.byKey(const ValueKey('auth_fixed_header'));
    if (authHeader.evaluate().isNotEmpty) {
      result['header'] = tester.getRect(authHeader);
    }
    final homeHeader = find.byKey(const ValueKey('home_brand_header'));
    if (homeHeader.evaluate().isNotEmpty) {
      result['header'] = tester.getRect(homeHeader);
    }
    if (id == 'search') {
      final searchHeader = find.byKey(const ValueKey('discover_fixed_header'));
      if (searchHeader.evaluate().isNotEmpty) {
        result['header'] = tester.getRect(searchHeader);
      }
    }
    if (id == 'profile') {
      final profileHeader = find.byKey(
        const ValueKey('profile_compact_header'),
      );
      if (profileHeader.evaluate().isNotEmpty) {
        result['header'] = tester.getRect(profileHeader);
      }
    }
  }
  return result;
}

ScrollPosition? mainScroll(WidgetTester tester) {
  final states = find
      .byType(Scrollable)
      .evaluate()
      .map((e) => (e as StatefulElement).state)
      .whereType<ScrollableState>();
  ScrollPosition? best;
  for (final state in states) {
    if (axisDirectionToAxis(state.position.axisDirection) != Axis.vertical) {
      continue;
    }
    if (best == null || state.position.maxScrollExtent > best.maxScrollExtent) {
      best = state.position;
    }
  }
  return best;
}

Future<void> screenshot(
  WidgetTester tester,
  GlobalKey key,
  String stem, {
  bool frame = false,
  double pixelRatio = 1.5,
}) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        frame
            ? '$root/scroll_frames/$phase/$stem.png'
            : '$root/screenshots/$phase/$stem.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  setUpAll(() async {
    await Directory('$root/screenshots/$phase').create(recursive: true);
    await Directory('$root/geometry').create(recursive: true);
    await Directory('$root/scroll_frames/$phase').create(recursive: true);
    final previous = File('$root/geometry/${phase}_$group.json');
    if (previous.existsSync()) {
      evidence.addAll(
        Map<String, Object?>.from(
          jsonDecode(await previous.readAsString()) as Map,
        ),
      );
    }
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(
        ['balnadu_review_registry'],
        'Review attribution fixture: Apache License 2.0.\n\n${List.generate(30, (i) => 'Attribution paragraph ${i + 1}. This synthetic registry entry exercises the production license paragraph layout.').join('\n\n')}',
      );
    });
    await loadFonts();
  });
  tearDown(Get.reset);
  for (final screen in _screens.where(
    (s) => filter.isEmpty || s.id == filter,
  )) {
    for (final dark in [false, true]) {
      testWidgets(
        'floating production ${screen.id} ${dark ? 'dark' : 'light'} $phase',
        (tester) async {
          final theme = await initialize();
          installQuizFixture();
          if (group == 'matrix') {
            final widthIndex = [
              320,
              360,
              390,
              412,
              430,
              600,
              800,
              1024,
            ].indexOf(screen.width.toInt());
            theme.setColorTheme(AppColorTheme.values[widthIndex]);
          }
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          final locale = Locale(screen.language);
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          if (screen.id.endsWith('_vertical')) {
            Get.find<SettingsService>().setReaderStyle(
              ReaderStyle.verticalFlow,
            );
          }
          if (screen.id.startsWith('auth_')) {
            final backend = FakeAuthBackend();
            Get.put(await AuthService(backend: backend).init());
            backend.resolve();
            addTearDown(backend.changes.close);
          }
          tester.view.physicalSize = Size(screen.width, screen.height);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final key = GlobalKey();
          final productionWidget = screen.make();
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
                    textScaler: TextScaler.linear(screen.scale),
                  ),
                  child: child!,
                ),
              ),
              home: productionWidget,
            ),
          );
          await settle(tester);
          if (screen.prepare != null) await screen.prepare!(tester);
          await settle(tester);
          for (var i = 0; i < 4; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          await settle(tester);
          final visibleImages = find.byType(Image).evaluate().where((element) {
            final render = element.renderObject;
            return render is RenderBox &&
                render.hasSize &&
                (render.localToGlobal(Offset.zero) & render.size).overlaps(
                  Offset.zero & Size(screen.width, screen.height),
                );
          }).toList();
          await tester.runAsync(
            () => Future.wait(
              visibleImages.map(
                (element) => precacheImage(
                  (element.widget as Image).image,
                  element,
                  onError: (_, _) {},
                ),
              ),
            ).timeout(const Duration(seconds: 15)),
          );
          await settle(tester);
          final hero = find.byKey(const ValueKey('story_detail_hero_image'));
          if (hero.evaluate().isNotEmpty) {
            final image = tester.widget<Image>(hero);
            await tester.runAsync(
              () => precacheImage(
                image.image,
                tester.element(hero),
              ).timeout(const Duration(seconds: 15)),
            );
            await settle(tester);
            final raw = find.descendant(
              of: hero,
              matching: find.byType(RawImage),
            );
            expect(
              tester.widget<RawImage>(raw).image,
              isNotNull,
              reason:
                  'Production detail artwork must decode before visual proof',
            );
          }
          final original = headerRects(tester, screen.id);
          final scroll = mainScroll(tester);
          final max = scroll?.maxScrollExtent ?? 0;
          final checkpoints = <String, double>{
            '00_top': 0,
            if (group != 'matrix') '01_50dp': 50,
            '02_150dp': 150,
            if (group != 'matrix') '03_middle': max / 2,
            if (group != 'matrix') '04_near_bottom': max - 50,
            '05_max': max,
            '06_return_top': 0,
          };
          for (final entry in checkpoints.entries) {
            if (scroll != null) {
              if (entry.key == '05_max' || entry.key == '04_near_bottom') {
                for (var i = 0; i < 4; i++) {
                  scroll.jumpTo(
                    (scroll.maxScrollExtent -
                            (entry.key == '04_near_bottom' ? 50 : 0))
                        .clamp(0, scroll.maxScrollExtent),
                  );
                  await settle(tester);
                }
              } else {
                scroll.jumpTo(entry.value.clamp(0, scroll.maxScrollExtent));
              }
            }
            await settle(tester);
            final current = headerRects(tester, screen.id);
            final stem = '${screen.id}_${dark ? 'dark' : 'light'}_${entry.key}';
            final failures = <String>[];
            for (final name in original.keys) {
              if (current[name] != original[name]) {
                failures.add(
                  '$name moved: ${original[name]} -> ${current[name]}',
                );
              }
            }
            if (current['title'] != null &&
                current['back'] != null &&
                current['title']!.overlaps(current['back']!)) {
              failures.add('title overlaps back');
            }
            if (current['title'] != null &&
                current['action'] != null &&
                current['title']!.overlaps(current['action']!)) {
              failures.add('title overlaps action');
            }
            final clipBounds = <List<double>>[];
            for (final element in [
              ...find
                  .byKey(const ValueKey('floating_header_content_clip'))
                  .evaluate(),
              ...find
                  .byKey(const ValueKey('discover_scroll_viewport'))
                  .evaluate(),
              ...find
                  .byKey(const ValueKey('profile_scroll_viewport'))
                  .evaluate(),
            ]) {
              final clip = element.widget as ClipRect;
              final render = element.renderObject! as RenderBox;
              final bounds =
                  (clip.clipper?.getClip(render.size) ??
                          (Offset.zero & render.size))
                      .shift(render.localToGlobal(Offset.zero));
              clipBounds.add(rectList(bounds));
              if (phase == 'after') {
                for (final name in ['title', 'back']) {
                  final control = current[name];
                  if (control != null && control.bottom > bounds.top + .1) {
                    failures.add('content paint clip overlaps $name');
                  }
                }
              }
            }
            final opaqueBars = <List<double>>[];
            if (phase == 'after') {
              for (final element in find.byType(DecoratedBox).evaluate()) {
                final decoration = (element.widget as DecoratedBox).decoration;
                if (decoration is! BoxDecoration ||
                    (decoration.color?.a ?? 0) < .99) {
                  continue;
                }
                final render = element.renderObject;
                if (render is! RenderBox || !render.hasSize) continue;
                final bounds = render.localToGlobal(Offset.zero) & render.size;
                if (bounds.width >= screen.width * .85 &&
                    bounds.height <= 200 &&
                    bounds.top < 100 &&
                    bounds.height > 10) {
                  opaqueBars.add(rectList(bounds));
                }
              }
              if (screen.fixed &&
                  current['header'] != null &&
                  opaqueBars.isNotEmpty) {
                failures.add('opaque full-width header material');
              }
            }
            evidence[stem] = {
              'screen': screen.id,
              'phase': phase,
              'brightness': dark ? 'dark' : 'light',
              'viewport': [screen.width, screen.height],
              'safeArea': [24, 16],
              'locale': screen.language,
              'textScale': screen.scale,
              'palette': theme.colorTheme.value.name,
              'requestedScroll': entry.value,
              'actualScroll': scroll?.pixels ?? 0,
              'maxScrollExtent': scroll?.maxScrollExtent ?? 0,
              'geometry': current.map(
                (name, rect) => MapEntry(name, rectList(rect)),
              ),
              'scrollPaintClips': clipBounds,
              'opaqueFullWidthHeaderCandidates': opaqueBars,
              'geometryFailures': failures,
              'productionWidget': productionWidget.runtimeType.toString(),
            };
            await screenshot(
              tester,
              key,
              stem,
              pixelRatio: group == 'matrix' ? 1 : 1.5,
            );
            if (phase == 'after' && screen.fixed && !captureOnly) {
              expect(failures, isEmpty, reason: stem);
            }
          }
          if ((screen.id == 'settings' ||
                  screen.id == 'family_dashboard' ||
                  screen.id == 'about') &&
              scroll != null &&
              max > 0) {
            scroll.animateTo(
              max,
              duration: const Duration(milliseconds: 1200),
              curve: Curves.linear,
            );
            for (var i = 0; i <= 24; i++) {
              await tester.pump(const Duration(milliseconds: 50));
              await screenshot(
                tester,
                key,
                '${screen.id}_${dark ? 'dark' : 'light'}_${i.toString().padLeft(3, '0')}',
                frame: true,
                pixelRatio: 1,
              );
            }
            scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 600),
              curve: Curves.linear,
            );
            for (var i = 25; i <= 36; i++) {
              await tester.pump(const Duration(milliseconds: 50));
              await screenshot(
                tester,
                key,
                '${screen.id}_${dark ? 'dark' : 'light'}_${i.toString().padLeft(3, '0')}',
                frame: true,
                pixelRatio: 1,
              );
            }
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  }
  tearDownAll(() async {
    await File(
      '$root/geometry/${phase}_$group.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(evidence));
  });
}
