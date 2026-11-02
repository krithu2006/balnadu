import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/decorations.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/main.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'auth/fake_auth_backend.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

/// Dismisses any badge-unlock dialog(s) currently on screen. Badges can pop
/// up at moments this test doesn't otherwise care about — a perfect
/// first-ever quiz unlocks two at once (First Story, Perfect Score), and
/// opening the reader can unlock Early Bird/Night Owl depending on the real
/// wall-clock time the test happens to run at. Both would otherwise block
/// taps on whatever's underneath.
Future<void> _dismissAnyBadgeDialogs(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    // Give any in-flight dialog transition (entrance or the previous
    // iteration's exit) a moment to finish before checking — tapping mid
    // transition can land on a route that's animating offstage.
    await tester.pump(const Duration(milliseconds: 200));
    // 'close'.tr, not a hardcoded 'Close': this runs under whatever locale
    // the current test set, and a missed non-English button would leave a
    // dialog's looping confetti stuck forever.
    final closeButton = find.text('close'.tr);
    if (closeButton.evaluate().isEmpty) return;
    await tester.tap(closeButton.first, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Bahubali's scene count, read from the data rather than written down.
/// The prose has already been re-cut once (17 scenes became 24), and every
/// literal in this file went stale in the same commit.
int get _sceneCount => bahubaliStory().pages.length;

/// Opens the story from the Home tab and settles on the resume scene.
///
/// Home now lists stories as compact cards with no inline Read button — the
/// read action lives on Story Detail — so the default path is two taps: the
/// story card, then 'read_story' on the detail screen. Callers that already
/// know their affordance (a Continue Reading shortcut, say) pass [button] and
/// keep the single-tap route.
///
/// Cards can start below the fold in the test viewport, so scroll into range
/// before tapping.
Future<void> _openReader(WidgetTester tester, {Finder? button}) async {
  if (button == null) {
    final card = find.byKey(const ValueKey('home_story_bahubali'));
    await tester.scrollUntilVisible(
      card,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
  }
  final target = button ?? find.text('read_story'.tr);
  await tester.ensureVisible(target.first);
  await tester.pumpAndSettle();
  await tester.tap(target.first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _dismissAnyBadgeDialogs(tester);
  await tester.pumpAndSettle();
}

/// Taps forward once. Prose reads straight through — nothing interrupts a
/// turn, and nothing has to be dismissed.
Future<void> _tapForward(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.chevron_right_rounded).hitTestable());
  // The fixed 400ms pump this used to do was sized to catch the chapter
  // toast mid-flight. With the toast gone the turn is the only animation in
  // play, so wait it out properly instead of guessing at a duration.
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    // Must run before ProgressService — it looks up ProfileService in init().
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    await Get.putAsync(() => AppThemeService().init());
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    await Get.putAsync(() => ParentService().init());
    await Get.putAsync(() => AudioPlayerService().init());
    Get.put(GlossaryService());
    Get.put(SearchTabController());
    final backend = FakeAuthBackend();
    final auth = await Get.putAsync(() => AuthService(backend: backend).init());
    backend.resolve();
    await auth.continueAsGuest();
    addTearDown(() async {
      auth.onClose();
      await backend.changes.close();
    });
  });

  void useTallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('shader curl stays stable in a compact phone viewport', (
    tester,
  ) async {
    // This is intentionally the smaller 320×640 layout used by many older
    // Android handsets. Widget tests cannot measure GPU frame time, but it
    // verifies the actual shader can run and complete at that size.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = PageFlipViewController();
    var changedTo = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 520,
          child: PageFlipView(
            controller: controller,
            onPageChanged: (page) => changedTo = page,
            pages: const [
              ColoredBox(color: Colors.amber),
              ColoredBox(color: Colors.teal),
            ],
          ),
        ),
      ),
    );

    await tester.runAsync(
      () => ui.FragmentProgram.fromAsset('shaders/page_curl.frag'),
    );

    controller.flipNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const ValueKey('page_turn_curl')), findsOneWidget);
    expect(
      changedTo,
      -1,
      reason: 'progress changes only when the turn commits',
    );

    await tester.pumpAndSettle();
    expect(changedTo, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader flip advances one page at a time', (tester) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await _openReader(tester);
    expect(find.textContaining('Page 1 of $_sceneCount'), findsOneWidget);

    for (var page = 2; page <= 3; page++) {
      await _tapForward(tester);
      expect(
        find.textContaining('Page $page of $_sceneCount'),
        findsOneWidget,
        reason: 'expected exactly one page to advance per tap',
      );
    }

    // Flip back one page, confirming backward flip also moves by exactly one.
    await tester.tap(
      find.widgetWithIcon(ReaderArrowButton, Icons.chevron_left_rounded),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 of $_sceneCount'), findsOneWidget);
  });

  testWidgets(
    'curl commit restarts narration once; cancellation saves nothing',
    (tester) async {
      useTallPhone(tester);
      const tts = MethodChannel('flutter_tts');
      final spoken = <String>[];
      var stops = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(tts, (
        call,
      ) async {
        if (call.method == 'getVoices') {
          return [
            {'name': 'English male', 'locale': 'en-US'},
          ];
        }
        if (call.method == 'speak') {
          final args = call.arguments;
          spoken.add(args is Map ? args['text'] as String : args as String);
        }
        if (call.method == 'stop') stops++;
        return 1;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          tts,
          null,
        ),
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await _openReader(tester);
      final reader = Get.find<ReaderController>();
      Get.find<SettingsService>().autoplayNarration.value = true;
      await reader.toggleNarration();
      await tester.pump();
      expect(spoken, [
        ReaderController.sanitizeNarrationText(bahubaliStory().pages[0].text),
      ]);
      final beforeStops = stops;
      final progress = Get.find<ProgressService>();
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(PageFlipView)),
      );
      await drag.moveBy(const Offset(-30, 0));
      await drag.moveBy(const Offset(-60, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await drag.up();
      // Narration's pulse intentionally never settles while speech is active.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(reader.currentPage.value, 0);
      expect(progress.readerPosition('bahubali'), 0);
      expect(spoken, hasLength(1));
      expect(stops, beforeStops);
      await tester.tap(find.byIcon(Icons.chevron_right_rounded).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(reader.currentPage.value, 1);
      expect(progress.readerPosition('bahubali'), 1);
      expect(spoken, [
        ReaderController.sanitizeNarrationText(bahubaliStory().pages[0].text),
        ReaderController.sanitizeNarrationText(bahubaliStory().pages[1].text),
      ]);
      expect(stops, greaterThan(beforeStops));
      expect(find.text('Slow settle'), findsNothing);
      expect(find.text('Curl width'), findsNothing);
      await tester.tap(find.byType(RoundGlassBackButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('backing out keeps progress, and resumes where it left off', (
    tester,
  ) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await _openReader(tester);
    for (var i = 0; i < 3; i++) {
      await _tapForward(tester);
    }
    expect(find.textContaining('Page 4 of $_sceneCount'), findsOneWidget);

    // Not `pageBack()`: that looks for an AppBar's back button, and the
    // reader has no AppBar any more — its exit is the floating glass button
    // at the top-left, which is what a child actually taps.
    await tester.tap(find.byType(RoundGlassBackButton));
    await tester.pumpAndSettle();

    // Backing out of the reader lands on Story Detail, not Home. Home's
    // compact cards carry no resume line by design, so there is nothing to
    // assert on the way past — the resume point lives in ProgressService and
    // shows up when the reader is reopened.
    // Story Detail swaps its Read action for a resume one once there is
    // progress to resume, so this is the affordance a returning child sees.
    await _openReader(tester, button: find.text('continue_reading'.tr));
    expect(find.textContaining('Page 4 of $_sceneCount'), findsOneWidget);
  });

  testWidgets(
    'reading through every scene and answering every question reaches '
    '100/100 with 3 stars, then Back to Home shows it on the Profile tab',
    (tester) async {
      useTallPhone(tester);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await _openReader(tester);

      // Walk every scene. Every turn goes straight through.
      for (var page = 2; page <= _sceneCount; page++) {
        await _tapForward(tester);
        expect(
          find.textContaining('Page $page of $_sceneCount'),
          findsOneWidget,
        );
      }

      // The last scene goes straight to the final quiz.
      await tester.tap(find.byIcon(Icons.auto_awesome_rounded).hitTestable());
      await tester.pumpAndSettle();

      expect(find.byType(QuizIntroScreen), findsOneWidget);
      await tester.tap(find.byType(QuizIntroScreen));
      await tester.pumpAndSettle();

      // Correct answers are read from the quiz data rather than written
      // out here. The literal list this replaces had drifted out of sync
      // with the content and failed on a single changed option, which says
      // nothing about the flow this test actually covers.
      final correctAnswers = [
        for (final q in quizForStory('bahubali'))
          q.options[q.correctOptionIndex],
      ];

      // From here on, pump fixed durations rather than pumpAndSettle: the
      // auto-advance is a plain Future.delayed(1100ms) that pumpAndSettle won't
      // wait through, and the results screen runs looping confetti that never
      // settles at all.
      for (var i = 0; i < correctAnswers.length; i++) {
        expect(find.text('Score: ${i * 10}/100'), findsOneWidget);
        await tester.tap(find.text(correctAnswers[i]));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump(const Duration(milliseconds: 400));
      }

      // Let the trophy and staggered star animations play out.
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.text('100 / 100'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));

      // A perfect first-ever quiz unlocks First Story + Perfect Score together.
      await _dismissAnyBadgeDialogs(tester);

      await tester.tap(find.text('Back to Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.tap(find.text('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The header, stats row, and badge grid push Reading History below the
      // fold in the test viewport — the Profile scroll view is lazy, so it isn't
      // even built until scrolled into view. Drag manually rather than
      // scrollUntilVisible: this screen has more than one Scrollable, which
      // scrollUntilVisible can't disambiguate on its own.
      final history = find.text('Reading History');
      for (var i = 0; i < 6; i++) {
        if (history.evaluate().isNotEmpty) break;
        await tester.drag(
          find.byKey(const ValueKey('profile_main_scroll')),
          const Offset(0, -300),
        );
        await tester.pump();
      }
      // The redesigned history row lists the story by name; the old
      // 'Score: 100/100' line it used to carry is no longer rendered.
      expect(history, findsOneWidget);
      expect(
        find.text('Bahubali'),
        findsWidgets,
        reason: 'the finished story is named on the Profile tab',
      );
    },
  );

  testWidgets('switching to Kannada translates the home screen and reader', (
    tester,
  ) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    Get.find<LanguageService>().setLanguage(LanguageService.kannada);
    await tester.pumpAndSettle();

    // Home strings switch to Kannada script. The app-title assertion that
    // used to sit here named a product name no longer in the codebase.
    expect(find.text('ಮುಖಪುಟ'), findsOneWidget); // home tab

    await _openReader(tester);

    // Reader shows the Kannada body text and page label. Scene headings are
    // not rendered any more — the floating story title is the only heading.
    expect(find.textContaining('ಬಾಹುಬಲಿ'), findsWidgets);
    expect(
      find.text(
        'comic_page_progress'.trParams({'n': '1', 'total': '$_sceneCount'}),
      ),
      findsOneWidget,
    );
  });
}
