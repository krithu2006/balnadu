import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/liquid_mode_switch.dart';
import 'package:jain_stories_app/features/adventure/memory_garden_screen.dart';
import 'package:jain_stories_app/features/adventure/world.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/balnadu_wordmark.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/quiz_profile_changed.dart';

import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount, snap;
import '../color_theme_test.dart' show initialize;

const _review = bool.fromEnvironment('BALNADU_ADVENTURE_REVIEW');

Future<void> waitImages(WidgetTester tester) async {
  for (var i = 0; i < 180; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    final images = tester.widgetList<RawImage>(find.byType(RawImage));
    if (images.isNotEmpty && images.every((img) => img.image != null)) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 220));
  if (const bool.fromEnvironment('PHASE_09C_CAPTURE')) {
    final raw = tester.widgetList<RawImage>(find.byType(RawImage));
    expect(
      raw.where((image) => image.image == null),
      isEmpty,
      reason: 'Incomplete image decode',
    );
  }
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 65));
  }
}

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    // A pending decode belongs to the test binding that scheduled it.
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });

  for (final width in [320, 360, 390, 430, 600, 768, 820, 1024]) {
    testWidgets('Responsive exploration $width', (tester) async {
      await initialize();
      final boundary = GlobalKey();
      final height = width < 500 ? width * 2 : (width * 1.34).round();
      await mount(
        tester,
        boundary,
        HomeScreen(),
        width: width,
        reduced: true,
        peacock: width.isEven && width != 390,
        dark: width == 768 || width == 430,
      );
      tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
      await tester.pumpAndSettle();
      await waitImages(tester);
      await tester.tap(find.byKey(const ValueKey('mode_play')));
      await waitImages(tester);
      Future<void> orientations(String name) async {
        for (final size in [
          Size(width.toDouble(), height.toDouble()),
          Size(height.toDouble(), width.toDouble()),
        ]) {
          tester.view.physicalSize = size;
          await tester.pump();
          await waitImages(tester);
          expect(tester.takeException(), isNull);
          if (name == 'world') {
            for (final target in [
              find.byType(BalnaduWordmark),
              find.byKey(const ValueKey('landscape')),
            ]) {
              final image = tester.widget<RawImage>(
                find.descendant(of: target, matching: find.byType(RawImage)),
              );
              expect(image.image, isNotNull);
            }
          }
          await snap(
            tester,
            boundary,
            'sizes/$name-${size.width.toInt()}x${size.height.toInt()}',
          );
        }
      }

      await orientations('world');
      final scroll = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('world_scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      scroll.jumpTo(scroll.maxScrollExtent * .55);
      await tester.pump();
      await snap(tester, boundary, 'sizes/explore-$width');
      final memory = find.byKey(const ValueKey('landmark_memory'));
      // Center the landmark between the floating header and navigation.
      await Scrollable.ensureVisible(tester.element(memory), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(memory);
      await tester.pumpAndSettle();
      await orientations('garden');
      await tester.tap(find.byKey(const ValueKey('memory_story_bahubali')));
      await tester.pumpAndSettle();
      await orientations('cards');
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);
    }, skip: !_review || !const bool.fromEnvironment('PHASE_09C_CAPTURE'));
  }
  testWidgets(
    'Phase 10B Adventure World light mode, destination preview, Memory Garden flow and return scroll preservation',
    (tester) async {
      await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('chanakya_muni', 3);
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        HomeScreen(),
        language: 'en',
        width: 390,
        dark: false,
      );
      await waitImages(tester);
      await _pumpFrames(tester);

      // Verify original Read shell & nav cluster untouched.
      expect(find.byType(BalnaduWordmark), findsOneWidget);
      expect(find.byType(GlassNavCluster), findsOneWidget);
      await snap(tester, boundary, '10b/01-en-light-read');

      // Switch to Play mode.
      await tester.tap(find.byKey(const ValueKey('mode_play')));
      await waitImages(tester);
      await _pumpFrames(tester, 10);
      expect(find.byType(AdventureWorld), findsOneWidget);
      expect(find.byKey(const ValueKey('landscape')), findsOneWidget);
      await snap(tester, boundary, '10b/02-en-light-play-top');

      // Scroll down to inspect Ahimsa Garden clearance above GlassNavCluster.
      final worldScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('world_scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final maxScroll = worldScroll.position.maxScrollExtent;
      worldScroll.position.jumpTo(maxScroll);
      await _pumpFrames(tester, 6);
      final compassionBox = tester.getRect(
        find.byKey(const ValueKey('label_compassion')),
      );
      final navBox = tester.getRect(
        find.byKey(const ValueKey('nav_home_profile_glass')),
      );
      expect(compassionBox.bottom, lessThan(navBox.top));
      await snap(tester, boundary, '10b/03-en-light-play-lower');

      // Scroll to mid-upper position (42px) and tap Heritage Hills landmark directly.
      const savedOffset = 42.0;
      worldScroll.position.jumpTo(savedOffset);
      await _pumpFrames(tester, 6);
      await tester.tap(find.byKey(const ValueKey('landmark_heritage')));
      await _pumpFrames(tester, 8);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.byKey(const ValueKey('destination_preview_dialog')),
        findsOneWidget,
      );
      expect(find.text('Heritage Hills'), findsWidgets);
      await snap(tester, boundary, '10b/04-en-light-preview-dialog');
      await tester.tap(find.byKey(const ValueKey('preview_dialog_close')));
      await _pumpFrames(tester, 8);

      // Enter Memory Garden via its illustrated landmark.
      await tester.tap(find.byKey(const ValueKey('landmark_memory')));
      await _pumpFrames(tester, 14);
      await waitImages(tester);
      expect(find.byType(MemoryGardenScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('memory_story_bahubali')),
        findsOneWidget,
      );
      await snap(tester, boundary, '10b/05-en-light-memory-entrance');
      final back = find.byKey(const ValueKey('memory_garden_back'));
      final fixed = tester.getRect(back);
      final list = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('memory_challenge_list')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(list.maxScrollExtent, greaterThan(150));
      for (var i = 0; i <= 12; i++) {
        list.jumpTo(i * 14.0);
        await tester.pump(const Duration(milliseconds: 32));
        expect(tester.getRect(back), fixed);
        await snap(tester, boundary, 'glass/${i.toString().padLeft(2, '0')}');
      }
      list.jumpTo(0);
      await tester.pump();

      // Select Bahubali challenge.
      await tester.tap(find.byKey(const ValueKey('memory_story_bahubali')));
      await waitImages(tester);
      await _pumpFrames(tester, 8);
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);
      await snap(tester, boundary, '10b/06-en-light-memory-preview');

      // Hide and shuffle, and verify tapping during shuffle is safely ignored.
      await tester.tap(find.byKey(const ValueKey('memory_shuffle')));
      await tester.pump();
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 45));
        await snap(tester, boundary, '10b/move-$i');
      }
      await tester.tap(
        find.byKey(const ValueKey('memory_card_0')),
        warnIfMissed: false,
      );
      await _pumpFrames(tester, 15);
      await waitImages(tester);
      expect(
        tester
            .widget<Semantics>(find.byKey(const ValueKey('memory_card_0')))
            .properties
            .label,
        contains('Face down'),
      );
      await snap(tester, boundary, '10b/07-en-light-memory-shuffled');

      // Reveal clues so deterministic matching can solve all 3 pairs.
      await tester.tap(find.text('Play with picture clues'));
      await _pumpFrames(tester, 4);

      String cardScene(int i) {
        final sem = tester
            .widget<Semantics>(find.byKey(ValueKey('memory_card_$i')))
            .properties
            .label!;
        return sem.split('. ')[1];
      }

      // First try an intentional mismatch.
      final firstScene = cardScene(0);
      final wrongIdx = List.generate(
        6,
        (i) => i,
      ).firstWhere((i) => cardScene(i) != firstScene);
      await tester.tap(find.byKey(const ValueKey('memory_card_0')));
      await _pumpFrames(tester, 4);
      await tester.tap(find.byKey(ValueKey('memory_card_$wrongIdx')));
      await _pumpFrames(tester, 6);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 850)),
      );
      await _pumpFrames(tester, 8);

      // Solve all 3 pairs.
      final scenes = List.generate(6, cardScene);
      final solvedNames = <String>{};
      var capturedPair = false;
      for (final scene in scenes) {
        if (!solvedNames.add(scene)) continue;
        for (var i = 0; i < 6; i++) {
          if (scenes[i] == scene) {
            await tester.tap(find.byKey(ValueKey('memory_card_$i')));
            await _pumpFrames(tester, 6);
          }
        }
        if (!capturedPair) {
          capturedPair = true;
          await waitImages(tester);
          await snap(tester, boundary, '10b/08-en-light-memory-pair-found');
        }
      }

      await _pumpFrames(tester, 14);
      expect(
        find.byKey(const ValueKey('learning_game_complete')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('memory_play_again')), findsOneWidget);
      expect(find.byKey(const ValueKey('memory_return_world')), findsOneWidget);
      expect(progress.totalPoints, 0);
      await snap(tester, boundary, '10b/09-en-light-memory-celebration');

      // Play Again resets cleanly to preview mode.
      await tester.tap(find.byKey(const ValueKey('memory_play_again')));
      await _pumpFrames(tester, 8);
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);

      // Return to Adventure World and verify exact scroll position preserved.
      await tester.tap(find.byKey(const ValueKey('memory_garden_back')));
      await _pumpFrames(tester, 14);
      expect(find.byType(MemoryGardenScreen), findsNothing);
      expect(find.byType(AdventureWorld), findsOneWidget);
      expect(worldScroll.position.pixels, savedOffset);
      await snap(tester, boundary, '10b/10-en-light-returned-world');
    },
    skip: !_review,
  );

  testWidgets('Phase 10B Dark mode Adventure World and Memory Garden', (
    tester,
  ) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      HomeScreen(),
      language: 'en',
      width: 375,
      dark: true,
    );
    await waitImages(tester);
    await tester.tap(find.byKey(const ValueKey('mode_play')));
    await waitImages(tester);
    await _pumpFrames(tester, 10);
    await snap(tester, boundary, '10b/11-en-dark-play');

    final memoryTile = find.byKey(const ValueKey('landmark_memory'));
    await tester.ensureVisible(memoryTile);
    await _pumpFrames(tester, 4);
    await tester.tap(memoryTile);
    await _pumpFrames(tester, 14);
    await waitImages(tester);
    await snap(tester, boundary, '10b/12-en-dark-memory-entrance');

    await tester.tap(find.byKey(const ValueKey('memory_story_bahubali')));
    await waitImages(tester);
    await _pumpFrames(tester, 8);
    await snap(tester, boundary, '10b/13-en-dark-memory-preview');
  }, skip: !_review);

  testWidgets('Phase 10B Kannada large-text & reduced-motion accessibility', (
    tester,
  ) async {
    await initialize();
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      HomeScreen(),
      language: 'kn',
      width: 320,
      scale: 2.3,
      reduced: true,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mode_play')));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(7));
    await waitImages(tester);
    await snap(tester, boundary, '10b/14-kn-large-list');

    final memoryTile = find.byKey(const ValueKey('memory'));
    await tester.ensureVisible(memoryTile);
    await tester.pumpAndSettle();
    await tester.tap(memoryTile);
    await waitImages(tester);
    await tester.pumpAndSettle();
    expect(find.byType(MemoryGardenScreen), findsOneWidget);
    await snap(tester, boundary, '10b/15-kn-large-memory');
  }, skip: !_review);

  testWidgets(
    'Phase 10B Hindi 1.3x narrow stage & LiquidGlassModeSwitch light/dark',
    (tester) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        HomeScreen(),
        language: 'hi',
        width: 390,
        dark: true,
        scale: 1.3,
        reduced: true,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mode_play')));
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(7));
      await waitImages(tester);
      await snap(tester, boundary, '10b/16-hi-dark-list');

      // Verify 1.3x text scale Memory Garden fits without overflow.
      await mount(
        tester,
        boundary,
        const MemoryGardenScreen(initialStoryId: 'bahubali'),
        language: 'hi',
        width: 320,
        scale: 1.3,
        reduced: true,
      );
      await waitImages(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Render and verify LiquidGlassModeSwitch prototype in light and dark mode.
      for (final dark in [false, true]) {
        var isPlay = false;
        final switchBoundary = GlobalKey();
        await mount(
          tester,
          switchBoundary,
          Scaffold(
            backgroundColor: AppColors.cream,
            body: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/adventure/world/tallSun.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
                ColoredBox(
                  color: AppColors.cream.withValues(alpha: dark ? 0.56 : 0.42),
                ),
                Center(
                  child: StatefulBuilder(
                    builder: (context, setLocal) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: LiquidGlassModeSwitch(
                        isPlay: isPlay,
                        onChanged: (v) => setLocal(() => isPlay = v),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          language: 'en',
          width: 390,
          dark: dark,
          reduced: true,
        );
        await waitImages(tester);
        await tester.pumpAndSettle();
        if (!dark) {
          await snap(tester, switchBoundary, '10b/17-liquid-switch-read');
        }
        await tester.tap(find.byKey(const ValueKey('mode_play')));
        await tester.pumpAndSettle();
        expect(isPlay, isTrue);
        await snap(
          tester,
          switchBoundary,
          dark ? '10b/19-liquid-switch-dark' : '10b/18-liquid-switch-play',
        );
      }
    },
    skip: !_review,
  );

  testWidgets(
    'Phase 10B Memory Garden enforces quiet hours, daily limit, and profile switch guard',
    (tester) async {
      await initialize();
      await mount(
        tester,
        GlobalKey(),
        const MemoryGardenScreen(initialStoryId: 'bahubali'),
        reduced: true,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);

      final parent = Get.find<ParentService>();
      parent.quietHoursActive.value = true;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsNothing);

      parent.quietHoursActive.value = false;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);

      parent.dailyLimitEnforced.value = true;
      parent.dailyLimitMinutes.value = 1;
      Get.find<ProgressService>().addReadingTime(const Duration(seconds: 120));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsNothing);

      parent.dailyLimitEnforced.value = false;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('memory_shuffle')), findsOneWidget);

      await Get.find<ProfileService>().createProfile(
        name: 'Sibling',
        avatarId: 'cat',
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuizProfileChanged), findsOneWidget);
    },
    skip: !_review,
  );
  for (final size in [const Size(320, 640), const Size(1024, 768)]) {
    testWidgets('All painted landmarks and nine garden challenges $size', (
      tester,
    ) async {
      await initialize();
      final boundary = GlobalKey();
      await mount(
        tester,
        boundary,
        HomeScreen(),
        width: size.width.toInt(),
        reduced: true,
      );
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mode_play')));
      await tester.pumpAndSettle();
      await waitImages(tester);
      for (final place in [
        ...Place.values.where((p) => !p.isPlayablePilot),
        Place.memory,
      ]) {
        final landmark = find.byKey(ValueKey('landmark_${place.name}'));
        await Scrollable.ensureVisible(tester.element(landmark), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(landmark);
        await tester.pumpAndSettle();
        if (place.isPlayablePilot) {
          expect(find.byType(MemoryGardenScreen), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is InkWell &&
                  w.key is ValueKey<String> &&
                  (w.key as ValueKey<String>).value.startsWith('memory_story_'),
            ),
            findsNWidgets(9),
          );
        } else {
          expect(
            find.byKey(const ValueKey('destination_preview_dialog')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const ValueKey('preview_dialog_close')));
          await tester.pumpAndSettle();
        }
      }
    }, skip: !_review);
  }
}
