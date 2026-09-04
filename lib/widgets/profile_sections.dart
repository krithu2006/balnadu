import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/badges.dart';
import '../models/badge_def.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'profile_avatar.dart';

/// Building blocks for the Profile tab's "my Jain learning journey" layout.
///
/// Every widget here is presentational: it takes plain values that the
/// Profile screen has already read out of [ProgressService] inside its `Obx`,
/// and holds no state of its own. Nothing in this file writes to storage.

/// Lightweight glass decoration for the small, nested shelf elements. The
/// main Profile cards use [GlassSurface] with the Comic Reader-derived blur
/// and opacity values.
BoxDecoration profileCard({Color? border, double radius = 22}) =>
    glassDecoration(radius: radius, borderColor: border);

/// Three visual stages gated only by the badge count already persisted by
/// [ProgressService]: 0–2, 3–7, and 8+ earned badges.
enum AvatarGrowthStage {
  budding,
  young,
  mature;

  static AvatarGrowthStage fromBadgeCount(int badges) {
    if (badges >= 8) return mature;
    if (badges >= 3) return young;
    return budding;
  }

  String get labelKey => switch (this) {
    budding => 'profile_growth_budding',
    young => 'profile_growth_young',
    mature => 'profile_growth_mature',
  };

  String get captionKey => switch (this) {
    budding => 'profile_growth_caption_budding',
    young => 'profile_growth_caption_young',
    mature => 'profile_growth_caption_mature',
  };

  double get avatarRadius => switch (this) {
    budding => 30,
    young => 34,
    mature => 38,
  };

  IconData get adornment => switch (this) {
    budding => Icons.eco_rounded,
    young => Icons.auto_awesome_rounded,
    mature => Icons.workspace_premium_rounded,
  };
}

class ProfileLotusBackdrop extends StatelessWidget {
  const ProfileLotusBackdrop({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _LotusBackdropPainter(
        color: AppColors.goldDeep.withValues(
          alpha: AppColors.isDark ? .075 : .11,
        ),
      ),
    ),
  );
}

class _LotusBackdropPainter extends CustomPainter {
  final Color color;

  const _LotusBackdropPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    void lotus(Offset center, double radius) {
      for (var i = 0; i < 10; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(i * math.pi / 5);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -radius * .43),
            width: radius * .42,
            height: radius,
          ),
          paint,
        );
        canvas.restore();
      }
      canvas.drawCircle(center, radius * .18, paint);
      canvas.drawCircle(center, radius * .72, paint);
    }

    lotus(Offset(size.width - 18, 46), 92);
    lotus(Offset(22, size.height - 120), 68);
  }

  @override
  bool shouldRepaint(covariant _LotusBackdropPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Premium profile hero with avatar growth, streak ring, and compact stats.
class GrowthProfileOverview extends StatelessWidget {
  final String avatarId;
  final String avatarPhotoPath;
  final String name;
  final String rankKey;
  final int streak;
  final int bestStreak;
  final int totalPoints;
  final String favoriteStory;
  final AvatarGrowthStage growthStage;
  final VoidCallback onAvatarTap;
  final VoidCallback onAvatarDoubleTap;
  final VoidCallback onAvatarLongPress;
  final VoidCallback onEditName;

  const GrowthProfileOverview({
    super.key,
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.name,
    required this.rankKey,
    required this.streak,
    required this.bestStreak,
    required this.totalPoints,
    required this.favoriteStory,
    required this.growthStage,
    required this.onAvatarTap,
    required this.onAvatarDoubleTap,
    required this.onAvatarLongPress,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassSurface(
      blurSigma: 18,
      borderRadius: BorderRadius.circular(28),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      fill: AppColors.glassFillStrong,
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onAvatarTap,
                onDoubleTap: onAvatarDoubleTap,
                onLongPress: onAvatarLongPress,
                child: _GrowingAvatar(
                  avatarId: avatarId,
                  photoPath: avatarPhotoPath,
                  streak: streak,
                  stage: growthStage,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onEditName,
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              softWrap: true,
                              style: text.titleLarge?.copyWith(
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
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.goldTint, AppColors.goldTintSoft],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.goldDeep.withValues(alpha: .28),
                        ),
                      ),
                      child: Text(
                        '${growthStage.labelKey.tr} · ${rankKey.tr}',
                        softWrap: true,
                        style: text.labelSmall?.copyWith(
                          color: AppColors.goldText,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      growthStage.captionKey.tr,
                      softWrap: true,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ProfileStatChip(
                    icon: Icons.local_fire_department_rounded,
                    color: AppColors.brightOrange,
                    value: '$streak',
                    label: 'stat_current_streak'.tr,
                    detail: 'profile_best_streak'.trParams({
                      'count': '$bestStreak',
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ProfileStatChip(
                    icon: Icons.star_rounded,
                    color: AppColors.goldDeep,
                    value: '$totalPoints',
                    label: 'stat_total_points'.tr,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ProfileStatChip(
                    icon: Icons.favorite_rounded,
                    color: AppColors.goldText,
                    value: favoriteStory,
                    label: 'profile_favorite_story'.tr,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GrowingAvatar extends StatelessWidget {
  static const _milestones = [3, 7, 14, 30];
  final String avatarId;
  final String photoPath;
  final int streak;
  final AvatarGrowthStage stage;

  const _GrowingAvatar({
    required this.avatarId,
    required this.photoPath,
    required this.streak,
    required this.stage,
  });

  int get _target => _milestones.firstWhere(
    (tier) => streak <= tier,
    orElse: () => _milestones.last,
  );

  int get _previous {
    final index = _milestones.indexOf(_target);
    return index <= 0 ? 0 : _milestones[index - 1];
  }

  double get _progress => streak >= _milestones.last
      ? 1
      : ((streak - _previous) / (_target - _previous)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final milestoneHit = _milestones.contains(streak) || streak >= 30;
    return Semantics(
      label: 'profile_streak_progress'.trParams({
        'current': '$streak',
        'target': '$_target',
      }),
      button: true,
      child: SizedBox.square(
        dimension: 112,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: _progress),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CustomPaint(
                size: const Size.square(108),
                painter: _StreakRingPainter(
                  progress: value,
                  glowing: milestoneHit,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(
                      alpha: milestoneHit ? .34 : .14,
                    ),
                    blurRadius: milestoneHit ? 24 : 13,
                  ),
                ],
              ),
              child: ProfileAvatar(
                avatarId: avatarId,
                photoPath: photoPath,
                radius: stage.avatarRadius,
              ),
            ),
            Positioned(
              top: 3,
              right: 5,
              child: Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.gold, AppColors.saffronDeep],
                  ),
                  border: Border.all(color: AppColors.creamCard, width: 2),
                ),
                child: Icon(stage.adornment, size: 14, color: Colors.white),
              ),
            ),
            Positioned(
              bottom: 1,
              right: 3,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.maroonSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.creamCard, width: 2),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakRingPainter extends CustomPainter {
  final double progress;
  final bool glowing;

  const _StreakRingPainter({required this.progress, required this.glowing});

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
        ..color = AppColors.gold.withValues(alpha: glowing ? .48 : .22)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = glowing ? 15 : 11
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
      oldDelegate.progress != progress || oldDelegate.glowing != glowing;
}

class _ProfileStatChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String? detail;

  const _ProfileStatChip({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassSurface(
      blurSigma: 10,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
      fill: AppColors.goldTintSoft.withValues(
        alpha: AppColors.isDark ? .36 : .44,
      ),
      boxShadow: const [],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: text.labelSmall?.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
              fontSize: 9.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            softWrap: true,
            style: text.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 3),
            Text(
              detail!,
              textAlign: TextAlign.center,
              softWrap: true,
              style: text.labelSmall?.copyWith(
                color: AppColors.inkSoft,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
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
      blurSigma: 16,
      borderRadius: BorderRadius.circular(24),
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
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: read ? activeColor : AppColors.creamWarm,
        border: Border.all(
          color: read
              ? activeColor
              : isToday
              ? AppColors.goldDeep
              : AppColors.ink.withValues(alpha: 0.10),
          width: isToday ? 2 : 1.2,
        ),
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

/// A three-slot preview of the badge collection plus a "+N more" slot. The
/// full collection stays one tap away behind [onViewAll]; unlock rules and
/// badge data are entirely [ProgressService]'s and [allBadges]'.
class BadgeShelf extends StatelessWidget {
  final Set<String> earned;
  final VoidCallback onViewAll;
  final void Function(BadgeDef def, bool earned) onBadgeTap;

  const BadgeShelf({
    super.key,
    required this.earned,
    required this.onViewAll,
    required this.onBadgeTap,
  });

  static const _slots = 3;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // Earned badges come first so the shelf fills up as the child wins them,
    // with locked ones behind to show there is more to aim for.
    final unlocked = allBadges.where((d) => earned.contains(d.id)).toList();
    final locked = allBadges.where((d) => !earned.contains(d.id)).toList();
    final shown = [...unlocked, ...locked].take(_slots).toList();
    final remaining = allBadges.length - shown.length;

    return GlassSurface(
      blurSigma: 16,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                size: 19,
                color: AppColors.goldDeep,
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
                '${unlocked.length} / ${allBadges.length}',
                style: text.labelSmall?.copyWith(
                  color: AppColors.goldText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              _ViewAllButton(onTap: onViewAll),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'profile_badge_shelf_subtitle'.tr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final def in shown)
                Expanded(
                  child: _ShelfSlot(
                    def: def,
                    earned: earned.contains(def.id),
                    onTap: () => onBadgeTap(def, earned.contains(def.id)),
                  ),
                ),
              if (remaining > 0)
                Expanded(
                  child: _MoreSlot(remaining: remaining, onTap: onViewAll),
                ),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'view_all'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.maroon,
                fontWeight: FontWeight.w800,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: AppColors.maroon,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfSlot extends StatelessWidget {
  final BadgeDef def;
  final bool earned;
  final VoidCallback onTap;

  const _ShelfSlot({
    required this.def,
    required this.earned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 84 ? 44.0 : 52.0;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Container(
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: earned
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.gold, AppColors.saffronDeep],
                        )
                      : null,
                  color: earned ? null : AppColors.glassFill,
                  border: earned
                      ? null
                      : Border.all(color: AppColors.glassBorder, width: 1.2),
                ),
                child: Icon(
                  earned ? def.icon : Icons.lock_rounded,
                  size: 23,
                  color: earned
                      ? Colors.white
                      : AppColors.ink.withValues(alpha: 0.28),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                earned ? def.titleKey.tr : '',
                textAlign: TextAlign.center,
                softWrap: true,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  height: 1.15,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoreSlot extends StatelessWidget {
  final int remaining;
  final VoidCallback onTap;

  const _MoreSlot({required this.remaining, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 84 ? 44.0 : 52.0;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Container(
                width: iconSize,
                height: iconSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.goldTintSoft,
                  border: Border.all(
                    color: AppColors.goldDeep.withValues(alpha: 0.30),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 22,
                  color: AppColors.goldText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'profile_badges_more'.trParams({'count': '$remaining'}),
                textAlign: TextAlign.center,
                softWrap: true,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9.5,
                  height: 1.15,
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A compact entry point to a collection the child owns (words, history).
/// Replaces the old full-width empty-state boxes: the same information in a
/// tile that costs a few dozen pixels instead of a screenful.
class ProfileFeatureTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  const ProfileFeatureTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: GlassSurface(
          blurSigma: 16,
          borderRadius: BorderRadius.circular(22),
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 11),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(
                  color: AppColors.inkSoft,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 17, color: color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
