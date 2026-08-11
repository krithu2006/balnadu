import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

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
            ),
            const SizedBox(height: 20),
            _StatsRow(
              storiesCompleted: storiesCompleted,
              totalPoints: totalPoints,
              streak: streak,
            ),
            const SizedBox(height: 28),
            Text(
              'badges_title'.tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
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

  const _ProfileHeader({
    required this.avatarId,
    required this.avatarPhotoPath,
    required this.name,
    required this.levelKey,
    required this.streak,
    required this.progress,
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
                  icon: const Icon(
                    Icons.settings_rounded,
                    color: AppColors.maroon,
                  ),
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
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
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
                Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: AppColors.ink.withValues(alpha: 0.4),
                ),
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

/// The child's avatar: an uploaded gallery photo if there is one, otherwise
/// the chosen preset icon. Always circular, so a rectangular photo is centre-
/// cropped to the circle rather than squashed into it.
class ProfileAvatar extends StatelessWidget {
  final String avatarId;
  final String photoPath;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.avatarId,
    required this.photoPath,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    if (photoPath.isNotEmpty) {
      return ClipOval(
        child: SizedBox.square(
          dimension: radius * 2,
          child: Image.file(
            File(photoPath),
            fit: BoxFit.cover,
            // Decode at the size drawn, not the stored 512px.
            cacheWidth: (radius * 2 * MediaQuery.devicePixelRatioOf(context))
                .round(),
            // A file that vanished under us falls back to the preset rather
            // than showing a broken-image glyph.
            errorBuilder: (_, _, _) =>
                _PresetAvatar(avatarId: avatarId, radius: radius),
          ),
        ),
      );
    }
    return _PresetAvatar(avatarId: avatarId, radius: radius);
  }
}

class _PresetAvatar extends StatelessWidget {
  final String avatarId;
  final double radius;

  const _PresetAvatar({required this.avatarId, required this.radius});

  @override
  Widget build(BuildContext context) {
    final avatar = avatarById(avatarId);
    return CircleAvatar(
      radius: radius,
      backgroundColor: avatar.color.withValues(alpha: 0.18),
      child: Icon(avatar.icon, size: radius, color: avatar.color),
    );
  }
}

void _showAvatarPicker(
  BuildContext context,
  ProgressService progress,
  String currentId,
) {
  showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'choose_avatar'.tr,
              style: Theme.of(dialogContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            // Fourteen presets is more than fits a phone dialog, so the grid
            // scrolls inside a bounded box rather than overflowing.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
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
                          Navigator.of(dialogContext).pop();
                        },
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: option.color.withValues(
                            alpha: option.id == currentId ? 0.35 : 0.15,
                          ),
                          child: Icon(
                            option.icon,
                            size: 30,
                            color: option.color,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 28),
            _GalleryUploadButton(progress: progress),
            if (progress.avatarPhotoPath.value.isNotEmpty)
              TextButton(
                onPressed: () {
                  progress.clearAvatarPhoto();
                  Navigator.of(dialogContext).pop();
                },
                child: Text(
                  'avatar_remove_photo'.tr,
                  style: const TextStyle(color: AppColors.maroon),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// "Upload from Gallery" — picks a photo, stores it, and explains itself if
/// the OS refuses rather than failing silently.
class _GalleryUploadButton extends StatefulWidget {
  final ProgressService progress;

  const _GalleryUploadButton({required this.progress});

  @override
  State<_GalleryUploadButton> createState() => _GalleryUploadButtonState();
}

class _GalleryUploadButtonState extends State<_GalleryUploadButton> {
  bool _busy = false;

  Future<void> _pick() async {
    if (_busy) return;
    setState(() => _busy = true);

    final result = await AvatarPhotoService().pickFromGallery();
    if (!mounted) return;
    setState(() => _busy = false);

    switch (result.status) {
      case AvatarPickStatus.success:
        widget.progress.setAvatarPhoto(result.path!);
        Navigator.of(context).pop();
      case AvatarPickStatus.cancelled:
        // Backing out of the picker is not a failure — say nothing.
        break;
      case AvatarPickStatus.permissionDenied:
        _toast('avatar_permission_denied'.tr);
      case AvatarPickStatus.failed:
        _toast('avatar_pick_failed'.tr);
    }
  }

  void _toast(String message) => Get.snackbar(
    'avatar_photo_title'.tr,
    message,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.maroon,
    colorText: Colors.white,
    margin: const EdgeInsets.all(14),
    borderRadius: 18,
    duration: const Duration(seconds: 3),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _busy ? null : _pick,
        icon: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.photo_library_rounded, size: 19),
        label: Text('avatar_upload_gallery'.tr),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.maroon,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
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

/// Badges on the Profile screen: what's been *won*, front and centre.
///
/// The old grid showed all sixteen at once, so an early profile was mostly
/// padlocks — the screen read as a list of things you haven't done. This
/// shows only earned badges, with the full collection one tap away for anyone
/// curious about what's left.
class _BadgesSection extends StatelessWidget {
  final Set<String> earned;

  const _BadgesSection({required this.earned});

  @override
  Widget build(BuildContext context) {
    // Iterate the catalog, not the earned set, so badges keep their defined
    // display order rather than the order they happened to unlock in.
    final unlocked = allBadges.where((b) => earned.contains(b.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'badges_earned_count'.trParams({
            'count': '${unlocked.length}',
            'total': '${allBadges.length}',
          }),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.ink.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        if (unlocked.isEmpty)
          const _NoBadgesYet()
        else
          // Wrap, not a fixed-column grid: with one or two badges a grid
          // leaves a row of empty cells, whereas this stays compact and grows
          // a row at a time.
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final def in unlocked)
                SizedBox(width: 72, child: _BadgeTile(def: def, earned: true)),
            ],
          ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _showAllBadgesSheet(context, earned),
            icon: const Icon(Icons.grid_view_rounded, size: 18),
            label: Text('badges_view_all'.tr),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown before the first badge lands, so the section reads as an invitation
/// rather than an empty shelf.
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
            color: AppColors.saffron.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          Text(
            'badges_empty'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.ink.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}

/// The whole collection, locked and unlocked together, in a bottom sheet.
void _showAllBadgesSheet(BuildContext context, Set<String> earned) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cream,
    showDragHandle: true,
    // The catalog is long enough to need scrolling on a small phone, and
    // isScrollControlled lets the sheet grow past the default half-height.
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'badges_all_title'.tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'badges_earned_count'.trParams({
                'count': '${earned.length}',
                'total': '${allBadges.length}',
              }),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.ink.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                controller: scrollController,
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
                children: [
                  for (final def in allBadges)
                    _BadgeTile(def: def, earned: earned.contains(def.id)),
                ],
              ),
            ),
          ],
        ),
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
            color: earned
                ? AppColors.saffronDeep
                : AppColors.ink.withValues(alpha: 0.4),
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
              const Icon(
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
