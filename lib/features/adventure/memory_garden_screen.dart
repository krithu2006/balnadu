import 'memory_round.dart';
import '../../widgets/floating_page_header.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../data/sample_stories.dart';
import '../../models/story.dart';
import '../../services/language_service.dart';
import '../../services/parent_service.dart';
import '../../services/profile_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass.dart';
import '../../widgets/quiet_hours_blocker.dart';
import '../../widgets/quiz_journey.dart';
import '../../widgets/quiz_profile_changed.dart';
import '../../widgets/reading_access_gate.dart';
import '../../widgets/spring_press_feedback.dart';
import '../../widgets/story_image.dart';
import 'access.dart';

/// Dedicated Phase 10B Memory Garden destination pilot.
///
/// Reuses approved memory story banks from `learning_games.dart` and preserves
/// profile ownership, quiet hours, daily reading limits, and zero fake rewards.
class MemoryGardenScreen extends StatefulWidget {
  const MemoryGardenScreen({super.key, this.initialStoryId});

  final String? initialStoryId;

  @override
  State<MemoryGardenScreen> createState() => _MemoryGardenScreenState();
}

class _MemoryGardenScreenState extends State<MemoryGardenScreen> {
  final profiles = Get.find<ProfileService>();
  late final String owner;
  late final bool Function()? scope;
  String? activeStoryId;

  @override
  void initState() {
    super.initState();
    owner = profiles.activeProfileId.value;
    scope = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
    activeStoryId = widget.initialStoryId;
  }

  List<Story> get _memoryStories => [
    for (final story in allStories())
      if ((learningGameContentForStory(story.id)?.memory ?? const [])
          .isNotEmpty)
        story,
  ];

  bool _reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (Get.isRegistered<LanguageService>()) {
        Get.find<LanguageService>().currentLocale.value;
      }
      if (profiles.activeProfileId.value != owner || scope?.call() == false) {
        return const QuizProfileChanged();
      }
      if (!adventureReview) {
        return Scaffold(
          backgroundColor: AppColors.cream,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('iq_unavailable'.tr, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Text(
                        gameCopy((
                          'Back to Adventure World',
                          'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                          'रोमांच की दुनिया में वापस जाएँ',
                        )),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      if (quietHoursBlockReading) {
        return const Scaffold(body: Stack(children: [QuietHoursBlocker()]));
      }
      if (reachedDailyReadingLimit) {
        return Scaffold(
          backgroundColor: AppColors.cream,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: GlassSurface(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.hourglass_bottom_rounded,
                        size: 34,
                        color: AppColors.saffronText,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'reading_limit_reached_title'.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'reading_limit_reached_message'.tr,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: Text(
                          gameCopy((
                            'Back to Adventure World',
                            'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                            'रोमांच की दुनिया में वापस जाएँ',
                          )),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }

      final dark = Theme.of(context).brightness == Brightness.dark;
      final reduced = _reduced(context);
      final stories = _memoryStories;
      final selectedStory = activeStoryId == null
          ? null
          : stories.firstWhereOrNull((s) => s.id == activeStoryId);
      final bank = selectedStory == null
          ? null
          : learningGamesForStory(selectedStory.id);
      final bgCacheWidth =
          (MediaQuery.sizeOf(context).longestSide *
                  MediaQuery.devicePixelRatioOf(context))
              .ceil()
              .clamp(1, 1254);

      return Scaffold(
        backgroundColor: AppColors.cream,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed hand-painted pavilion scenery.
            Image.asset(
              'assets/adventure/world/garden${dark ? 'Moon' : 'Sun'}.webp',
              key: const ValueKey('memory_garden_backdrop'),
              fit: BoxFit.cover,
              cacheWidth: bgCacheWidth,
              excludeFromSemantics: true,
            ),
            // Gentle garden petals floating in the background.
            Positioned.fill(
              child: _GardenAmbientPetals(reducedMotion: reduced, isDark: dark),
            ),
            // Foreground interactive pavilion content.
            SafeArea(
              child: FloatingPageOverlay(
                protectScrollUnder: false,
                header: _MemoryGardenHeader(
                  selectedStory: selectedStory,
                  onBack: () {
                    requestAcceptedLightHaptic();
                    Navigator.of(context).pop();
                  },
                  onSwitchStory: selectedStory == null
                      ? null
                      : () {
                          requestAcceptedLightHaptic();
                          setState(() => activeStoryId = null);
                        },
                ),
                child: AnimatedSwitcher(
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: selectedStory != null && bank != null
                      ? _MemoryGardenStage(
                          key: ValueKey('garden_play_${selectedStory.id}'),
                          story: selectedStory,
                          images: bank.memory,
                          onReturnToWorld: () => Navigator.of(context).pop(),
                          onChooseAnotherStory: () =>
                              setState(() => activeStoryId = null),
                        )
                      : _ChallengeSelector(
                          key: const ValueKey('garden_selector'),
                          stories: stories,
                          onSelect: (story) {
                            requestAcceptedLightHaptic();
                            setState(() => activeStoryId = story.id);
                          },
                        ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

double _inset(BuildContext context) =>
    34 + MediaQuery.textScalerOf(context).scale(18) * 2.7;

class _MemoryGardenHeader extends StatelessWidget {
  const _MemoryGardenHeader({
    required this.selectedStory,
    required this.onBack,
    required this.onSwitchStory,
  });

  final Story? selectedStory;
  final VoidCallback onBack;
  final VoidCallback? onSwitchStory;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Row(
          children: [
            GlassSurface.chrome(
              borderRadius: BorderRadius.circular(24),
              fill: (dark ? AppColors.creamCard : Colors.white).withValues(
                alpha: dark ? 0.46 : 0.54,
              ),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.48)),
              boxShadow: const [],
              child: IconButton(
                key: const ValueKey('memory_garden_back'),
                tooltip: gameCopy((
                  'Back to Adventure World',
                  'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                  'रोमांच की दुनिया में वापस जाएँ',
                )),
                onPressed: onBack,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: Icon(Icons.arrow_back_rounded, color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassSurface.chrome(
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                fill: (dark ? AppColors.creamCard : Colors.white).withValues(
                  alpha: dark ? 0.46 : 0.54,
                ),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.42),
                ),
                boxShadow: const [],
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_florist_rounded,
                      size: 18,
                      color: AppColors.saffronText,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        gameCopy((
                          'Memory Garden',
                          'ನೆನಪಿನ ತೋಟ',
                          'यादों का बाग़',
                        )),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppFonts.display(
                          Get.locale,
                          base: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (onSwitchStory != null) ...[
              const SizedBox(width: 10),
              GlassSurface.chrome(
                borderRadius: BorderRadius.circular(24),
                fill: (dark ? AppColors.creamCard : Colors.white).withValues(
                  alpha: dark ? 0.46 : 0.54,
                ),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.48),
                ),
                boxShadow: const [],
                child: IconButton(
                  key: const ValueKey('memory_garden_story_picker'),
                  tooltip: gameCopy((
                    'Choose story',
                    'ಕಥೆ ಆರಿಸಿ',
                    'कहानी चुनें',
                  )),
                  onPressed: onSwitchStory,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  icon: Icon(Icons.auto_stories_rounded, color: AppColors.ink),
                ),
              ),
            ] else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}

class _ChallengeSelector extends StatelessWidget {
  const _ChallengeSelector({
    super.key,
    required this.stories,
    required this.onSelect,
  });

  final List<Story> stories;
  final ValueChanged<Story> onSelect;

  int _pairCount(Story story) =>
      learningGameContentForStory(story.id)?.memory.length ?? 0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (stories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassSurface(
            padding: const EdgeInsets.all(20),
            child: Text('iq_unavailable'.tr, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final featured =
        stories.firstWhereOrNull((s) => s.id == 'bahubali') ?? stories.first;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final choices = [featured, ...stories.where((s) => s != featured)];
    return ListView(
      key: const ValueKey('memory_challenge_list'),
      padding: EdgeInsets.fromLTRB(18, _inset(context), 18, 32),
      children: [
        Center(
          child: GlassSurface.chrome(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(
              gameCopy((
                'Choose a story to match pictures',
                'ಚಿತ್ರಗಳನ್ನು ಜೋಡಿಸಲು ಕಥೆ ಆರಿಸಿ',
                'चित्र मिलाने के लिए कहानी चुनें',
              )),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, box) {
            const gap = 14.0;
            final columns = (box.maxWidth / (144 * scale)).floor().clamp(
              scale > 1.35 ? 1 : 2,
              MediaQuery.orientationOf(context) == Orientation.portrait ? 3 : 5,
            );
            final width = (box.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: 20,
              children: [
                for (final story in choices)
                  SizedBox(
                    width: width,
                    child: SpringPressFeedback(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: ValueKey('memory_story_${story.id}'),
                          onTap: () => onSelect(story),
                          child: GlassSurface(
                            borderRadius: BorderRadius.circular(24),
                            padding: const EdgeInsets.all(8),
                            fill: (dark ? AppColors.creamCard : Colors.white)
                                .withValues(alpha: .84),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: width * .92,
                                  child: StoryImage(
                                    imagePath: story.coverImagePath,
                                    fit: BoxFit.contain,
                                    cacheWidth: 480,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  story.displayTitle,
                                  textAlign: TextAlign.center,
                                  style: AppFonts.display(
                                    Get.locale,
                                    base: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: AppColors.saffronText,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      gameCopy((
                                        '${_pairCount(story)} pairs',
                                        '${_pairCount(story)} ಜೋಡಿ',
                                        '${_pairCount(story)} जोड़ियाँ',
                                      )),
                                      style: TextStyle(color: AppColors.ink),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MemoryGardenStage extends StatefulWidget {
  const _MemoryGardenStage({
    super.key,
    required this.story,
    required this.images,
    required this.onReturnToWorld,
    required this.onChooseAnotherStory,
  });

  final Story story;
  final List<MemoryArtwork> images;
  final VoidCallback onReturnToWorld;
  final VoidCallback onChooseAnotherStory;

  @override
  State<_MemoryGardenStage> createState() => _MemoryGardenStageState();
}

class _MemoryGardenStageState extends State<_MemoryGardenStage>
    with SingleTickerProviderStateMixin, MemoryRound<_MemoryGardenStage> {
  @override
  int get pairs => widget.images.length;
  @override
  void completionChanged(bool value) {}
  String? _precachedStoryId;
  bool _reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precachedStoryId == widget.story.id) return;
    _precachedStoryId = widget.story.id;
    precacheImage(
      ResizeImage(
        const AssetImage('assets/adventure/world/memory_card_back.jpg'),
        width: 480,
      ),
      context,
    );
    for (final item in widget.images) {
      precacheImage(
        ResizeImage(StoryImage.providerFor(item.path), width: 480),
        context,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = _reduced(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final landscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    final columns =
        (landscape ||
                (MediaQuery.sizeOf(context).width >= 560 &&
                    MediaQuery.sizeOf(context).height < 940)) &&
            scale < 1.35
        ? 3
        : 2;
    final rows = (deck.length / columns).ceil();

    final banner = GlassSurface(
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 4),
      fill: (dark ? AppColors.creamCard : Colors.white).withValues(
        alpha: dark ? 0.76 : 0.82,
      ),
      border: Border.all(color: AppColors.gold.withValues(alpha: 0.42)),
      boxShadow: const [],
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.story.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _LotusPairProgress(
                matched: solved.length,
                total: widget.images.length,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            preview
                ? gameCopy((
                    'Look closely at the pictures. Hide & shuffle when ready.',
                    'ಚಿತ್ರಗಳನ್ನು ಗಮನಿಸಿ. ಸಿದ್ಧವಾದಾಗ ಮರೆಮಾಡಿ ಬೆರೆಸಿ.',
                    'चित्र ध्यान से देखो। तैयार होने पर ढककर मिलाओ।',
                  ))
                : gameCopy((
                    'Turn two cards to match the story scenes.',
                    'ಕಥೆಯ ದೃಶ್ಯಗಳನ್ನು ಹೊಂದಿಸಲು ಎರಡು ಕಾರ್ಡ್ ತಿರುಗಿಸಿ.',
                    'कहानी के दृश्य मिलाने के लिए दो कार्ड पलटो।',
                  )),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            onPressed: () => setState(() => verbal = !verbal),
            icon: Icon(
              verbal ? Icons.visibility_off_outlined : Icons.short_text_rounded,
              size: 18,
            ),
            label: Text(
              verbal
                  ? gameCopy((
                      'Hide picture clues',
                      'ಚಿತ್ರದ ಸುಳಿವುಗಳನ್ನು ಮರೆಮಾಡಿ',
                      'चित्र के संकेत छिपाओ',
                    ))
                  : gameCopy((
                      'Play with picture clues',
                      'ಚಿತ್ರದ ಸುಳಿವುಗಳೊಂದಿಗೆ ಆಡಿ',
                      'चित्र के संकेतों के साथ खेलो',
                    )),
            ),
          ),
        ],
      ),
    );

    final bottomAction = preview
        ? Center(
            child: FilledButton.icon(
              key: const ValueKey('memory_shuffle'),
              onPressed: start,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 13,
                ),
              ),
              icon: const Icon(Icons.shuffle_rounded),
              label: Text(
                gameCopy((
                  'Hide and shuffle',
                  'ಮರೆಮಾಡಿ ಬೆರೆಸಿ',
                  'ढको और मिलाओ',
                )),
              ),
            ),
          )
        : Semantics(
            liveRegion: true,
            child: Center(
              child: GlassSurface(
                borderRadius: BorderRadius.circular(20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                fill: (dark ? AppColors.creamCard : Colors.white).withValues(
                  alpha: dark ? 0.76 : 0.82,
                ),
                boxShadow: const [],
                child: Text(
                  gameCopy((
                    '${solved.length} of ${widget.images.length} pairs found',
                    '${widget.images.length} ಜೋಡಿಗಳಲ್ಲಿ ${solved.length} ಸಿಕ್ಕಿವೆ',
                    '${widget.images.length} में से ${solved.length} जोड़ियाँ मिलीं',
                  )),
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          );

    return Stack(
      children: [
        ExcludeFocus(
          excluding: complete,
          child: ExcludeSemantics(
            excluding: complete,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: LayoutBuilder(
                  builder: (context, viewport) {
                    final fitsViewport =
                        scale < 1.35 && viewport.maxHeight >= 600;
                    const gap = 10.0;

                    if (landscape &&
                        viewport.maxHeight < 600 &&
                        scale < 1.35 &&
                        viewport.maxWidth >= 520) {
                      final room = viewport.maxHeight - _inset(context) - 12;
                      final rail = (viewport.maxWidth * .34).clamp(
                        180.0,
                        310.0,
                      );
                      final height = ((room - gap * (rows - 1)) / rows).clamp(
                        64.0,
                        210.0,
                      );
                      final width = math.min(
                        height * 1.45,
                        (viewport.maxWidth - rail - 60) / columns,
                      );
                      return Row(
                        children: [
                          SizedBox(
                            width: rail,
                            child: SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(
                                10,
                                _inset(context),
                                0,
                                12,
                              ),
                              child: Column(
                                children: [
                                  banner,
                                  const SizedBox(height: 8),
                                  bottomAction,
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(top: _inset(context)),
                              child: Center(
                                child: cardGrid(
                                  columns,
                                  width,
                                  height,
                                  gap,
                                  (slot, kind) =>
                                      _memoryCard(slot, kind, height, reduced),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    if (fitsViewport) {
                      return SizedBox(
                        height: viewport.maxHeight,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            _inset(context),
                            16,
                            14,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              banner,
                              const SizedBox(height: 8),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, gridBox) {
                                    final maxGridWidth = gridBox.maxWidth.clamp(
                                      220.0,
                                      1048.0,
                                    );
                                    final widthByColumns =
                                        (maxGridWidth - (columns - 1) * gap) /
                                        columns;
                                    final maxRowHeight =
                                        ((gridBox.maxHeight -
                                                    (rows - 1) * gap) /
                                                rows)
                                            .clamp(84.0, 300.0);
                                    final idealHeight =
                                        widthByColumns *
                                        (landscape ? 0.90 : 1.04);
                                    final height = idealHeight.clamp(
                                      84.0,
                                      maxRowHeight,
                                    );
                                    final width = maxRowHeight < idealHeight
                                        ? (height * 1.42).clamp(
                                            60.0,
                                            widthByColumns,
                                          )
                                        : widthByColumns;
                                    return Center(
                                      child: cardGrid(
                                        columns,
                                        width,
                                        height,
                                        gap,
                                        (slot, kind) => _memoryCard(
                                          slot,
                                          kind,
                                          height,
                                          reduced,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              bottomAction,
                            ],
                          ),
                        ),
                      );
                    }

                    final maxGridWidth = (viewport.maxWidth - 32).clamp(
                      220.0,
                      1048.0,
                    );
                    final width =
                        (maxGridWidth - (columns - 1) * gap) / columns;
                    final height =
                        (width * (landscape ? 0.90 : 1.04)).clamp(
                          120.0,
                          220.0,
                        ) +
                        (verbal ? 28 * scale : 0);
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(16, _inset(context), 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          banner,
                          const SizedBox(height: 12),
                          Center(
                            child: cardGrid(
                              columns,
                              width,
                              height,
                              gap,
                              (slot, kind) =>
                                  _memoryCard(slot, kind, height, reduced),
                            ),
                          ),
                          const SizedBox(height: 14),
                          bottomAction,
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (complete)
          Positioned.fill(
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              child: _MemoryCelebrationOverlay(
                matchedPairs: widget.images.length,
                storyTitle: widget.story.displayTitle,
                reducedMotion: reduced,
                onPlayAgain: restart,
                onReturnToWorld: widget.onReturnToWorld,
                onChooseAnotherStory: widget.onChooseAnotherStory,
              ),
            ),
          ),
      ],
    );
  }

  Widget _memoryCard(int slot, int kind, double height, bool reduced) {
    final matched = solved.contains(kind);
    final isOpen = open.contains(slot);
    final shown = preview || matched || isOpen;
    final item = widget.images[kind];
    final name = gameCopy(item.description);
    final cardLabel = gameCopy((
      'Card ${slot + 1}',
      'ಕಾರ್ಡ್ ${slot + 1}',
      'कार्ड ${slot + 1}',
    ));
    final stateLabel = preview
        ? gameCopy(('Preview', 'ಮುನ್ನೋಟ', 'पूर्वावलोकन'))
        : matched
        ? gameCopy(('Matched', 'ಹೊಂದಿಕೆಯಾಗಿದೆ', 'जोड़ी मिली'))
        : isOpen
        ? gameCopy(('Open', 'ತೆರೆದಿದೆ', 'खुला है'))
        : gameCopy(('Face down', 'ಮುಚ್ಚಿದೆ', 'बंद है'));
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(18);
    final enabled =
        !preview && !shuffling && !matched && !isOpen && open.length < 2;

    return Semantics(
      key: ValueKey('memory_card_$slot'),
      label: shown || verbal
          ? '$cardLabel. $name. $stateLabel'
          : '$cardLabel. $stateLabel',
      button: true,
      enabled: enabled,
      selected: matched || isOpen,
      excludeSemantics: true,
      onTap: enabled ? () => turn(slot) : null,
      child: SpringPressFeedback.builder(
        enabled: enabled,
        builder: (context, states) => AnimatedContainer(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: matched
                  ? AppColors.gold
                  : isOpen
                  ? AppColors.saffronText
                  : AppColors.gold.withValues(alpha: 0.55),
              width: matched ? 2.4 : (isOpen ? 2.0 : 1.2),
            ),
            boxShadow: [
              BoxShadow(
                color: matched
                    ? AppColors.gold.withValues(alpha: 0.42)
                    : Colors.black.withValues(alpha: dark ? 0.34 : 0.16),
                blurRadius: matched ? 16 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              statesController: states,
              onTap: enabled ? () => turn(slot) : null,
              child: _TwoSidedFlipCard(
                hiding: shuffling,
                showFront: shown,
                reduced: reduced,
                front: Container(
                  color: dark
                      ? const Color(0xFF2D251E)
                      : const Color(0xFFFFF8EC),
                  padding: const EdgeInsets.all(4),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: _StorySceneArt(
                          path: item.path,
                          maxHeight: height - 10,
                        ),
                      ),
                      if (verbal)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (dark ? Colors.black : Colors.white)
                                  .withValues(alpha: 0.80),
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(13),
                              ),
                            ),
                            child: Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      if (matched)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4),
                              ],
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: AppColors.onGold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                back: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/adventure/world/memory_card_back.jpg',
                      fit: BoxFit.cover,
                      cacheWidth: 480,
                      excludeFromSemantics: true,
                    ),
                    if (verbal)
                      Center(
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (dark
                                        ? const Color(0xFF1F1915)
                                        : const Color(0xFFFFF8EB))
                                    .withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Text(
                            name,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StorySceneArt extends StatelessWidget {
  const _StorySceneArt({required this.path, required this.maxHeight});

  final String path;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return StoryImage(
      imagePath: path,
      fit: BoxFit.contain,
      borderRadius: BorderRadius.circular(13),
      cacheWidth: 480,
    );
  }
}

class _TwoSidedFlipCard extends StatelessWidget {
  final bool hiding;
  const _TwoSidedFlipCard({
    required this.hiding,
    required this.showFront,
    required this.reduced,
    required this.front,
    required this.back,
  });

  final bool showFront;
  final bool reduced;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: showFront ? 1.0 : 0.0),
      duration: reduced
          ? Duration.zero
          : Duration(milliseconds: hiding ? 120 : 200),
      curve: Curves.easeInOutCubic,
      builder: (context, value, _) {
        final angle = (1 - value) * math.pi;
        final isFrontVisible = value >= 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0016)
            ..rotateY(angle),
          child: IndexedStack(
            index: isFrontVisible ? 0 : 1,
            sizing: StackFit.expand,
            children: [
              front,
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(math.pi),
                child: back,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LotusPairProgress extends StatelessWidget {
  const _LotusPairProgress({required this.matched, required this.total});

  final int matched;
  final int total;

  @override
  Widget build(BuildContext context) {
    final label = gameCopy((
      '$matched of $total pairs found',
      '$total ಜೋಡಿಗಳಲ್ಲಿ $matched ಸಿಕ್ಕಿವೆ',
      '$total में से $matched जोड़ियाँ मिलीं',
    ));
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++) ...[
              Icon(
                i < matched ? Icons.spa_rounded : Icons.spa_outlined,
                size: 20,
                color: i < matched
                    ? AppColors.saffronText
                    : AppColors.inkSoft.withValues(alpha: 0.45),
              ),
              if (i < total - 1) const SizedBox(width: 4),
            ],
          ],
        ),
      ),
    );
  }
}

class _MemoryCelebrationOverlay extends StatefulWidget {
  const _MemoryCelebrationOverlay({
    required this.matchedPairs,
    required this.storyTitle,
    required this.reducedMotion,
    required this.onPlayAgain,
    required this.onReturnToWorld,
    required this.onChooseAnotherStory,
  });

  final int matchedPairs;
  final String storyTitle;
  final bool reducedMotion;
  final VoidCallback onPlayAgain;
  final VoidCallback onReturnToWorld;
  final VoidCallback onChooseAnotherStory;

  @override
  State<_MemoryCelebrationOverlay> createState() =>
      _MemoryCelebrationOverlayState();
}

class _MemoryCelebrationOverlayState extends State<_MemoryCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _petals = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    _syncPetals();
  }

  @override
  void didUpdateWidget(covariant _MemoryCelebrationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncPetals();
    }
  }

  void _syncPetals() {
    if (widget.reducedMotion) {
      _petals.stop();
      _petals.value = 1.0;
    } else if (!_petals.isCompleted) {
      _petals.forward();
    }
  }

  @override
  void dispose() {
    _petals.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: Colors.black.withValues(alpha: dark ? 0.56 : 0.36),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!widget.reducedMotion)
            RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CelebrationPetalShowerPainter(_petals),
                ),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -.55),
                      radius: .95,
                      colors: dark
                          ? const [Color(0xFA444030), Color(0xF519333B)]
                          : const [Color(0xFFFFEDB1), Color(0xFAF3FFF7)],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.gold, width: 1.6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: dark ? 0.48 : 0.24,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Gentle golden aura + reused BALNADU sculpted golden lotus medallion.
                        const SizedBox(
                          height: 158,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: QuizCelebration(perfect: true),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          key: const ValueKey('learning_game_complete'),
                          liveRegion: true,
                          child: Text(
                            gameCopy((
                              'Garden in full bloom!',
                              'ತೋಟವು ಅರಳಿದೆ!',
                              'बगीचा खिल उठा!',
                            )),
                            textAlign: TextAlign.center,
                            style: AppFonts.display(
                              Get.locale,
                              base: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.storyTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.saffronText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            gameCopy((
                              '${widget.matchedPairs} of ${widget.matchedPairs} pairs matched',
                              '${widget.matchedPairs} ರಲ್ಲಿ ${widget.matchedPairs} ಜೋಡಿಗಳು ಹೊಂದಿಕೊಂಡಿವೆ',
                              '${widget.matchedPairs} में से ${widget.matchedPairs} जोड़ियाँ मिल गईं',
                            )),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const ValueKey('memory_play_again'),
                            onPressed: widget.onPlayAgain,
                            icon: const Icon(Icons.replay_rounded),
                            label: Text(
                              gameCopy(('Play again', 'ಮತ್ತೆ ಆಡಿ', 'फिर खेलो')),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            key: const ValueKey('memory_return_world'),
                            onPressed: widget.onReturnToWorld,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.ink,
                              side: BorderSide(
                                color: AppColors.gold.withValues(alpha: 0.7),
                              ),
                            ),
                            icon: const Icon(Icons.explore_outlined),
                            label: Text(
                              gameCopy((
                                'Return to Adventure World',
                                'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                                'रोमांच की दुनिया में वापस जाएँ',
                              )),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          key: const ValueKey('memory_choose_story'),
                          onPressed: widget.onChooseAnotherStory,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.saffronText,
                          ),
                          child: Text(
                            gameCopy((
                              'Choose another story',
                              'ಬೇರೆ ಕಥೆ ಆರಿಸಿ',
                              'दूसरी कहानी चुनें',
                            )),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationPetalShowerPainter extends CustomPainter {
  _CelebrationPetalShowerPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = animation.value;
    if (progress <= 0 || progress >= 1) return;
    final fade = math.sin(progress * math.pi);
    for (var i = 0; i < 18; i++) {
      final seed = (i * 0.6180339887) % 1.0;
      final x = size.width * seed + math.sin(progress * 6 + i) * 24;
      final y =
          size.height * ((progress * (0.85 + (i % 3) * 0.12) + i * 0.04) % 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * math.pi * 2 + i);
      final petal = Path()
        ..moveTo(0, -6)
        ..quadraticBezierTo(5.5, 0, 0, 6)
        ..quadraticBezierTo(-5.5, 0, 0, -6);
      canvas.drawPath(
        petal,
        Paint()
          ..color =
              (i.isEven ? const Color(0xFFF48FB1) : const Color(0xFFFFD54F))
                  .withValues(alpha: 0.72 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CelebrationPetalShowerPainter oldDelegate) =>
      oldDelegate.animation != animation;
}

class _GardenAmbientPetals extends StatefulWidget {
  const _GardenAmbientPetals({
    required this.reducedMotion,
    required this.isDark,
  });

  final bool reducedMotion;
  final bool isDark;

  @override
  State<_GardenAmbientPetals> createState() => _GardenAmbientPetalsState();
}

class _GardenAmbientPetalsState extends State<_GardenAmbientPetals>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _GardenAmbientPetals oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) _sync();
  }

  void _sync() {
    final active =
        !widget.reducedMotion && TickerMode.valuesOf(context).enabled;
    if (active) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.3;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _GardenPetalPainter(
            animation: _controller,
            isDark: widget.isDark,
            reducedMotion: widget.reducedMotion,
          ),
        ),
      ),
    );
  }
}

class _GardenPetalPainter extends CustomPainter {
  _GardenPetalPainter({
    required this.animation,
    required this.isDark,
    required this.reducedMotion,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool isDark;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    const spots = [
      (0.14, 0.22),
      (0.84, 0.26),
      (0.22, 0.68),
      (0.78, 0.72),
      (0.50, 0.88),
    ];
    for (var i = 0; i < spots.length; i++) {
      final (sx, sy) = spots[i];
      final p = reducedMotion ? 0.0 : (t + i * 0.2) % 1.0;
      final dx = size.width * sx + math.sin(p * 2 * math.pi + i) * 18;
      final dy = size.height * sy + (reducedMotion ? 0 : (p - 0.5) * 32);
      final alpha = reducedMotion ? 0.45 : 0.25 + 0.5 * math.sin(p * math.pi);
      if (isDark) {
        canvas.drawCircle(
          Offset(dx, dy),
          8,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFD54F).withValues(alpha: 0.65 * alpha),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: Offset(dx, dy), radius: 8)),
        );
      } else {
        canvas.save();
        canvas.translate(dx, dy);
        canvas.rotate(p * math.pi + i);
        final petal = Path()
          ..moveTo(0, -4)
          ..quadraticBezierTo(4, 0, 0, 4)
          ..quadraticBezierTo(-4, 0, 0, -4);
        canvas.drawPath(
          petal,
          Paint()
            ..color = const Color(0xFFF8BBD0).withValues(alpha: 0.7 * alpha),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_GardenPetalPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.isDark != isDark ||
      oldDelegate.reducedMotion != reducedMotion;
}
