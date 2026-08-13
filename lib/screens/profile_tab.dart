import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/avatars.dart';
import '../data/badges.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glossary_popup.dart';
import '../widgets/star_rating.dart';
import '../widgets/streak_pill.dart';
import 'parent_gate_screen.dart';
import 'settings_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = Get.find<ProgressService>();
    final languageService = Get.find<LanguageService>();

    return Obx(() {
      // Every reactive read for this whole subtree happens here, inside the
      // Obx closure, then flows down as plain values — child widgets reading
      // .value in their own build() would escape Obx's tracking and go stale.
      languageService.currentLocale.value;
      final avatarId = progress.avatarId.value;
      final name = progress.displayName;
      final levelKey = progress.levelTitleKey;
      final streak = progress.currentStreak.value;
      final storiesCompleted = progress.storiesCompleted;
      final totalPoints = progress.totalPoints;
      final earned = progress.earnedBadgeIds.toSet();
      final history = progress.all;
      final words = progress.wordsLearned.toList();

      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _ProfileHeader(
              avatarId: avatarId,
              name: name,
              levelKey: levelKey,
              streak: streak,
              progress: progress,
            ),
            const SizedBox(height: 20),
            _StatsRow(
              storiesCompleted: storiesCompleted,
              totalPoints: totalPoints,
              streak: streak,
            ),
            const SizedBox(height: 28),
            Text('badges_title'.tr, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            _BadgesGrid(earned: earned),
            const SizedBox(height: 28),
            Text('words_learned_title'.tr,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            _WordsLearned(termIds: words),
            const SizedBox(height: 28),
            Text('history_title'.tr, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            if (history.isEmpty)
              const _EmptyHistory()
            else
              ...history.map((r) => _ProgressCard(progress: r)),
          ],
        ),
      );
    });
  }
}

class _ProfileHeader extends StatelessWidget {
  final String avatarId;
  final String name;
  final String levelKey;
  final int streak;
  final ProgressService progress;

  const _ProfileHeader({
    required this.avatarId,
    required this.name,
    required this.levelKey,
    required this.streak,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = avatarById(avatarId);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.saffron.withValues(alpha: 0.22), AppColors.cream],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Parent Zone lives here rather than the bottom nav so it
              // isn't somewhere a child taps by accident.
              Material(
                color: Colors.white.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'parent_zone'.tr,
                  icon: Icon(
                    Icons.shield_moon_outlined,
                    color: AppColors.maroon.withValues(alpha: 0.55),
                    size: 20,
                  ),
                  onPressed: () => Get.to(() => const ParentGateScreen()),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white.withValues(alpha: 0.7),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'settings_title'.tr,
                  icon: const Icon(Icons.settings_rounded,
                      color: AppColors.maroon),
                  onPressed: () => Get.to(() => const SettingsScreen()),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => _showAvatarPicker(context, progress, avatarId),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: avatar.color.withValues(alpha: 0.18),
                  child: Icon(avatar.icon, size: 44, color: avatar.color),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _showEditNameDialog(context, progress),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(width: 6),
                Icon(Icons.edit_rounded,
                    size: 16, color: AppColors.ink.withValues(alpha: 0.4)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.maroon.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              levelKey.tr,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.maroon,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          const SizedBox(height: 12),
          StreakPill(days: streak, iconSize: 20),
        ],
      ),
    );
  }
}

void _showAvatarPicker(
    BuildContext context, ProgressService progress, String currentId) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('choose_avatar'.tr, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: [
                for (final option in avatarOptions)
                  GestureDetector(
                    onTap: () {
                      progress.setAvatar(option.id);
                      Navigator.of(context).pop();
                    },
                    child: CircleAvatar(
                      radius: 32,
                      backgroundColor: option.color.withValues(
                        alpha: option.id == currentId ? 0.35 : 0.15,
                      ),
                      child: Icon(option.icon, size: 32, color: option.color),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void _showEditNameDialog(BuildContext context, ProgressService progress) {
  final controller = TextEditingController(text: progress.childName.value);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('profile_edit_name'.tr),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: 'profile_name_hint'.tr),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        ElevatedButton(
          onPressed: () {
            progress.setChildName(controller.text);
            Navigator.of(context).pop();
          },
          child: Text('save'.tr),
        ),
      ],
    ),
  );
}

class _StatsRow extends StatelessWidget {
  final int storiesCompleted;
  final int totalPoints;
  final int streak;

  const _StatsRow({
    required this.storiesCompleted,
    required this.totalPoints,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.auto_stories_rounded,
            value: '$storiesCompleted',
            labelKey: 'stat_stories_completed',
            color: AppColors.softGreenDeep,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.star_rounded,
            value: '$totalPoints',
            labelKey: 'stat_total_points',
            color: AppColors.goldDeep,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.local_fire_department_rounded,
            value: '$streak',
            labelKey: 'stat_current_streak',
            color: AppColors.brightOrange,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String labelKey;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.labelKey,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.creamCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.maroon.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            labelKey.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.ink.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _BadgesGrid extends StatelessWidget {
  final Set<String> earned;

  const _BadgesGrid({required this.earned});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.8,
      children: [
        for (final def in allBadges)
          _BadgeTile(def: def, earned: earned.contains(def.id)),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef def;
  final bool earned;

  const _BadgeTile({required this.def, required this.earned});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showBadgeDetail(context, def, earned),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: earned
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.gold, AppColors.saffronDeep],
                    )
                  : null,
              color: earned ? null : AppColors.ink.withValues(alpha: 0.08),
            ),
            child: Icon(
              earned ? def.icon : Icons.lock_rounded,
              color: earned ? Colors.white : AppColors.ink.withValues(alpha: 0.35),
              size: 26,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            def.titleKey.tr,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: earned
                      ? AppColors.ink
                      : AppColors.ink.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

void _showBadgeDetail(BuildContext context, BadgeDef def, bool earned) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(
            earned ? def.icon : Icons.lock_rounded,
            color: earned ? AppColors.saffronDeep : AppColors.ink.withValues(alpha: 0.4),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(def.titleKey.tr)),
        ],
      ),
      content: Text(def.descriptionKey.tr),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('close'.tr),
        ),
      ],
    ),
  );
}

/// Vocabulary tracker: every glossary term the child has tapped. Tapping a
/// chip reopens that definition.
class _WordsLearned extends StatelessWidget {
  final List<String> termIds;

  const _WordsLearned({required this.termIds});

  @override
  Widget build(BuildContext context) {
    final glossary = Get.find<GlossaryService>();

    if (termIds.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
        decoration: BoxDecoration(
          color: AppColors.creamCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.saffron.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(Icons.menu_book_rounded,
                size: 34, color: AppColors.saffron.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Text(
              'words_learned_empty'.tr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink.withValues(alpha: 0.65),
                  ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'words_learned_count'.trParams({
            'count': '${termIds.length}',
            'total': '${glossary.allTerms.length}',
          }),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.ink.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in termIds)
              _WordChip(
                label: glossary.byId(id)?.term ?? id,
                onTap: () => showGlossaryPopup(id),
              ),
          ],
        ),
      ],
    );
  }
}

class _WordChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WordChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.softGreen.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.softGreen.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded,
                  size: 14, color: AppColors.softGreenDeep),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.softGreenDeep,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 48,
            color: AppColors.saffron.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 10),
          Text(
            'profile_no_progress'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.ink.withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final StoryProgress progress;

  const _ProgressCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    progress.storyTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${'score_label'.tr}: ${progress.score}/${progress.total}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.75),
                        ),
                  ),
                ],
              ),
            ),
            StarRating(stars: progress.stars, size: 22),
          ],
        ),
      ),
    );
  }
}
