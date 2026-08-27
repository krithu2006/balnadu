import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/main.dart';
import 'package:jain_stories_app/screens/quiz_intro_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/chapter_complete_toast.dart';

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

/// Opens the story from the Home tab and settles on the resume scene.
///
/// The story card sits low enough on Home that its button can start below the
/// fold in the test viewport, so scroll it into range before tapping.
Future<void> _openReader(WidgetTester tester, {Finder? button}) async {
  final target = button ?? find.text('read'.tr);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _dismissAnyBadgeDialogs(tester);
  await tester.pumpAndSettle();
}

/// Taps forward once. Nothing has to be dismissed any more — the turn always
/// goes through. Returns true when that turn crossed a chapter boundary, i.e.
/// when the completion toast is showing on the other side.
///
/// Pumps a fixed 400ms rather than settling: the toast holds itself on screen
/// for two seconds, so `pumpAndSettle` would either time out or skip past the
/// window this needs to observe.
Future<bool> _tapForward(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.chevron_right_rounded).hitTestable());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return _toastIsShowing();
}

/// The toast widget is always mounted; it announces a chapter only while it
/// has a title to show.
bool _toastIsShowing() {
  final toasts = find.byType(ChapterCompleteToast).evaluate();
  if (toasts.isEmpty) return false;
  return toasts.any(
    (e) => (e.widget as ChapterCompleteToast).chapterTitle != null,
  );
}

/// Waits out the toast's own two-second lifetime plus its fade.
Future<void> _letToastExpire(WidgetTester tester) async {
  await tester.pump(ChapterCompleteToast.visibleDuration);
  await tester.pump(const Duration(milliseconds: 400));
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
  });

  void useTallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('reader flip advances one page at a time within a chapter', (
    tester,
  ) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await _openReader(tester);
    expect(find.textContaining('Page 1 / 17'), findsOneWidget);
    expect(find.textContaining('Chapter 1 of 6'), findsOneWidget);
    expect(find.text('The Dance That Ended'), findsOneWidget);

    // Chapter 1 runs scenes 1-3, so pages 2 and 3 are plain turns.
    for (var page = 2; page <= 3; page++) {
      expect(
        await _tapForward(tester),
        isFalse,
        reason: 'no chapter card expected mid-chapter',
      );
      expect(
        find.textContaining('Page $page / 17'),
        findsOneWidget,
        reason: 'expected exactly one page to advance per tap',
      );
    }

    // Flip back one page, confirming backward flip also moves by exactly one.
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 / 17'), findsOneWidget);
  });

  testWidgets('a chapter boundary auto-advances and toasts, chapter 1 -> 2', (
    tester,
  ) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await _openReader(tester);
    // Scenes 1 -> 3 sit inside chapter 1, so no announcement yet.
    for (var i = 0; i < 2; i++) {
      expect(await _tapForward(tester), isFalse);
    }
    expect(find.textContaining('Page 3 / 17'), findsOneWidget);

    // The turn out of scene 3 crosses into chapter 2. The page advances on
    // its own — nothing to tap — and the toast names the chapter just
    // finished while the new one is already on screen.
    expect(await _tapForward(tester), isTrue);
    expect(find.text('Chapter Complete!'), findsOneWidget);
    expect(find.text('The Kingdom Divided'), findsOneWidget);
    expect(find.textContaining('Page 4 / 17'), findsOneWidget);
    expect(find.textContaining('Chapter 2 of 6'), findsOneWidget);
    expect(find.text('The Message to the Brothers'), findsOneWidget);

    // And it clears itself without any interaction.
    await _letToastExpire(tester);
    expect(_toastIsShowing(), isFalse);
    expect(find.textContaining('Page 4 / 17'), findsOneWidget);
  });

  testWidgets(
    'backing out mid-transition keeps progress, and resumes where it left off',
    (tester) async {
      useTallPhone(tester);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await _openReader(tester);
      for (var i = 0; i < 2; i++) {
        await _tapForward(tester);
      }
      // Cross into chapter 2, then leave via the back button while the
      // toast is still up — the exit path has to work during a transition,
      // not only once everything has settled.
      expect(await _tapForward(tester), isTrue);
      expect(find.textContaining('Page 4 / 17'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Back on Home, in the Continue Reading state, at the scene reached.
      expect(find.text('Continue Reading'), findsWidgets);
      expect(find.text('Scene 4 of 17'), findsOneWidget);

      // Reopening resumes at the start of chapter 2 rather than scene 1.
      await _openReader(tester, button: find.text('Continue Reading').last);
      expect(find.textContaining('Page 4 / 17'), findsOneWidget);
      expect(find.text('The Message to the Brothers'), findsOneWidget);
    },
  );

  testWidgets(
    'reading through all 17 scenes and answering every question reaches '
    '100/100 with 3 stars, then Back to Home shows it on the Profile tab',
    (tester) async {
      useTallPhone(tester);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await _openReader(tester);

      // Walk scenes 1 -> 17. Every turn goes straight through; five of them
      // cross a chapter boundary and raise the announcement toast.
      var chapterToasts = 0;
      for (var page = 2; page <= 17; page++) {
        if (await _tapForward(tester)) chapterToasts++;
        expect(find.textContaining('Page $page / 17'), findsOneWidget);
      }
      expect(chapterToasts, 5, reason: 'chapters 1-5 each end mid-story');
      expect(find.text("The Grandmother's Little Pot"), findsOneWidget);

      // The last scene of the last chapter goes straight to the final quiz
      // — no toast, no auto-continue into anything.
      await tester.tap(find.byIcon(Icons.auto_awesome_rounded).hitTestable());
      await tester.pumpAndSettle();
      expect(_toastIsShowing(), isFalse);

      expect(find.byType(QuizIntroScreen), findsOneWidget);
      await tester.tap(find.byType(QuizIntroScreen));
      await tester.pumpAndSettle();

      const correctAnswers = [
        'He saw a dancer suddenly die and realised life is short',
        'Ratna Chakra',
        'They gave up their kingdoms and became monks',
        'By three peaceful contests with no weapons',
        'Bharata sank into the water and lost',
        'He gently set him back down safely',
        'It circled him three times and stopped peacefully',
        'He should let go of his pride',
        'Twelve years',
        'A humble old woman poured her small pot with pure devotion',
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

      // Finishing the story clears the resume point, so the card offers a
      // fresh read again rather than a stale "Continue Reading".
      expect(find.text('Continue Reading'), findsNothing);

      await tester.tap(find.text('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The header, stats row, and 8-badge grid push Story History below the
      // fold in the test viewport — Flutter's ListView is lazy, so it isn't
      // even built until scrolled into view. Drag manually rather than
      // scrollUntilVisible: this screen has more than one Scrollable, which
      // scrollUntilVisible can't disambiguate on its own.
      for (var i = 0; i < 6; i++) {
        if (find.text('Score: 100/100').evaluate().isNotEmpty) break;
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pump();
      }
      expect(find.text('Score: 100/100'), findsOneWidget);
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

    // Home strings switch to Kannada script.
    expect(find.text('ಥೀರ್ತು ಜೈನ ಕಥೆಗಳು'), findsOneWidget); // app title
    expect(find.text('ಇಂದಿನ ನೀತಿ'), findsOneWidget); // daily moral
    expect(find.text('ಮುಖಪುಟ'), findsOneWidget); // home tab

    await _openReader(tester);

    // Reader shows the Kannada scene title, body text and page label.
    expect(find.text('ನಿಂತು ಹೋದ ನೃತ್ಯ'), findsOneWidget);
    expect(find.textContaining('ಬಾಹುಬಲಿ'), findsWidgets);
    expect(find.textContaining('ಪುಟ 1 / 17'), findsOneWidget);
  });

  testWidgets('the Chapter Complete toast is translated too', (tester) async {
    useTallPhone(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    Get.find<LanguageService>().setLanguage(LanguageService.hindi);
    await tester.pumpAndSettle();

    await _openReader(tester);
    for (var i = 0; i < 2; i++) {
      await _tapForward(tester);
    }
    expect(await _tapForward(tester), isTrue);

    expect(find.text('अध्याय पूरा हुआ!'), findsOneWidget);
    expect(find.text('बँटा हुआ राज्य'), findsOneWidget);
  });
}
