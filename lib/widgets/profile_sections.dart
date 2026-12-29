import '../models/avatar_family.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/badges.dart';
import '../models/badge_def.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'profile_glass_dialog.dart';
import 'medal_badge.dart';
import 'profile_avatar.dart';
import 'spring_press_feedback.dart';

/// Building blocks for the Profile tab's "my Jain learning journey" layout.
///
/// Every widget here is presentational: it takes plain values that the
/// Profile screen has already read out of [ProgressService] inside its `Obx`,
/// and does not change learning progress. The ring keeps only a small
/// profile-scoped UI preference so a milestone celebration is not repeated.

/// Lightweight glass decoration for the small, nested shelf elements. The
/// main Profile cards use [GlassSurface] with the Comic Reader-derived blur
/// and opacity values.
BoxDecoration profileCard({Color? border, double radius = 22}) =>
    glassDecoration(radius: radius, borderColor: border);

/// Premium profile hero with the existing avatar, streak ring, and stats.
class ProfileOverview extends StatelessWidget {
  final AvatarStage avatarStage;
  final String avatarId;
  final String avatarPhotoPath;
  final String profileId;
  final String name;
  final String rankKey;
  final int streak;
  final int bestStreak;
  final int totalPoints;
  final String favoriteStory;
  final String favoriteThumbnail;
  final VoidCallback onAvatarTap;
  final VoidCallback onEditAvatar;
  final VoidCallback onAvatarDoubleTap;
  final VoidCallback onAvatarLongPress;
  final VoidCallback onEditName;

  const ProfileOverview({
    super.key,
    this.avatarStage = AvatarStage.curious,
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.profileId,
    required this.name,
    required this.rankKey,
    required this.streak,
    required this.bestStreak,
    required this.totalPoints,
    required this.favoriteStory,
    required this.favoriteThumbnail,
    required this.onAvatarTap,
    required this.onEditAvatar,
    required this.onAvatarDoubleTap,
    required this.onAvatarLongPress,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final streakCard = _ProfileStatChip(
      icon: Icons.local_fire_department_rounded,
      color: AppColors.brightOrange,
      value: '$streak',
      label: 'stat_current_streak'.tr,
      detail: 'profile_best_streak'.trParams({'count': '$bestStreak'}),
    );
    final pointsCard = _ProfileStatChip(
      icon: Icons.star_rounded,
      color: AppColors.violet,
      value: '$totalPoints',
      label: 'stat_total_points'.tr,
    );
    final favoriteCard = _ProfileStatChip(
      icon: Icons.favorite_rounded,
      color: AppColors.softGreen,
      value: favoriteStory,
      label: 'profile_favorite_story'.tr,
      imagePath: favoriteThumbnail,
    );
    return Column(
      children: [
        GlassSurface(
          lens: Lens.card,
          blurSigma: 0,
          borderRadius: BorderRadius.circular(28),
          padding: EdgeInsets.zero,
          fill: ProfileGlassTones.cardFill(context, prominent: true),
          boxShadow: AppColors.glassShadowLifted,
          child: Stack(
            children: [
              Positioned.fill(
                // Square source art stays at banner height even on tablets.
                // The mask starts at its true left edge, inside the card clip.
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.transparent,
                          Color(0x13FFFFFF),
                          Color(0x49FFFFFF),
                          Color(0x88FFFFFF),
                        ],
                        stops: [0, .32, .70, 1],
                      ).createShader(
                        Rect.fromLTWH(
                          bounds.right - bounds.height,
                          0,
                          bounds.height,
                          bounds.height,
                        ),
                      ),
                  child: Image.asset(
                    AvatarResolver.bannerAsset(
                      AvatarFamily.fromId(avatarId),
                      avatarPhotoPath.isEmpty
                          ? AvatarMode.family
                          : AvatarMode.custom,
                    ),
                    key: const ValueKey('profile-avatar-banner'),
                    alignment: Alignment.centerRight,
                    fit: BoxFit.fitHeight,
                    cacheWidth:
                        (MediaQuery.sizeOf(context).width *
                                MediaQuery.devicePixelRatioOf(context))
                            .ceil()
                            .clamp(320, 900),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Row(
                  children: [
                    _StreakAvatar(
                      avatarStage: avatarStage,
                      avatarId: avatarId,
                      photoPath: avatarPhotoPath,
                      streak: streak,
                      profileId: profileId,
                      onTap: onAvatarTap,
                      onDoubleTap: onAvatarDoubleTap,
                      onLongPress: onAvatarLongPress,
                      onEditAvatar: onEditAvatar,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SpringPressFeedback.builder(
                            builder: (context, states) => InkWell(
                              key: const ValueKey('profile-edit-name-action'),
                              statesController: states,
                              onTap: onEditName,
                              borderRadius: BorderRadius.circular(10),
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      softWrap: true,
                                      style: text.titleLarge?.copyWith(
                                        color: AppColors.maroonDeep,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 14,
                                    color: AppColors.inkFaint,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: glassDecoration(
                              radius: 18,
                              fill: Color.alphaBlend(
                                AppColors.gold.withValues(alpha: .14),
                                AppColors.glassFill,
                              ),
                              borderColor: AppColors.goldDeep.withValues(
                                alpha: .28,
                              ),
                              boxShadow: const [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.eco_rounded,
                                  size: 14,
                                  color: AppColors.goldText,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    rankKey.tr,
                                    softWrap: true,
                                    style: text.labelMedium?.copyWith(
                                      color: AppColors.goldText,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (MediaQuery.textScalerOf(context).scale(16) > 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  streakCard,
                  const SizedBox(height: 8),
                  pointsCard,
                  const SizedBox(height: 8),
                  favoriteCard,
                ],
              );
            }
            // At the smallest phone width, two useful-width cards followed
            // by a full-width Favorite card are more readable than three
            // compressed columns. Every wider tier keeps the 3-card row.
            if (constraints.maxWidth < 310) {
              return Column(
                children: [
                  SizedBox(
                    height: 96,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: streakCard),
                        const SizedBox(width: 8),
                        Expanded(child: pointsCard),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: favoriteCard),
                ],
              );
            }
            final cardWidth = (constraints.maxWidth - 16) / 3;
            return SizedBox(
              height: cardWidth < 126 ? 142 : 94,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: streakCard),
                  const SizedBox(width: 8),
                  Expanded(child: pointsCard),
                  const SizedBox(width: 8),
                  Expanded(child: favoriteCard),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The presentation-only mapping for the streak ring.  The count itself still
/// belongs to ProgressService; this simply maps that count onto each reward
/// interval so a new tier starts at zero rather than retaining prior progress.
@immutable
class StreakRingProgress {
  static const milestones = <int>[3, 7, 14, 30];

  final int current;
  final int previousMilestone;
  final int targetMilestone;
  final double fill;

  const StreakRingProgress._({
    required this.current,
    required this.previousMilestone,
    required this.targetMilestone,
    required this.fill,
  });

  factory StreakRingProgress.fromStreak(int streak) {
    final current = math.max(0, streak);
    final target = milestones.firstWhere(
      (tier) => current <= tier,
      orElse: () => milestones.last,
    );
    final targetIndex = milestones.indexOf(target);
    final previous = targetIndex == 0 ? 0 : milestones[targetIndex - 1];
    final fill = current >= milestones.last
        ? 1.0
        : ((current - previous) / (target - previous)).clamp(0.0, 1.0);
    return StreakRingProgress._(
      current: current,
      previousMilestone: previous,
      targetMilestone: target,
      fill: fill,
    );
  }

  bool get isFinalMilestoneComplete => current >= milestones.last;
  bool get isMilestone => milestones.contains(current);
  int get daysRemaining => math.max(0, targetMilestone - current);
}

class _StreakAvatar extends StatefulWidget {
  final AvatarStage avatarStage;
  final String avatarId;
  final String photoPath;
  final int streak;
  final String profileId;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback onLongPress;
  final VoidCallback onEditAvatar;

  const _StreakAvatar({
    this.avatarStage = AvatarStage.curious,
    required this.avatarId,
    required this.photoPath,
    required this.streak,
    required this.profileId,
    required this.onTap,
    required this.onDoubleTap,
    required this.onLongPress,
    required this.onEditAvatar,
  });

  @override
  State<_StreakAvatar> createState() => _StreakAvatarState();
}

class _StreakAvatarState extends State<_StreakAvatar>
    with SingleTickerProviderStateMixin {
  static const _celebrationKeyPrefix = 'profile_streak_ring_celebrations_v1';

  late final AnimationController _celebrationController;
  Set<int> _celebratedMilestones = <int>{};
  String? _loadedProfileId;
  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  static String celebrationStorageKeyFor(String profileId) =>
      '${_celebrationKeyPrefix}_$profileId';

  @override
  void initState() {
    super.initState();
    _celebrationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 720),
        )..addStatusListener((_) {
          if (mounted) setState(() {});
        });
    _loadCelebrations();
  }

  @override
  void didUpdateWidget(covariant _StreakAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId != widget.profileId) {
      _celebrationController.reset();
      _celebratedMilestones = <int>{};
      _loadedProfileId = null;
      _loadCelebrations();
      return;
    }
    if (_loadedProfileId == widget.profileId &&
        oldWidget.streak != widget.streak) {
      _celebrateIfNeeded();
    }
  }

  Future<void> _loadCelebrations() async {
    final profileId = widget.profileId;
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getStringList(celebrationStorageKeyFor(profileId)) ?? const [];
    if (!mounted || widget.profileId != profileId) return;
    setState(() {
      _loadedProfileId = profileId;
      _celebratedMilestones = saved.map(int.tryParse).whereType<int>().toSet();
    });
    _celebrateIfNeeded();
  }

  Future<void> _celebrateIfNeeded() async {
    final progress = StreakRingProgress.fromStreak(widget.streak);
    final milestone = progress.isMilestone ? progress.current : null;
    if (milestone == null || _celebratedMilestones.contains(milestone)) return;
    final profileId = widget.profileId;
    setState(
      () => _celebratedMilestones = {..._celebratedMilestones, milestone},
    );
    if (!_reduced) _celebrationController.forward(from: 0);
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || widget.profileId != profileId) return;
    await prefs.setStringList(
      celebrationStorageKeyFor(profileId),
      _celebratedMilestones.map((value) => '$value').toList(),
    );
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _reduced;
    final progress = StreakRingProgress.fromStreak(widget.streak);
    final label = progress.isFinalMilestoneComplete
        ? 'profile_streak_all_milestones'.tr
        : 'profile_streak_ring_label'.trParams({
            'current': '${progress.current}',
            'target': '${progress.targetMilestone}',
          });
    return SpringPressFeedback(
      child: GestureDetector(
        key: const ValueKey('streak-ring-tap-target'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        onLongPress: widget.onLongPress,
        child: Semantics(
          label: 'profile_streak_progress'.trParams({
            'current': '${progress.current}',
            'target': '${progress.targetMilestone}',
          }),
          button: true,
          child: SizedBox(
            width: 124,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedBuilder(
                        animation: _celebrationController,
                        builder: (context, _) {
                          final celebration = reduced
                              ? 0.0
                              : Curves.easeOut.transform(
                                  _celebrationController.value,
                                );
                          return TweenAnimationBuilder<double>(
                            key: ValueKey(widget.profileId),
                            tween: Tween(end: progress.fill),
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) => Transform.scale(
                              scale: 1 + math.sin(celebration * math.pi) * .055,
                              child: CustomPaint(
                                size: const Size.square(108),
                                painter: _StreakRingPainter(
                                  progress: value,
                                  celebration: celebration,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      AnimatedBuilder(
                        animation: _celebrationController,
                        builder: (context, child) => Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(
                                  alpha: AppColors.isDark
                                      ? .05 +
                                            (reduced
                                                    ? 0
                                                    : _celebrationController
                                                          .value) *
                                                .13
                                      : .14 +
                                            (reduced
                                                    ? 0
                                                    : _celebrationController
                                                          .value) *
                                                .28,
                                ),
                                blurRadius: AppColors.isDark
                                    ? 8 +
                                          (reduced
                                                  ? 0
                                                  : _celebrationController
                                                        .value) *
                                              10
                                    : 13 +
                                          (reduced
                                                  ? 0
                                                  : _celebrationController
                                                        .value) *
                                              18,
                              ),
                            ],
                          ),
                          child: child,
                        ),
                        child: ProfileAvatar(
                          stage: widget.avatarStage,
                          avatarId: widget.avatarId,
                          photoPath: widget.photoPath,
                          radius: 38,
                        ),
                      ),
                      if (!reduced && _celebrationController.isAnimating)
                        Positioned(
                          top: -3,
                          child: ExcludeSemantics(
                            child: Icon(
                              key: const ValueKey('streak-ring-celebration'),
                              Icons.auto_awesome_rounded,
                              size: 17,
                              color: AppColors.goldDeep,
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 1,
                        right: 3,
                        child: SpringPressFeedback(
                          child: GestureDetector(
                            onTap: widget.onEditAvatar,
                            child: Semantics(
                              label: 'choose_avatar'.tr,
                              button: true,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.maroonSurface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.creamCard,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  size: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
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

class _StreakRingPainter extends CustomPainter {
  final double progress;
  final double celebration;

  const _StreakRingPainter({required this.progress, required this.celebration});

  @override
  void paint(Canvas canvas, Size size) {
    final ringRect = (Offset.zero & size).deflate(7);
    canvas.drawArc(
      ringRect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = AppColors.gold.withValues(alpha: AppColors.isDark ? .13 : .20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
    if (progress <= 0) return;
    final sweep = math.pi * 2 * progress;
    canvas.drawArc(
      ringRect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = AppColors.gold.withValues(alpha: .22 + celebration * .32)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 11 + celebration * 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawArc(
      ringRect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = SweepGradient(
          colors: [AppColors.saffronDeep, AppColors.gold, AppColors.goldDeep],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(ringRect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 8,
    );
  }

  @override
  bool shouldRepaint(covariant _StreakRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.celebration != celebration;
}

/// The ring's detail view deliberately consumes only existing streak values.
/// It is a Profile presentation affordance, not a new streak or reward system.
Future<void> showStreakDetailsSheet(
  BuildContext context, {
  required int currentStreak,
  required int bestStreak,
}) {
  final progress = StreakRingProgress.fromStreak(currentStreak);
  final next = progress.isFinalMilestoneComplete
      ? 'profile_streak_all_milestones'.tr
      : 'profile_streak_next_milestone'.trParams({
          'target': '${progress.targetMilestone}',
          'remaining': '${progress.daysRemaining}',
        });
  final encouragement = progress.current == 0
      ? 'profile_streak_encouragement_start'.tr
      : progress.isMilestone
      ? 'profile_streak_encouragement_reward'.tr
      : 'profile_streak_encouragement_keep'.tr;
  return showProfileGlassDialog<void>(
    context: context,
    maxWidth: 480,
    builder: (context) => Padding(
      key: const ValueKey('streak-details-sheet'),
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'profile_streak_detail_title'.tr,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.maroonDeep,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          _StreakDetailLine(
            icon: Icons.local_fire_department_rounded,
            label: 'profile_streak_current'.tr,
            value: '$currentStreak',
          ),
          const SizedBox(height: 10),
          _StreakDetailLine(
            icon: Icons.emoji_events_rounded,
            label: 'profile_streak_best'.tr,
            value: '$bestStreak',
          ),
          const SizedBox(height: 10),
          _StreakDetailLine(
            icon: Icons.flag_rounded,
            label: 'profile_streak_next'.tr,
            value: next,
            wraps: true,
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: glassDecoration(
              radius: 18,
              fill: Color.alphaBlend(
                AppColors.gold.withValues(alpha: .12),
                AppColors.glassFill,
              ),
              boxShadow: const [],
            ),
            child: Text(
              encouragement,
              softWrap: true,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.maroon,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StreakDetailLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool wraps;

  const _StreakDetailLine({
    required this.icon,
    required this.label,
    required this.value,
    this.wraps = false,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 21, color: AppColors.goldText),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          softWrap: true,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
        ),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          softWrap: wraps,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.maroonDeep,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _ProfileStatChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String? detail;
  final String imagePath;

  const _ProfileStatChip({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.detail,
    this.imagePath = '',
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final media = imagePath.isEmpty
        ? Icon(icon, size: 24, color: color)
        : Center(
            child: SizedBox.square(
              dimension: 30,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(icon, size: 24, color: color),
                ),
              ),
            ),
          );
    final iconBox = Container(
      width: 43,
      height: 43,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(
          color.withValues(alpha: .14),
          AppColors.creamCard,
        ),
        border: Border.all(color: AppColors.glassSpecular, width: 1.2),
      ),
      child: media,
    );

    Widget copy(WrapAlignment alignment) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: alignment == WrapAlignment.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        ProfileWordBoundaryText(
          value,
          alignment: alignment,
          style: text.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 3),
        ProfileWordBoundaryText(
          label,
          alignment: alignment,
          style: text.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w700,
            fontSize: 9.5,
            height: 1.12,
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 2),
          ProfileWordBoundaryText(
            detail!,
            alignment: alignment,
            style: text.labelSmall?.copyWith(
              color: AppColors.inkSoft,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );

    return GlassSurface(
      lens: Lens.card,
      blurSigma: 0,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      fill: Color.alphaBlend(
        color.withValues(alpha: .07),
        ProfileGlassTones.cardFill(context),
      ),
      border: Border.all(color: color.withValues(alpha: .21)),
      boxShadow: AppColors.glassShadow,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Phone-width columns stack the icon over the copy, preserving the
          // full card width for words. Wider cards match the horizontal mockup.
          final compact = constraints.maxWidth < 106;
          if (compact) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconBox,
                const SizedBox(height: 7),
                copy(WrapAlignment.center),
              ],
            );
          }
          return Row(
            children: [
              iconBox,
              const SizedBox(width: 8),
              Expanded(child: copy(WrapAlignment.start)),
            ],
          );
        },
      ),
    );
  }
}

/// Wraps only between whitespace-delimited words. A word that is wider than
/// its card is scaled down as one unit instead of being split character by
/// character, and no ellipsis is used.
class ProfileWordBoundaryText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final WrapAlignment alignment;

  const ProfileWordBoundaryText(
    this.data, {
    super.key,
    this.style,
    this.alignment = WrapAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final words = data.trim().split(RegExp(r'\s+'));
    final directionalAlignment = alignment == WrapAlignment.center
        ? Alignment.center
        : AlignmentDirectional.centerStart;
    return Semantics(
      label: data,
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          alignment: alignment,
          runAlignment: alignment,
          spacing: (style?.fontSize ?? 14) * .28,
          runSpacing: 0,
          children: [
            for (final word in words)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: directionalAlignment,
                  child: ExcludeSemantics(
                    child: Text(
                      word,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: style,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Reading days in the current Monday-to-Sunday week.
class WeeklyActivityCard extends StatelessWidget {
  final List<MapEntry<DateTime, bool>> days;
  final int readDays;
  final int goal;

  const WeeklyActivityCard({
    super.key,
    required this.days,
    required this.readDays,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final encouragementKey = readDays >= goal
        ? 'profile_week_done'
        : readDays == 0
        ? 'profile_week_start'
        : 'profile_week_keep_going';

    return GlassSurface(
      lens: Lens.card,
      blurSigma: 0,
      borderRadius: BorderRadius.circular(24),
      fill: ProfileGlassTones.cardFill(context, prominent: true),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: AppColors.goldText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'profile_week_title'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'profile_week_days'.trParams({
                    'count': '$readDays',
                    'goal': '$goal',
                  }),
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in days)
                _DayCircle(
                  weekday: day.key.weekday,
                  read: day.value,
                  isToday: day.key == today,
                ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            encouragementKey.tr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: AppColors.saffronText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCircle extends StatelessWidget {
  final int weekday;
  final bool read;
  final bool isToday;

  const _DayCircle({
    required this.weekday,
    required this.read,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isToday ? AppColors.goldDeep : AppColors.softGreenDeep;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: glassDecoration(
        radius: 99,
        fill: read ? activeColor : AppColors.glassFill,
        borderColor: read
            ? activeColor
            : isToday
            ? AppColors.goldDeep
            : AppColors.glassBorder,
        boxShadow: const [],
      ),
      child: Text(
        'day_letter_$weekday'.tr,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: read
              ? (AppColors.isDark ? AppColors.cream : Colors.white)
              : isToday
              ? AppColors.goldText
              : AppColors.inkFaint,
        ),
      ),
    );
  }
}

/// Three child-curated slots for earned achievements. Until a child makes a
/// selection, their first earned badges remain visible as a gentle migration
/// fallback; choosing any pin turns the shelf into an explicit collection.
class BadgeShelf extends StatelessWidget {
  final Set<String> earned;
  final List<String> pinned;
  final VoidCallback onViewAll;
  final void Function(BadgeDef def, bool earned) onBadgeTap;

  const BadgeShelf({
    super.key,
    required this.earned,
    required this.pinned,
    required this.onViewAll,
    required this.onBadgeTap,
  });

  static const _slots = 3;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    final unlocked = allBadges.where((d) => earned.contains(d.id)).toList();
    final badgesById = {for (final badge in allBadges) badge.id: badge};
    final pinnedBadges = pinned
        .map((id) => badgesById[id])
        .whereType<BadgeDef>()
        .where((badge) => earned.contains(badge.id))
        .take(_slots)
        .toList();
    final usingFallback = pinnedBadges.isEmpty;
    final shown = usingFallback ? unlocked.take(_slots).toList() : pinnedBadges;

    return GlassSurface(
      lens: Lens.card,
      blurSigma: 0,
      fill: Color.alphaBlend(
        AppColors.violet.withValues(alpha: .045),
        ProfileGlassTones.cardFill(context, prominent: true),
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.violet.withValues(alpha: .16)),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                size: 19,
                color: AppColors.violet,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'profile_badge_shelf_title'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${pinnedBadges.length}/$_slots',
                style: text.labelSmall?.copyWith(
                  color: AppColors.violet,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              _ViewAllButton(onTap: onViewAll),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'profile_badge_pin_hint'.tr,
            style: text.bodySmall?.copyWith(color: AppColors.inkFaint),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final def in shown)
                Expanded(
                  child: _ShelfSlot(
                    def: def,
                    pinned: !usingFallback,
                    onTap: () => onBadgeTap(def, true),
                  ),
                ),
              for (var index = shown.length; index < _slots; index++)
                Expanded(child: _EmptyBadgeSlot(onTap: onViewAll)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ViewAllButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ViewAllButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SpringPressFeedback.builder(
      builder: (context, states) => InkWell(
        statesController: states,
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Tooltip(
            message: 'view_all'.tr,
            child: Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.goldText,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShelfSlot extends StatelessWidget {
  final BadgeDef def;
  final bool pinned;
  final VoidCallback onTap;

  const _ShelfSlot({
    required this.def,
    required this.pinned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 84 ? 50.0 : 58.0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: SpringPressFeedback.builder(
            builder: (context, states) => GlassSurface(
              lens: Lens.button,
              blurSigma: 0,
              borderRadius: BorderRadius.circular(18),
              fill: ProfileGlassTones.cardFill(context),
              border: Border.all(
                color: pinned
                    ? AppColors.goldDeep.withValues(alpha: .32)
                    : AppColors.glassBorder,
              ),
              boxShadow: const [],
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  statesController: states,
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 7, 3, 6),
                    child: Column(
                      children: [
                        MedalBadge(
                          key: ValueKey('shelf_badge_${def.id}'),
                          badge: def,
                          earned: true,
                          pinned: pinned,
                          size: iconSize,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          def.titleKey.tr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.05,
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
      },
    );
  }
}

class _EmptyBadgeSlot extends StatelessWidget {
  final VoidCallback onTap;

  const _EmptyBadgeSlot({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 84 ? 50.0 : 58.0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: SpringPressFeedback.builder(
            builder: (context, states) => GlassSurface(
              lens: Lens.button,
              blurSigma: 0,
              borderRadius: BorderRadius.circular(18),
              fill: ProfileGlassTones.cardFill(context),
              boxShadow: const [],
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  statesController: states,
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 7, 3, 6),
                    child: Column(
                      children: [
                        Container(
                          width: iconSize,
                          height: iconSize,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.goldTintSoft.withValues(
                              alpha: .28,
                            ),
                            border: Border.all(
                              color: AppColors.goldDeep.withValues(alpha: .34),
                              width: 1.3,
                            ),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: AppColors.goldText,
                            size: iconSize * .42,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'profile_badge_empty_slot'.tr,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.inkFaint,
                                height: 1.05,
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
      },
    );
  }
}

/// A compact entry point to a collection the child owns (words, history).
/// Replaces the old full-width empty-state boxes: the same information in a
/// tile that costs a few dozen pixels instead of a screenful.
class ProfileFeatureList extends StatelessWidget {
  final int wordsCount;
  final String historyStatus;
  final VoidCallback onWordsTap;
  final VoidCallback onHistoryTap;

  const ProfileFeatureList({
    super.key,
    required this.wordsCount,
    required this.historyStatus,
    required this.onWordsTap,
    required this.onHistoryTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      lens: Lens.card,
      blurSigma: 0,
      borderRadius: BorderRadius.circular(24),
      fill: ProfileGlassTones.cardFill(context, prominent: true),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          _ProfileFeatureRow(
            icon: Icons.menu_book_rounded,
            title: 'words_learned_title'.tr,
            value: '$wordsCount',
            onTap: onWordsTap,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Divider(
              height: 1,
              color: AppColors.goldDeep.withValues(alpha: .16),
            ),
          ),
          _ProfileFeatureRow(
            icon: Icons.history_edu_rounded,
            title: 'profile_history_title'.tr,
            value: historyStatus,
            onTap: onHistoryTap,
          ),
        ],
      ),
    );
  }
}

class _ProfileFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _ProfileFeatureRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        color: Colors.transparent,
        child: InkWell(
          statesController: states,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.goldTintSoft,
                    border: Border.all(
                      color: AppColors.goldDeep.withValues(alpha: .18),
                    ),
                  ),
                  child: Icon(icon, size: 22, color: AppColors.goldText),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        softWrap: true,
                        style: text.titleSmall?.copyWith(
                          color: AppColors.maroonDeep,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value,
                        softWrap: true,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: AppColors.goldText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
