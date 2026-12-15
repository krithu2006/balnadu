import '../models/interactive_quiz.dart';
import '../data/interactive_quiz_repository.dart';
import '../data/learning_games.dart';
import '../data/retired_story_history.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../services/parent_service.dart';
import '../widgets/glass.dart';
import '../widgets/quiz_journey.dart';
import '../widgets/reading_access_gate.dart';

import '../theme/app_theme.dart';
import '../services/profile_service.dart';
import '../widgets/achievement_reveal.dart';
import 'learning_game_screen.dart';
import 'quiz_screen.dart';

/// The existing transition from a completed reading session to a quiz.
class QuizIntroScreen extends StatefulWidget {
  final String storyId;
  final QuizVariant variant;

  const QuizIntroScreen({
    super.key,
    this.storyId = 'bahubali',
    this.variant = QuizVariant.story,
  });

  @override
  State<QuizIntroScreen> createState() => _QuizIntroScreenState();
}

class _QuizIntroScreenState extends State<QuizIntroScreen> {
  Timer? _timer;
  bool _proceeded = false;
  late final String _profileId;
  late final bool Function()? _target;
  late final int _interactiveCount;

  @override
  void initState() {
    super.initState();
    _profileId = Get.find<ProfileService>().activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
    _interactiveCount = interactiveQuizForStory(
      widget.storyId,
      variant: widget.variant,
    ).length;
    if (isRetiredStory(widget.storyId) ||
        (_interactiveCount > 0 &&
            learningGamesForStory(widget.storyId) != null)) {
      return;
    }
    _timer = Timer(
      Duration(milliseconds: _interactiveCount == 0 ? 1800 : 5200),
      () {
        if (_interactiveCount > 0 &&
            (MediaQuery.disableAnimationsOf(context) ||
                MediaQuery.accessibleNavigationOf(context) ||
                MediaQuery.textScalerOf(context).scale(16) > 20)) {
          return;
        }
        _proceed();
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _proceed() {
    if (!mounted ||
        _proceeded ||
        quietHoursBlockReading ||
        ModalRoute.of(context)?.isCurrent != true ||
        _target?.call() == false ||
        Get.find<ProfileService>().activeProfileId.value != _profileId) {
      return;
    }
    _proceeded = true;
    _timer?.cancel();
    Get.off(
      () => QuizScreen(storyId: widget.storyId, variant: widget.variant),
      transition:
          MediaQuery.disableAnimationsOf(context) ||
              MediaQuery.accessibleNavigationOf(context)
          ? Transition.noTransition
          : Transition.zoom,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isRetiredStory(widget.storyId)) return const StoryUnavailableNotice();
    if (_interactiveCount > 0) return _journeyIntro(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.maroonSurface : AppColors.cream,
      body: DecoratedBox(
        decoration: isDark
            ? const BoxDecoration()
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.creamWarm,
                    AppColors.cream,
                    AppColors.creamTint,
                  ],
                ),
              ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _proceed,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AchievementReveal(
                  duration: const Duration(milliseconds: 360),
                  child: Icon(
                    Icons.emoji_objects_rounded,
                    size: 84,
                    color: AppColors.saffron,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  interactiveQuizForStory(widget.storyId).isEmpty
                      ? 'quiz_time_title'.tr
                      : 'iq_${widget.variant.name}'.tr,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: isDark ? Colors.white : AppColors.maroon,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'quiz_time_subtitle'.tr,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isDark ? Colors.white70 : AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'tap_to_continue'.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? Colors.white54 : AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _journeyIntro(BuildContext context) {
    final story = storyForId(widget.storyId);
    final theme = Theme.of(context);
    final virtue = virtueTags.firstWhereOrNull(
      (tag) => story.virtues.contains(tag.id),
    );
    return Scaffold(
      body: QuizJourneyBackdrop(
        stage: QuizStage.welcome,
        child: QuizJourneyFrame(
          title: 'iq_header'.tr,
          showLanguage: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: GlassSurface.chrome(
                  borderRadius: BorderRadius.circular(28),
                  fill: theme.colorScheme.surface.withValues(alpha: .67),
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuizArtwork(path: story.coverImagePath, maxHeight: 246),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _proceed,
                        child: Text(
                          'iq_${widget.variant.name}'.tr,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      Text(
                        story.title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'iq_journey_count'.trParams({
                          'count': '$_interactiveCount',
                        }),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text('iq_journey_invite'.tr, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final activity in [
                            (Icons.image_outlined, 'iq_activity_picture'),
                            (Icons.link_rounded, 'iq_activity_match'),
                            (Icons.auto_stories_outlined, 'iq_activity_order'),
                          ])
                            Chip(
                              avatar: Icon(activity.$1, size: 18),
                              label: Text(activity.$2.tr),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      if (virtue != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          virtue.labelKey.tr,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 15),
                      FilledButton(
                        key: const ValueKey('quiz_start'),
                        onPressed: _proceed,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text('iq_start'.tr),
                      ),
                      LearningGamesEntry(storyId: widget.storyId),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
