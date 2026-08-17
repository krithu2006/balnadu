import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/avatars.dart';
import '../data/badges.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../services/avatar_photo_service.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glossary_popup.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/star_rating.dart';
import '../widgets/streak_pill.dart';
import 'parent_gate_screen.dart';
import 'settings_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const _switchHintSeenKey = 'profile_switch_hint_seen_v1';

  bool _showSwitchHint = false;
  Timer? _switchHintTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSwitchHint());
  }

  Future<void> _maybeShowSwitchHint() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_switchHintSeenKey) ?? false) return;

    // Persist immediately: it is a one-time, device-level discoverability
    // hint, not a preference that should repeat for every local profile.
    await prefs.setBool(_switchHintSeenKey, true);
    if (!mounted) return;
    setState(() => _showSwitchHint = true);
    _switchHintTimer = Timer(const Duration(seconds: 5), _dismissSwitchHint);
  }

  void _dismissSwitchHint() {
    _switchHintTimer?.cancel();
    if (mounted) setState(() => _showSwitchHint = false);
  }

  @override
  void dispose() {
    _switchHintTimer?.cancel();
    super.dispose();
  }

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
      final avatarPhoto = progress.avatarPhotoPath.value;
      final name = progress.displayName;
      final levelKey = progress.levelTitleKey;
      final streak = progress.currentStreak.value;
      final storiesCompleted = progress.storiesCompleted;
      final totalPoints = progress.totalPoints;
      final earned = progress.earnedBadgeIds.toSet();
      final history = progress.all;
      final words = progress.wordsLearned.toList();

      return SafeArea(
        child: ResponsiveContent(
          maxWidth: 900,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              _ProfileHeader(
                avatarId: avatarId,
                avatarPhotoPath: avatarPhoto,
                name: name,
                levelKey: levelKey,
                streak: streak,
                progress: progress,
                showSwitchHint: _showSwitchHint,
                onDismissSwitchHint: _dismissSwitchHint,
              ),
              const SizedBox(height: 20),
              _StatsRow(
                storiesCompleted: storiesCompleted,
                totalPoints: totalPoints,
                streak: streak,
              ),
              const SizedBox(height: 28),
              _BadgesSection(earned: earned),
              const SizedBox(height: 28),
              Text(
                'words_learned_title'.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              _WordsLearned(termIds: words),
              const SizedBox(height: 28),
              Text(
                'history_title'.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              if (history.isEmpty)
                const _EmptyHistory()
              else
                ...history.map((r) => _ProgressCard(progress: r)),
            ],
          ),
        ),
      );
    });
  }
}

class _ProfileHeader extends StatelessWidget {
  final String avatarId;
  final String avatarPhotoPath;
  final String name;
  final String levelKey;
  final int streak;
  final ProgressService progress;
  final bool showSwitchHint;
  final VoidCallback onDismissSwitchHint;

  const _ProfileHeader({
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.name,
    required this.levelKey,
    required this.streak,
    required this.progress,
    required this.showSwitchHint,
    required this.onDismissSwitchHint,
  });

  @override
  Widget build(BuildContext context) {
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
              Material(
                color: AppColors.creamCard.withValues(alpha: 0.7),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'profile_switch_title'.tr,
                  icon: Icon(
                    Icons.switch_account_rounded,
                    color: AppColors.maroon,
                  ),
                  onPressed: () => showProfileSwitcherSheet(context),
                ),
              ),
              const SizedBox(width: 8),
              // Parent Zone lives here rather than the bottom nav so it
              // isn't somewhere a child taps by accident.
              Material(
                color: AppColors.creamCard.withValues(alpha: 0.55),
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
                color: AppColors.creamCard.withValues(alpha: 0.7),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'settings_title'.tr,
                  icon: Icon(Icons.settings_rounded, color: AppColors.maroon),
                  onPressed: () => Get.to(() => const SettingsScreen()),
                ),
              ),
            ],
          ),
          if (showSwitchHint) ...[
            const SizedBox(height: 7),
            _SwitchProfileHint(onDismiss: onDismissSwitchHint),
            const SizedBox(height: 5),
          ],
          GestureDetector(
            onTap: () =>
                _showAvatarPicker(context, progress, avatarId, avatarPhotoPath),
            onDoubleTap: quickSwitchProfile,
            onLongPress: () => showProfileSwitcherSheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileAvatar(
                  avatarId: avatarId,
                  photoPath: avatarPhotoPath,
                  radius: 44,
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.maroonSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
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
                Icon(Icons.edit_rounded, size: 16, color: AppColors.inkFaint),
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

class _SwitchProfileHint extends StatelessWidget {
  final VoidCallback onDismiss;

  const _SwitchProfileHint({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'profile_switch_hint'.tr,
      child: Material(
        color: AppColors.creamCard.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 4, top: 5, bottom: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.saffronDeep.withValues(alpha: 0.32),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 15,
                color: AppColors.saffronText,
              ),
              const SizedBox(width: 6),
              Text(
                'profile_switch_hint'.tr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: 'close'.tr,
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: AppColors.inkSoft,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showAvatarPicker(
  BuildContext context,
  ProgressService progress,
  String currentId,
  String currentPhotoPath,
) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        // Fourteen presets plus the upload row is taller than a phone on the
        // smallest screens, so the grid scrolls rather than overflowing.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'choose_avatar'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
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
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    option.id == currentId &&
                                        currentPhotoPath.isEmpty
                                    ? option.color
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 30,
                              backgroundColor: option.color.withValues(
                                alpha:
                                    option.id == currentId &&
                                        currentPhotoPath.isEmpty
                                    ? 0.35
                                    : 0.15,
                              ),
                              child: Icon(
                                option.icon,
                                size: 30,
                                color: option.color,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _uploadAvatarPhoto(context, progress),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.maroon,
                    side: BorderSide(
                      color: AppColors.saffron.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 20),
                  label: Text(
                    'avatar_upload'.tr,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.maroon,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Runs the gallery pick and reports anything that went wrong. Errors go
/// through `Get.snackbar` rather than the dialog's context, which is gone by
/// the time the picker returns.
Future<void> _uploadAvatarPhoto(
  BuildContext context,
  ProgressService progress,
) async {
  Navigator.of(context).pop();
  final result = await AvatarPhotoService().pickFromGallery();

  if (result.path != null) {
    progress.setAvatarPhoto(result.path!);
    return;
  }
  if (result.isCancelled) return;

  final denied = result.failure == AvatarPickFailure.permissionDenied;
  Get.snackbar(
    denied ? 'avatar_permission_title'.tr : 'avatar_upload_failed_title'.tr,
    denied ? 'avatar_permission_message'.tr : 'avatar_upload_failed_message'.tr,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.maroonSurface,
    colorText: Colors.white,
    margin: const EdgeInsets.all(16),
    borderRadius: 18,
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
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.32 : 0.1,
            ),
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
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The Profile's badge shelf. It shows only what the child has actually
/// won — a wall of grey padlocks is a poor thing to greet a beginner with —
/// and keeps the full collection one tap away behind "View All Badges".
class _BadgesSection extends StatelessWidget {
  final Set<String> earned;

  const _BadgesSection({required this.earned});

  @override
  Widget build(BuildContext context) {
    final unlocked = allBadges.where((d) => earned.contains(d.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'badges_title'.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.goldDeep.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                'badges_earned_count'.trParams({
                  'count': '${unlocked.length}',
                  'total': '${allBadges.length}',
                }),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.goldText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (unlocked.isEmpty)
          const _NoBadgesYet()
        else
          Wrap(
            spacing: 12,
            runSpacing: 16,
            children: [
              for (final def in unlocked)
                SizedBox(width: 72, child: _BadgeTile(def: def, earned: true)),
            ],
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showAllBadgesSheet(context, earned),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.maroon,
              side: BorderSide(color: AppColors.saffron.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.grid_view_rounded, size: 19),
            label: Text(
              'view_all_badges'.tr,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.maroon,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown before the first badge lands. Deliberately encouraging rather than
/// an empty grid — it tells the child where badges come from.
class _NoBadgesYet extends StatelessWidget {
  const _NoBadgesYet();

  @override
  Widget build(BuildContext context) {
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
          Icon(
            Icons.emoji_events_rounded,
            size: 34,
            color: AppColors.gold.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 8),
          Text(
            'badges_empty'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// The complete collection, earned and unearned together, so a child can see
/// what there is to aim for. Locked badges are greyed with a padlock.
void _showAllBadgesSheet(BuildContext context, Set<String> earned) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) => Column(
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'all_badges_title'.tr,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text(
                  'badges_earned_count'.trParams({
                    'count': '${earned.length}',
                    'total': '${allBadges.length}',
                  }),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.goldText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.count(
              controller: scrollController,
              crossAxisCount: 4,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              mainAxisSpacing: 16,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
              children: [
                for (final def in allBadges)
                  _BadgeTile(def: def, earned: earned.contains(def.id)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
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
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.gold, AppColors.saffronDeep],
                    )
                  : null,
              color: earned ? null : AppColors.ink.withValues(alpha: 0.08),
            ),
            child: Icon(
              earned ? def.icon : Icons.lock_rounded,
              color: earned
                  ? Colors.white
                  : AppColors.ink.withValues(alpha: 0.35),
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
              color: earned ? AppColors.ink : AppColors.inkFaint,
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
            color: earned ? AppColors.saffronDeep : AppColors.inkFaint,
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
            Icon(
              Icons.menu_book_rounded,
              size: 34,
              color: AppColors.saffron.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 8),
            Text(
              'words_learned_empty'.tr,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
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
            color: AppColors.inkSoft,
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
              Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: AppColors.softGreenDeep,
              ),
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
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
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
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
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
