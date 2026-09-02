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

/// The one card treatment the whole Profile tab uses — a pane of frosted
/// glass, so sections read as a family rather than as a stack of competing
/// boxes. No backdrop blur: these rest on the page rather than over moving
/// content, and the floating nav bar already blurs them from above. See
/// [GlassSurface] for that trade-off.
BoxDecoration profileCard({Color? border, double radius = 22}) =>
    glassDecoration(radius: radius, borderColor: border);

/// A rounded progress bar. Hand-rolled rather than a
/// [LinearProgressIndicator] so the track, fill and radius all follow the
/// palette exactly and stay identical across the three places it appears.
class ProfileProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;

  const ProfileProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: AppColors.ink.withValues(alpha: 0.09),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
            ),
          ),
        ),
      ),
    );
  }
}

/// Identity and progress in a single card: who am I, what rank am I, how far
/// through this level, and the three headline numbers.
class ProfileOverview extends StatelessWidget {
  final String avatarId;
  final String avatarPhotoPath;
  final String name;
  final String rankKey;
  final int level;
  final int pointsIntoLevel;
  final int pointsPerLevel;
  final int streak;
  final int totalPoints;
  final int storiesCompleted;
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
    required this.level,
    required this.pointsIntoLevel,
    required this.pointsPerLevel,
    required this.streak,
    required this.totalPoints,
    required this.storiesCompleted,
    required this.onAvatarTap,
    required this.onAvatarDoubleTap,
    required this.onAvatarLongPress,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: profileCard(radius: 24),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: onAvatarTap,
                onDoubleTap: onAvatarDoubleTap,
                onLongPress: onAvatarLongPress,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ProfileAvatar(
                      avatarId: avatarId,
                      photoPath: avatarPhotoPath,
                      radius: 34,
                    ),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(5),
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
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onEditName,
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: AppColors.inkFaint,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.spa_rounded,
                            size: 13,
                            color: AppColors.goldText,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              rankKey.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: AppColors.goldText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            'profile_level'.trParams({'level': '$level'}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'profile_xp'.trParams({
                              'current': '$pointsIntoLevel',
                              'total': '$pointsPerLevel',
                            }),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ProfileProgressBar(
                      value: pointsIntoLevel / pointsPerLevel,
                      color: AppColors.saffronDeep,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.ink.withValues(alpha: 0.08)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.brightOrange,
                  value: '$streak',
                  labelKey: 'stat_current_streak',
                ),
              ),
              _statDivider,
              Expanded(
                child: _MiniStat(
                  icon: Icons.star_rounded,
                  color: AppColors.goldDeep,
                  value: '$totalPoints',
                  labelKey: 'stat_total_points',
                ),
              ),
              _statDivider,
              Expanded(
                child: _MiniStat(
                  icon: Icons.auto_stories_rounded,
                  color: AppColors.softGreenDeep,
                  value: '$storiesCompleted',
                  labelKey: 'stat_stories_completed',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget get _statDivider => Container(
    width: 1,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: AppColors.ink.withValues(alpha: 0.08),
  );
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String labelKey;

  const _MiniStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.labelKey,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          labelKey.tr,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w600,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

/// One stop on the journey path. [done] and [isNext] are derived by the
/// Profile screen from progress the app already stores — this is a view of
/// existing data, not an achievement engine of its own.
class JourneyMilestone {
  final String labelKey;
  final IconData icon;
  final bool done;
  final bool isNext;

  const JourneyMilestone({
    required this.labelKey,
    required this.icon,
    required this.done,
    required this.isNext,
  });
}

/// The horizontal milestone path: circular stops joined by a line, with the
/// connector ahead of the child's position left muted.
class JourneyTimeline extends StatelessWidget {
  final List<JourneyMilestone> milestones;

  const JourneyTimeline({super.key, required this.milestones});

  static const _circle = 42.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: profileCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route_rounded, size: 18, color: AppColors.violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'profile_journey_title'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'profile_journey_subtitle'.tr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final slot = constraints.maxWidth / milestones.length;
              return Stack(
                children: [
                  // Connectors sit behind the circles, one segment per gap,
                  // each running from the centre of one stop to the next.
                  for (var i = 0; i < milestones.length - 1; i++)
                    Positioned(
                      left: slot / 2 + slot * i,
                      width: slot,
                      top: _circle / 2 - 1,
                      height: 2,
                      child: Container(
                        color: milestones[i].done
                            ? AppColors.violet.withValues(alpha: 0.55)
                            : AppColors.ink.withValues(alpha: 0.10),
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final m in milestones)
                        SizedBox(
                          width: slot,
                          child: _MilestoneStop(milestone: m),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MilestoneStop extends StatelessWidget {
  final JourneyMilestone milestone;

  const _MilestoneStop({required this.milestone});

  @override
  Widget build(BuildContext context) {
    final done = milestone.done;
    final next = milestone.isNext;

    final Color fill;
    final Color line;
    final Color glyph;
    if (done) {
      fill = AppColors.violetTint;
      line = AppColors.violet;
      glyph = AppColors.violet;
    } else if (next) {
      fill = AppColors.violet;
      line = AppColors.violet;
      glyph = AppColors.isDark ? AppColors.cream : Colors.white;
    } else {
      fill = AppColors.creamWarm;
      line = AppColors.ink.withValues(alpha: 0.12);
      glyph = AppColors.inkFaint;
    }

    return Column(
      children: [
        Container(
          width: JourneyTimeline._circle,
          height: JourneyTimeline._circle,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: line, width: next ? 2.4 : 1.6),
          ),
          child: Icon(
            done ? Icons.check_rounded : milestone.icon,
            size: 19,
            color: glyph,
          ),
        ),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            milestone.labelKey.tr,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 9.5,
              height: 1.15,
              fontWeight: done || next ? FontWeight.w800 : FontWeight.w600,
              color: done
                  ? AppColors.ink
                  : next
                  ? AppColors.violet
                  : AppColors.inkFaint,
            ),
          ),
        ),
      ],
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

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: profileCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: AppColors.softGreenDeep,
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
              color: AppColors.softGreenDeep,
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
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: read ? AppColors.softGreenDeep : AppColors.creamWarm,
        border: Border.all(
          color: read
              ? AppColors.softGreenDeep
              : isToday
              ? AppColors.softGreenDeep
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
              ? AppColors.softGreenDeep
              : AppColors.inkFaint,
        ),
      ),
    );
  }
}

/// The single closest meaningful achievement, picked by a fixed ladder in the
/// Profile screen. [hintKey] is simply the goal after this one.
class NextGoalCard extends StatelessWidget {
  final String titleKey;
  final int current;
  final int target;
  final String? hintKey;

  const NextGoalCard({
    super.key,
    required this.titleKey,
    required this.current,
    required this.target,
    this.hintKey,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: profileCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flag_rounded, size: 18, color: AppColors.saffronDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'profile_next_goal_title'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$current / $target',
                style: text.labelSmall?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            titleKey.tr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ProfileProgressBar(
            value: target <= 0 ? 1 : current / target,
            color: AppColors.saffronDeep,
          ),
          if (hintKey != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.card_giftcard_rounded,
                  size: 15,
                  color: AppColors.goldText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    hintKey!.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: AppColors.goldText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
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

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: profileCard(),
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
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
          decoration: profileCard(),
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
