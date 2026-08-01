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
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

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

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => LanguageService().init());
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => ProgressService().init());
    await Get.putAsync(() => ParentService().init());
    await Get.putAsync(() => AudioPlayerService().init());
    Get.put(GlossaryService());
    Get.put(SearchTabController());
  });

  testWidgets(
      'reader flip advances one page at a time, and a perfect quiz reaches '
      '50/50 with 3 stars, then Back to Home shows it on the Profile tab',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Fixed pumps rather than pumpAndSettle: opening the reader can unlock a
    // time-of-day badge (Early Bird/Night Owl, depending on the real
    // wall-clock time this happens to run at), whose dialog runs looping
    // confetti that never settles.
    await tester.tap(find.text('Read'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _dismissAnyBadgeDialogs(tester);
    await tester.pumpAndSettle();
    expect(find.text('Page 1 / 5'), findsOneWidget);
    expect(find.text('Two Royal Brothers'), findsOneWidget);

    // Flip forward one page at a time (pages 1 -> 5), confirming exactly one
    // page advances per tap — this is the behavior the browser run seemed to
    // contradict, so it's the main thing this test pins down.
    for (var page = 2; page <= 5; page++) {
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Page $page / 5'), findsOneWidget,
          reason: 'expected exactly one page to advance per tap');
    }

    // Flip back one page, confirming backward flip also moves by exactly one.
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Page 4 / 5'), findsOneWidget);

    // Forward again to the last page, then trigger the Quiz transition.
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Page 5 / 5'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(QuizIntroScreen), findsOneWidget);

    await tester.tap(find.byType(QuizIntroScreen));
    await tester.pumpAndSettle();

    // Answer every question correctly and confirm the running score.
    const correctAnswers = [
      'Bharata and Bahubali',
      'By playing three peaceful, bloodless games',
      'He gently set him back on the ground',
      'He left his crown behind and went to the forest',
      'Shravanabelagola',
    ];
    // From here on, pump fixed durations rather than pumpAndSettle: the
    // auto-advance is a plain Future.delayed(1100ms) that pumpAndSettle won't
    // wait through, and the results screen runs looping confetti that never
    // settles at all.
    for (var i = 0; i < correctAnswers.length; i++) {
      expect(find.text('Score: ${i * 10}/50'), findsOneWidget);
      await tester.tap(find.text(correctAnswers[i]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Let the trophy and staggered star animations play out.
    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.text('50 / 50'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));

    // A perfect first-ever quiz unlocks First Story + Perfect Score together.
    await _dismissAnyBadgeDialogs(tester);

    await tester.tap(find.text('Back to Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The header, stats row, and 8-badge grid push Story History below the
    // fold in the test viewport — Flutter's ListView is lazy, so it isn't
    // even built until scrolled into view. Drag manually rather than
    // scrollUntilVisible: this screen has more than one Scrollable, which
    // scrollUntilVisible can't disambiguate on its own.
    for (var i = 0; i < 6; i++) {
      if (find.text('Score: 50/50').evaluate().isNotEmpty) break;
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pump();
    }
    expect(find.text('Score: 50/50'), findsOneWidget);
  });

  testWidgets('switching to Kannada translates the home screen and reader',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    Get.find<LanguageService>().setLanguage(LanguageService.kannada);
    await tester.pumpAndSettle();

    // Home strings switch to Kannada script.
    expect(find.text('ಥೀರ್ತು ಜೈನ ಕಥೆಗಳು'), findsOneWidget); // app title
    expect(find.text('ಇಂದಿನ ನೀತಿ'), findsOneWidget); // daily moral
    expect(find.text('ಮುಖಪುಟ'), findsOneWidget); // home tab

    await tester.tap(find.text('ಓದಿ')); // "Read"
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _dismissAnyBadgeDialogs(tester);
    await tester.pumpAndSettle();

    // Reader shows the Kannada scene title, body text and page label.
    expect(find.text('ಇಬ್ಬರು ರಾಜಕುಮಾರ ಸಹೋದರರು'), findsOneWidget);
    expect(find.textContaining('ಬಾಹುಬಲಿ'), findsWidgets);
    expect(find.text('ಪುಟ 1 / 5'), findsOneWidget);
  });
}
