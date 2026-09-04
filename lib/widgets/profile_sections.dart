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

/// Premium profile hero with the existing avatar, streak ring, and stats.
class ProfileOverview extends StatelessWidget {
  final String avatarId;
  final String avatarPhotoPath;
  final String name;
  final String rankKey;
  final int streak;
  final int bestStreak;
  final int totalPoints;
  final String favoriteStory;
  final String favoriteThumbnail;
  final VoidCallback onAvatarTap;
  final VoidCallback onAvatarDoubleTap;
  final VoidCallback onAvatarLongPress;
  final VoidCallback onEditName;

  const ProfileOverview({
    super.key,
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.name,
    required this.rankKey,
    required this.streak,
    required this.bestStreak,
    required this.totalPoints,
    required this.favoriteStory,
    required this.favoriteThumbnail,
    required this.onAvatarTap,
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
      color: AppColors.goldDeep,
      value: '$totalPoints',
      label: 'stat_total_points'.tr,
    );
    final favoriteCard = _ProfileStatChip(
      icon: Icons.favorite_rounded,
      color: AppColors.goldText,
      value: favoriteStory,
      label: 'profile_favorite_story'.tr,
      imagePath: favoriteThumbnail,
    );
    return Column(
      children: [
        GlassSurface(
          blurSigma: 18,
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          fill: AppColors.glassFillStrong,
          child: Stack(
            children: [
              Positioned.fill(
                left: 118,
                child: Opacity(
                  opacity: AppColors.isDark ? .10 : .16,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Colors.transparent, Colors.black],
                      stops: [.05, .72],
                    ).createShader(bounds),
                    child: Image.asset(
                      'assets/images/comics/bahubali/Bahubaliproflie.jpg',
                      alignment: Alignment.centerRight,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: onAvatarTap,
                    onDoubleTap: onAvatarDoubleTap,
                    onLongPress: onAvatarLongPress,
                    child: _StreakAvatar(
                      avatarId: avatarId,
                      photoPath: avatarPhotoPath,
                      streak: streak,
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
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.goldTint,
                                AppColors.goldTintSoft,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.goldDeep.withValues(alpha: .28),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: .13),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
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

class _StreakAvatar extends StatelessWidget {
  static const _milestones = [3, 7, 14, 30];
  final String avatarId;
  final String photoPath;
  final int streak;

  const _StreakAvatar({
    required this.avatarId,
    required this.photoPath,
    required this.streak,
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
                radius: 38,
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
        : Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(icon, size: 24, color: color),
          );
    final iconBox = Container(
      width: 43,
      height: 43,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.goldTint.withValues(alpha: .72),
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
      blurSigma: 10,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      fill: AppColors.goldTintSoft.withValues(
        alpha: AppColors.isDark ? .36 : .44,
      ),
      boxShadow: const [],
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
                '${unlocked.length}/${allBadges.length}',
                style: text.labelSmall?.copyWith(
                  color: AppColors.goldText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              _ViewAllButton(onTap: onViewAll),
            ],
          ),
          const SizedBox(height: 12),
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
          child: Container(
            width: iconSize,
            height: iconSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: AppColors.goldTintSoft.withValues(alpha: .44),
              border: Border.all(
                color: AppColors.goldDeep.withValues(alpha: 0.30),
                width: 1.2,
              ),
            ),
            child: Text(
              '+$remaining',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w800,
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
      blurSigma: 16,
      borderRadius: BorderRadius.circular(24),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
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
    );
  }
}
