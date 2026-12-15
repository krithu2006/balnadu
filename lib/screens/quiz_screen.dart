import '../models/interactive_quiz.dart';
import 'interactive_quiz_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/badges.dart';
import '../data/sample_quiz.dart';
import '../data/sample_stories.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../utils/verified_haptic_operation.dart';
import '../widgets/achievement_reveal.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/quiz_profile_changed.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/spring_press_feedback.dart';
import 'home_screen.dart';
import 'story_detail_screen.dart';
import 'comic_reader_screen.dart';
import '../widgets/quiz_journey.dart';
import '../data/interactive_quiz_repository.dart';

const int pointsPerQuestion = 10;

class QuizController extends GetxController {
  final String storyId;

  final QuizVariant variant;
  QuizController(this.storyId, [this.variant = QuizVariant.story]);

  final ProgressService _progressService = Get.find<ProgressService>();
  final ProfileService _profiles = Get.find<ProfileService>();
  late final String _profileId;
  late final bool Function()? _target;
  bool get ownsRun =>
      _profiles.activeProfileId.value == _profileId &&
      (_target?.call() ?? true);
  Timer? _advance;

  String get historyKey => fiveQuizId(storyId, variant, classic: true);
  late final bool practice =
      phase09cQuizReview || !_progressService.canSaveQuiz(storyId, historyKey);
  final RxInt currentIndex = 0.obs;
  final RxInt score = 0.obs; // running points, not question count
  final RxnInt selectedIndex = RxnInt();
  final RxBool answered = false.obs;
  final RxBool finished = false.obs;

  VerifiedHapticOperation? _resultFeedback;
  bool Function()? _feedbackOwnerIsCurrent;
  bool Function()? _answerRouteIsActive;

  @override
  void onInit() {
    super.onInit();
    _profileId = _profiles.activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
  }

  /// Called by the actual answer control; binding itself is silent.
  void bindHapticOwner(BuildContext context) {
    final route = ModalRoute.of(context);
    _feedbackOwnerIsCurrent = () => context.mounted && route?.isCurrent == true;
    _answerRouteIsActive = () => context.mounted && route?.isActive == true;
  }

  void selectAnswer(int optionIndex, int correctIndex, int questionCount) {
    if (isClosed ||
        !ownsRun ||
        quietHoursBlockReading ||
        answered.value ||
        finished.value) {
      return;
    }
    final completionFeedback = currentIndex.value == questionCount - 1
        ? (_resultFeedback ??= VerifiedHapticOperation.capture(
            isCurrent: _feedbackOwnerIsCurrent ?? () => false,
          ))
        : null;
    selectedIndex.value = optionIndex;
    answered.value = true;
    if (optionIndex == correctIndex) score.value += pointsPerQuestion;

    _advance = Timer(const Duration(milliseconds: 1100), () {
      if (isClosed || !ownsRun || _answerRouteIsActive?.call() == false) {
        completionFeedback?.dispose();
        return;
      }
      if (quietHoursBlockReading) {
        if (optionIndex == correctIndex) score.value -= pointsPerQuestion;
        selectedIndex.value = null;
        answered.value = false;
        completionFeedback?.dispose();
        _resultFeedback = null;
        return;
      }
      if (currentIndex.value < questionCount - 1) {
        currentIndex.value++;
        selectedIndex.value = null;
        answered.value = false;
      } else {
        try {
          if (!practice) {
            _progressService.recordQuizResult(
              storyId: storyId,
              storyTitle: storyForId(storyId).title,
              score: score.value,
              total: questionCount * pointsPerQuestion,
              quizId: historyKey,
            );
          }
          finished.value = true;
          completionFeedback?.confirmation();
        } finally {
          completionFeedback?.dispose();
        }
      }
    });
  }

  void restart() {
    _advance?.cancel();
    _resultFeedback?.dispose();
    _resultFeedback = null;
    _feedbackOwnerIsCurrent = null;
    _answerRouteIsActive = null;
    currentIndex.value = 0;
    score.value = 0;
    selectedIndex.value = null;
    answered.value = false;
    finished.value = false;
  }

  @override
  void onClose() {
    _advance?.cancel();
    _resultFeedback?.dispose();
    _feedbackOwnerIsCurrent = null;
    super.onClose();
  }
}

class QuizScreen extends StatelessWidget {
  final String storyId;
  final QuizVariant variant;
  late final QuizController controller;

  final LanguageService languageService = Get.find<LanguageService>();

  QuizScreen({
    super.key,
    this.storyId = 'bahubali',
    this.variant = QuizVariant.story,
  }) {
    final entry = quizForStory(storyId, variant: variant).firstOrNull;
    if (entry != null && entry is! InteractiveQuiz) {
      controller = Get.put(QuizController(storyId, variant));
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = quizForStory(storyId, variant: variant).firstOrNull;
    if (entry == null) {
      return Scaffold(
        appBar: AppBar(title: Text('quiz_title'.tr)),
        body: Center(child: Text('iq_unavailable'.tr)),
      );
    }
    if (entry is InteractiveQuiz) {
      return InteractiveQuizScreen(storyId: storyId, variant: variant);
    }
    return Obx(() {
      languageService.currentLocale.value;
      if (!controller.ownsRun) return const QuizProfileChanged();
      final questions = quizForStory(storyId, variant: variant);

      // Read ALL reactive state here, inside the Obx closure, so changes are
      // tracked. Child widgets receive plain values — reading .value in their
      // own build methods would escape Obx's tracking and go stale.
      final finished = controller.finished.value;
      final score = controller.score.value;
      final index = controller.currentIndex.value;
      final selected = controller.selectedIndex.value;
      final answered = controller.answered.value;

      return Scaffold(
        body: _QuizBackdrop(
          child: SafeArea(
            child: FloatingPageOverlay(
              header: FloatingPageHeader(
                title: 'quiz_title'.tr,
                trailing: const LanguageToggleButton(circular: true),
              ),
              collapseOnScroll: true,
              child: Padding(
                padding: EdgeInsets.zero,
                child: finished
                    ? _ScoreView(
                        score: score,
                        total: questions.length * pointsPerQuestion,
                        storyTitle: storyForId(storyId).title,
                        onPlayAgain: controller.restart,
                        practice: controller.practice,
                        storyId: storyId,
                        variant: variant,
                      )
                    : _QuestionView(
                        controller: controller,
                        questions: questions,
                        index: index,
                        selected: selected,
                        answered: answered,
                        score: score,
                      ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// A quiet layer of warm blooms behind the translucent quiz surfaces. Keeping
/// this outside the scrolling content gives both the question and score views
/// the same Apple-like liquid-glass depth without adding per-item blur work.
class _QuizBackdrop extends StatelessWidget {
  final Widget child;

  const _QuizBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-.85, -.8),
              radius: 1.15,
              colors: [
                AppColors.saffron.withValues(alpha: .16),
                Colors.transparent,
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(.9, .9),
              radius: 1.2,
              colors: [
                AppColors.maroon.withValues(alpha: .14),
                Colors.transparent,
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _QuestionView extends StatelessWidget {
  final QuizController controller;
  final List questions;
  final int index;
  final int? selected;
  final bool answered;
  final int score;

  const _QuestionView({
    required this.controller,
    required this.questions,
    required this.index,
    required this.selected,
    required this.answered,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final quiz = questions[index];
    final total = questions.length * pointsPerQuestion;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final compact =
        MediaQuery.sizeOf(context).width <= 360 &&
        MediaQuery.textScalerOf(context).scale(16) >= 25.6;
    final questionCount = questions.length;
    final questionLabel = Text(
      '${'quiz_question_label'.tr} ${index + 1}/$questionCount',
      overflow: compact ? null : TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(color: AppColors.maroon),
    );
    final scorePill = _ScorePill(score: score, total: total);
    final prompt = [
      if (compact)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [questionLabel, scorePill],
        )
      else
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: questionLabel),
            const SizedBox(width: 8),
            scorePill,
          ],
        ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: (index + (answered ? 1 : 0)) / questionCount,
          minHeight: 8,
          backgroundColor: AppColors.saffron.withValues(alpha: 0.2),
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.saffronDeep),
        ),
      ),
      SizedBox(height: compact ? 16 : 24),
      AnimatedSwitcher(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 230),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.15, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: Text(
          quiz.question,
          key: ValueKey('question_$index'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      SizedBox(height: compact ? 12 : 20),
    ];

    Widget option(int optionIndex) => _OptionTile(
      key: ValueKey('q${index}_option$optionIndex'),
      label: quiz.options[optionIndex],
      letter: String.fromCharCode(65 + optionIndex),
      state: _stateFor(
        optionIndex,
        selected,
        quiz.correctOptionIndex,
        answered,
      ),
      onTap: answered
          ? null
          : () {
              controller.bindHapticOwner(context);
              controller.selectAnswer(
                optionIndex,
                quiz.correctOptionIndex,
                questionCount,
              );
            },
    );
    final feedback = answered
        ? _FeedbackBanner(correct: selected == quiz.correctOptionIndex)
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        FloatingPageOverlay.bodyTopPadding,
        16,
        12,
      ),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(28),
        fill: AppColors.creamCard.withValues(alpha: .30),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: compact
            ? SingleChildScrollView(
                key: ValueKey('quiz_question_scroll_$index'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...prompt,
                    for (
                      var answer = 0;
                      answer < quiz.options.length;
                      answer++
                    ) ...[
                      if (answer > 0) const SizedBox(height: 12),
                      option(answer),
                    ],
                    ?feedback,
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...prompt,
                  Expanded(
                    child: ListView.separated(
                      itemCount: quiz.options.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, optionIndex) => option(optionIndex),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: feedback,
                  ),
                ],
              ),
      ),
    );
  }

  _OptionState _stateFor(
    int optionIndex,
    int? selected,
    int correctIndex,
    bool answered,
  ) {
    if (!answered) return _OptionState.idle;
    if (optionIndex == correctIndex) return _OptionState.correct;
    if (optionIndex == selected) return _OptionState.wrong;
    return _OptionState.dimmed;
  }
}

class _ScorePill extends StatelessWidget {
  final int score;
  final int total;

  const _ScorePill({required this.score, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.saffron.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: AppColors.saffronDeep, size: 16),
          const SizedBox(width: 4),
          Text(
            '${'score_label'.tr}: $score/$total',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.maroon,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  final String label;
  final String letter;
  final _OptionState state;
  final VoidCallback? onTap;

  const _OptionTile({
    super.key,
    required this.label,
    required this.letter,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // The correct answer is deliberately the loudest thing on screen once
    // answered — that's the moment the child actually learns the answer.
    final (background, border, foreground, borderWidth) = switch (state) {
      _OptionState.idle => (
        AppColors.creamCard,
        AppColors.saffron.withValues(alpha: 0.5),
        AppColors.ink,
        2.0,
      ),
      _OptionState.correct => (
        AppColors.softGreenTint,
        AppColors.softGreenDeep,
        AppColors.correctText,
        3.5,
      ),
      _OptionState.wrong => (
        AppColors.clayTint,
        AppColors.clay,
        AppColors.wrongText,
        2.0,
      ),
      _OptionState.dimmed => (
        AppColors.creamCard,
        AppColors.saffron.withValues(alpha: 0.18),
        AppColors.inkSoft,
        2.0,
      ),
    };

    final isCorrect = state == _OptionState.correct;

    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final radius = BorderRadius.circular(20);
    return Semantics(
      value: switch (state) {
        _OptionState.correct => 'quiz_correct'.tr,
        _OptionState.wrong => 'quiz_wrong'.tr,
        _ => null,
      },
      child: SpringPressFeedback.builder(
        enabled: onTap != null,
        builder: (context, states) => TweenAnimationBuilder<double>(
          tween: Tween(end: state == _OptionState.idle ? 0 : 1),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => GlassSurface(
            borderRadius: radius,
            fill: Color.lerp(
              AppColors.creamCard,
              background,
              value,
            )!.withValues(alpha: .82),
            border: Border.all(
              color: Color.lerp(
                AppColors.saffron.withValues(alpha: .5),
                border,
                value,
              )!,
              width: 2 + value * (borderWidth - 2),
            ),
            boxShadow: AppColors.glassShadow,
            child: child!,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    _LetterBadge(letter: letter, state: state),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: foreground,
                          fontWeight: isCorrect
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (isCorrect)
                      AchievementReveal(
                        duration: const Duration(milliseconds: 240),
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.softGreenDeep,
                          size: 28,
                        ),
                      )
                    else if (state == _OptionState.wrong)
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.clay,
                        size: 26,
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

/// A) B) C) D) badge in front of each answer.
class _LetterBadge extends StatelessWidget {
  final String letter;
  final _OptionState state;

  const _LetterBadge({required this.letter, required this.state});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (state) {
      _OptionState.idle => (
        AppColors.saffron.withValues(alpha: 0.22),
        AppColors.maroon,
      ),
      _OptionState.correct => (AppColors.softGreenDeep, AppColors.onStatusFill),
      _OptionState.wrong => (AppColors.clay, AppColors.onStatusFill),
      _OptionState.dimmed => (
        AppColors.ink.withValues(alpha: 0.07),
        AppColors.inkSoft,
      ),
    };

    return AnimatedContainer(
      duration:
          MediaQuery.disableAnimationsOf(context) ||
              MediaQuery.accessibleNavigationOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        letter,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final bool correct;

  const _FeedbackBanner({required this.correct});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Center(
        child: AchievementReveal(
          duration: const Duration(milliseconds: 240),
          child: Text(
            correct ? 'quiz_correct'.tr : 'quiz_wrong'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: correct ? AppColors.correctText : AppColors.wrongText,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreView extends StatelessWidget {
  final int score;
  final int total;
  final String storyTitle;
  final VoidCallback onPlayAgain;
  final bool practice;
  final String storyId;
  final QuizVariant variant;

  const _ScoreView({
    required this.score,
    required this.total,
    required this.storyTitle,
    required this.onPlayAgain,
    required this.practice,
    required this.storyId,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final stars = starsForScore(score, total);

    return _buildBody(context, stars);
  }

  /// Puts the most recently earned badge on the card, if there is one.
  BadgeDef? _highlightBadge(ProgressService progress) {
    final earned = progress.earnedBadgeIds;
    if (earned.isEmpty) return null;
    for (final def in allBadges.reversed) {
      if (earned.contains(def.id)) return def;
    }
    return null;
  }

  Future<void> _share(BuildContext context, int stars) async {
    final progress = Get.find<ProgressService>();
    // The profile registry is the source of truth for the child currently
    // using the app. ProgressService mirrors this name per profile, but read
    // the active profile here so a just-switched profile can never share an
    // old child's name.
    final activeName = Get.find<ProfileService>().activeProfile.name.trim();
    await ShareService.shareAchievement(
      context: context,
      childName: activeName.isEmpty ? progress.displayName : activeName,
      storyTitle: storyTitle,
      score: score,
      total: total,
      stars: stars,
      badge: _highlightBadge(progress),
    );
  }

  Widget _buildBody(BuildContext context, int stars) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backdrop = isDark
        ? const [Color(0xFF211510), Color(0xFF382219)]
        : [AppColors.creamWarm, AppColors.parchment];
    final surface = isDark
        ? const Color(0xFF3B2821).withValues(alpha: .78)
        : AppColors.creamCard.withValues(alpha: .80);
    final background = Color.alphaBlend(
      surface,
      backdrop.first,
    ).computeLuminance();
    double contrast(Color color) {
      final foreground = color.computeLuminance();
      return foreground >= background
          ? (foreground + .05) / (background + .05)
          : (background + .05) / (foreground + .05);
    }

    final resultForeground =
        contrast(AppColors.ink) >= contrast(AppColors.cream)
        ? AppColors.ink
        : AppColors.cream;
    final emphasis = contrast(AppColors.gold) >= 4.5
        ? AppColors.gold
        : resultForeground;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: backdrop,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GlassSurface(
            borderRadius: BorderRadius.circular(32),
            fill: surface,
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                28,
                FloatingPageOverlay.bodyTopPadding,
                28,
                28,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'quiz_complete'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: emphasis,
                      letterSpacing: 4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    storyTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: resultForeground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(
                    height: 156,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 270,
                        child: QuizCelebration(perfect: score == total),
                      ),
                    ),
                  ),
                  Text(
                    'quiz_your_score'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: resultForeground),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$score / $total',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: emphasis,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    label: '$stars / 3',
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: Icon(
                                i < stars
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 46,
                                color: i < stars
                                    ? emphasis
                                    : resultForeground.withValues(alpha: .58),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'quiz_great_job'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: resultForeground),
                  ),
                  const SizedBox(height: 20),
                  if (practice)
                    Text(
                      'iq_practice'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: resultForeground),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => _share(context, stars),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: Text('share_button'.tr),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Get.offAll(() => HomeScreen()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: resultForeground,
                      side: BorderSide(
                        color: resultForeground.withValues(alpha: 0.58),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.home_rounded),
                    label: Text('back_to_home'.tr),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: resultForeground,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Get.off(
                      () => variant == QuizVariant.comic
                          ? ComicReaderScreen(storyId: storyId)
                          : BahubaliDetailScreen(
                              storyOverride: storyForId(storyId),
                            ),
                    ),
                    child: Text('iq_back_${variant.name}'.tr),
                  ),
                  TextButton.icon(
                    onPressed: onPlayAgain,
                    style: TextButton.styleFrom(
                      foregroundColor: resultForeground,
                    ),
                    icon: const Icon(Icons.replay_rounded),
                    label: Text('quiz_play_again'.tr),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
