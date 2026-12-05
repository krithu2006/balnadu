import '../models/interactive_quiz.dart';
import '../data/interactive_quiz_repository.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/parent_service.dart';
import '../widgets/reading_access_gate.dart';

import '../theme/app_theme.dart';
import '../services/profile_service.dart';
import '../widgets/achievement_reveal.dart';
import 'quiz_screen.dart';

/// Short "Quiz Time!" beat shown between the Story Reader and the Quiz —
/// auto-advances, or tap anywhere to skip ahead.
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

  @override
  void initState() {
    super.initState();
    _profileId = Get.find<ProfileService>().activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
    _timer = Timer(const Duration(milliseconds: 1800), _proceed);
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
}
