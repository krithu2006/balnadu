import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'my_avatar_screen.dart';
import '../data/badges.dart';
import '../data/sample_stories.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../models/interactive_quiz.dart';
import '../data/interactive_quiz_repository.dart';
import 'interactive_quiz_screen.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glossary_popup.dart';
import '../widgets/glass.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/medal_badge.dart';
import '../widgets/profile_sections.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/star_rating.dart';
import '../widgets/spring_press_feedback.dart';
import 'parent_gate_screen.dart';
import 'settings_screen.dart';

/// "My Jain learning journey" — who the child is, how far they've come, and
/// what to do next. Every value below comes straight out of
/// [ProgressService]; this screen only decides how to lay it out.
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
    Theme.of(context); // Register color-theme changes for the whole profile.
    final progress = Get.find<ProgressService>();
    final profiles = Get.find<ProfileService>();
    final languageService = Get.find<LanguageService>();

    return Obx(() {
      // Every reactive read for this whole subtree happens here, inside the
      // Obx closure, then flows down as plain values — child widgets reading
      // .value in their own build() would escape Obx's tracking and go stale.
      languageService.currentLocale.value;
      final avatarId = progress.avatarId.value;
      final profileId = profiles.activeProfileId.value;
      final avatarPhoto = progress.avatarPhotoPath.value;
      final name = progress.displayName;
      final rankKey = progress.levelTitleKey;
      final streak = progress.currentStreak.value;
      final bestStreak = progress.longestStreak.value;
      final totalPoints = progress.totalPoints;
      final earned = progress.earnedBadgeIds.toSet();
      final pinned = progress.pinnedBadgeIds.toList();
      final history = progress.all;
      final words = progress.wordsLearned.toList();
      final weekDays = progress.weeklyReadingDays();
      final readDaysThisWeek = progress.readingDaysThisWeek;
      final favorite = _favoriteStory(progress, history);
      final favoriteStory = favorite == null
          ? 'profile_favorite_empty'.tr
          : _homeStoryTitle(favorite.storyId);
      final favoriteThumbnail = favorite == null
          ? ''
          : storyForId(favorite.storyId).coverImagePath;

      // Android's overscroll stretch filters the list into an offscreen layer,
      // changing what its glass cards sample. Keep their backdrop stable while
      // preserving the existing blur, scroll physics and local pressed states.
      return ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned.fill(child: GlassPageAtmosphere()),
              const Positioned.fill(child: ProfileLotusBackdrop()),
              ResponsiveContent(
                maxWidth: 900,
                child: ListView(
                  // A slim tail lets the final cards travel under the nav's
                  // frosted material instead of stopping above it.
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    kGlassNavContentUnderlapPadding,
                  ),
                  children: [
                    _ProfileTopBar(
                      onSettings: () => Get.to(() => const SettingsScreen()),
                      onSwitchProfile: () => showProfileSwitcherSheet(context),
                      onParentZone: () =>
                          Get.to(() => const ParentGateScreen()),
                    ),
                    if (_showSwitchHint) ...[
                      const SizedBox(height: 6),
                      _SwitchProfileHint(onDismiss: _dismissSwitchHint),
                    ],
                    const SizedBox(height: 12),
                    ProfileOverview(
                      avatarStage: progress.avatarStage,
                      avatarId: avatarId,
                      avatarPhotoPath: avatarPhoto,
                      profileId: profileId,
                      name: name,
                      rankKey: rankKey,
                      streak: streak,
                      bestStreak: bestStreak,
                      totalPoints: totalPoints,
                      favoriteStory: favoriteStory,
                      favoriteThumbnail: favoriteThumbnail,
                      onAvatarTap: () => Get.to(() => const MyAvatarScreen()),
                      onEditAvatar: () => Get.to(() => const MyAvatarScreen()),
                      onAvatarDoubleTap: quickSwitchProfile,
                      onAvatarLongPress: () =>
                          showProfileSwitcherSheet(context),
                      onEditName: () => _showEditNameDialog(context, progress),
                    ),
                    const SizedBox(height: 14),
                    WeeklyActivityCard(
                      days: weekDays,
                      readDays: readDaysThisWeek,
                      goal: ProgressService.weeklyReadingGoal,
                    ),
                    const SizedBox(height: 14),
                    BadgeShelf(
                      earned: earned,
                      pinned: pinned,
                      onViewAll: () => _showAllBadgesSheet(context, progress),
                      onBadgeTap: (def, isEarned) =>
                          _showBadgeDetail(context, progress, def, isEarned),
                    ),
                    const SizedBox(height: 14),
                    ProfileFeatureList(
                      wordsCount: words.length,
                      historyStatus: history.isEmpty
                          ? 'profile_history_empty'.tr
                          : storyForId(history.first.storyId).title,
                      onWordsTap: () => _showWordsSheet(context, words),
                      onHistoryTap: () => _showHistorySheet(context, history),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// Favorite = the completed story with the most cumulative reader time.
/// Ties prefer the most recently completed story. Both signals are existing,
/// profile-scoped reading data; this view never records new history.
StoryProgress? _favoriteStory(
  ProgressService progress,
  List<StoryProgress> history,
) {
  if (history.isEmpty) return null;
  final ranked = [...history]
    ..sort((a, b) {
      final time = progress
          .readingSecondsFor(b.storyId)
          .compareTo(progress.readingSecondsFor(a.storyId));
      return time != 0 ? time : b.completedAt.compareTo(a.completedAt);
    });
  return ranked.first;
}

String _homeStoryTitle(String storyId) => storyForId(storyId).title;

/// Mockup-matched header: centered title ornament with three independent
/// liquid-glass controls for profile switching, Parent Zone, and Settings.
class _ProfileTopBar extends StatelessWidget {
  final VoidCallback onSettings;
  final VoidCallback onSwitchProfile;
  final VoidCallback onParentZone;

  const _ProfileTopBar({
    required this.onSettings,
    required this.onSwitchProfile,
    required this.onParentZone,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('profile_compact_header'),
      height: 66,
      child: Row(
        children: [
          _HeaderIconButton(
            icon: Icons.group_rounded,
            showChevron: true,
            tooltip: 'profile_switch_title'.tr,
            onTap: onSwitchProfile,
          ),
          Expanded(
            child: Text(
              'profile_title'.tr,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.maroonDeep,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
            ),
          ),
          _HeaderIconButton(
            icon: Icons.verified_user_outlined,
            tooltip: 'parent_zone'.tr,
            onTap: onParentZone,
          ),
          const SizedBox(width: 8),
          _HeaderIconButton(
            icon: Icons.settings_rounded,
            tooltip: 'settings_title'.tr,
            onTap: onSettings,
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showChevron;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    return SpringPressFeedback(
      child: GlassSurface(
        blurSigma: AppColors.glassBlur,
        borderRadius: BorderRadius.circular(28),
        fill: AppColors.glassFillStrong,
        boxShadow: AppColors.glassShadowLifted,
        child: SizedBox.square(
          dimension: 48,
          child: IconButton(
            tooltip: tooltip,
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.goldText, size: 22),
                if (showChevron) ...[
                  const SizedBox(width: 1),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.goldText,
                    size: 15,
                  ),
                ],
              ],
            ),
            onPressed: onTap,
            padding: EdgeInsets.zero,
          ),
        ),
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
      child: GlassSurface(
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.only(left: 12, right: 4, top: 5, bottom: 5),
        border: Border.all(
          color: AppColors.saffronDeep.withValues(alpha: 0.32),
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
            Flexible(
              child: Text(
                'profile_switch_hint'.tr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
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
    );
  }
}

void _showEditNameDialog(BuildContext context, ProgressService progress) {
  final controller = TextEditingController(text: progress.childName.value);
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlassSurface(
          key: const ValueKey('profile-edit-name-glass'),
          blurSigma: AppColors.isDark ? AppColors.glassBlurOverlay : 0,
          fill: AppColors.isDark
              ? AppColors.glassFillStrong
              : AppColors.creamCard.withValues(alpha: .97),
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
          boxShadow: AppColors.glassShadowLifted,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'profile_edit_name'.tr,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.maroonDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'profile_name_hint'.tr,
                  filled: true,
                  fillColor: AppColors.glassFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.glassBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.glassBorder),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('cancel'.tr),
                    ),
                    FilledButton(
                      onPressed: () {
                        progress.setChildName(controller.text);
                        Navigator.of(context).pop();
                      },
                      child: Text('save'.tr),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Dense glass for tall, scrollable Profile overlays. Avoids a full-height
/// backdrop blur while retaining the same rim, sheen and palette as cards.
class _ProfileGlassSheet extends StatelessWidget {
  final Widget child;

  const _ProfileGlassSheet({required this.child});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: GlassSurface(
      key: const ValueKey('profile-glass-sheet'),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      fill: AppColors.creamCard.withValues(alpha: AppColors.isDark ? .94 : .97),
      boxShadow: AppColors.glassShadowLifted,
      child: SafeArea(top: false, child: child),
    ),
  );
}

/// The complete badge collection and the editor for the Profile's three
/// featured slots. Earned medals toggle in place; locked ones explain how to
/// earn them.
void _showAllBadgesSheet(BuildContext context, ProgressService progress) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => Obx(() {
      final earned = progress.earnedBadgeIds.toSet();
      final pinned = progress.pinnedBadgeIds.toSet();
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.76,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (context, scrollController) => _ProfileGlassSheet(
          child: Column(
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'profile_badge_pinned_count'.trParams({
                            'count': '${pinned.length}',
                            'total': '${ProgressService.maxPinnedBadges}',
                          }),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: AppColors.goldText,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Text(
                          'badges_earned_count'.trParams({
                            'count': '${earned.length}',
                            'total': '${allBadges.length}',
                          }),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.inkFaint),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 7, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'profile_badge_sheet_hint'.tr,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 360
                        ? 2
                        : constraints.maxWidth < 600
                        ? 3
                        : 4;
                    final textGrowth =
                        MediaQuery.textScalerOf(context).scale(16) - 16;
                    return GridView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 12,
                        mainAxisExtent:
                            (constraints.maxWidth < 600 ? 166.0 : 170.0) +
                            (textGrowth > 0 ? textGrowth * 3 : 0.0),
                      ),
                      itemCount: allBadges.length,
                      itemBuilder: (context, index) {
                        final def = allBadges[index];
                        final isEarned = earned.contains(def.id);
                        final isPinned = pinned.contains(def.id);
                        return _BadgeTile(
                          def: def,
                          earned: isEarned,
                          pinned: isPinned,
                          onTap: () {
                            if (!isEarned) {
                              _showBadgeDetail(context, progress, def, false);
                              return;
                            }
                            final changed = progress.togglePinnedBadge(def.id);
                            if (!changed && !isPinned) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('profile_badge_pin_limit'.tr),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          onLongPress: () => _showBadgeDetail(
                            context,
                            progress,
                            def,
                            isEarned,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }),
  );
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef def;
  final bool earned;
  final bool pinned;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BadgeTile({
    required this.def,
    required this.earned,
    required this.pinned,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 120 ? 58.0 : 66.0;
        return SpringPressFeedback(
          child: GestureDetector(
            key: ValueKey('all_badges_tile_${def.id}'),
            onTap: onTap,
            onLongPress: onLongPress,
            child: GlassSurface(
              blurSigma: 0,
              borderRadius: BorderRadius.circular(20),
              fill: earned
                  ? AppColors.glassFillStrong
                  : AppColors.glassFill.withValues(alpha: .65),
              border: Border.all(
                color: pinned
                    ? AppColors.goldDeep.withValues(alpha: .46)
                    : AppColors.glassBorder,
              ),
              boxShadow: pinned ? AppColors.glassShadow : const [],
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MedalBadge(
                    badge: def,
                    earned: earned,
                    pinned: pinned,
                    size: iconSize,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    def.titleKey.tr,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: earned ? AppColors.ink : AppColors.inkFaint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    earned
                        ? (pinned
                              ? 'profile_badge_pinned'.tr
                              : 'profile_badge_tap_to_pin'.tr)
                        : 'profile_badge_locked'.tr,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: pinned ? AppColors.goldText : AppColors.inkFaint,
                      fontWeight: pinned ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

void _showBadgeDetail(
  BuildContext context,
  ProgressService progress,
  BadgeDef def,
  bool earned,
) {
  showDialog<void>(
    context: context,
    builder: (context) => Obx(() {
      final pinned = progress.pinnedBadgeIds.contains(def.id);
      final hasOpenSlot =
          progress.pinnedBadgeIds.length < ProgressService.maxPinnedBadges;
      final showPinAction = earned && (pinned || hasOpenSlot);

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GlassSurface(
            key: const ValueKey('badge_detail_glass'),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            blurSigma: AppColors.isDark ? AppColors.glassBlurOverlay : 0,
            fill: AppColors.isDark
                ? AppColors.glassFillStrong
                : AppColors.creamCard.withValues(alpha: .97),
            boxShadow: AppColors.glassShadowLifted,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MedalBadge(
                      badge: def,
                      earned: earned,
                      pinned: pinned,
                      size: 58,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        def.titleKey.tr,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  def.descriptionKey.tr,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkSoft,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SpringPressFeedback.builder(
                        builder: (context, states) => TextButton(
                          statesController: states,
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text('close'.tr),
                        ),
                      ),
                      if (showPinAction)
                        SpringPressFeedback.builder(
                          builder: (context, states) => FilledButton.tonalIcon(
                            key: ValueKey(
                              pinned
                                  ? 'badge_detail_unpin'
                                  : 'badge_detail_pin',
                            ),
                            statesController: states,
                            style: FilledButton.styleFrom(
                              backgroundColor: Color.alphaBlend(
                                AppColors.gold.withValues(alpha: .12),
                                AppColors.glassFillStrong,
                              ),
                              foregroundColor: AppColors.goldText,
                              side: BorderSide(
                                color: AppColors.goldDeep.withValues(alpha: .3),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () => progress.togglePinnedBadge(def.id),
                            icon: Icon(
                              pinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin_rounded,
                              size: 18,
                            ),
                            label: Text(
                              pinned
                                  ? 'profile_badge_unpin'.tr
                                  : 'profile_badge_pin'.tr,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }),
  );
}

/// The full vocabulary list, opened from the compact "Words Learned" tile.
/// Reuses [GlossaryService] and [showGlossaryPopup] exactly as the old
/// inline chip list did — only the entry point moved.
void _showWordsSheet(BuildContext context, List<String> termIds) {
  final glossary = Get.find<GlossaryService>();

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      builder: (context, scrollController) => _ProfileGlassSheet(
        child: Column(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'words_learned_title'.tr,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'words_learned_count'.trParams({
                      'count': '${termIds.length}',
                      'total': '${glossary.allTerms.length}',
                    }),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: termIds.isEmpty
                  ? ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        const SizedBox(height: 30),
                        Icon(
                          Icons.menu_book_rounded,
                          size: 40,
                          color: AppColors.saffron.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'words_learned_empty'.tr,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.inkSoft),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: Wrap(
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
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WordChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WordChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final maxChipWidth = MediaQuery.sizeOf(context).width - 40;
    final maxTextWidth = (maxChipWidth - 48).clamp(80.0, double.infinity);
    return SpringPressFeedback.builder(
      builder: (context, states) => GlassSurface(
        blurSigma: 0,
        borderRadius: BorderRadius.circular(20),
        fill: Color.alphaBlend(
          AppColors.softGreen.withValues(alpha: .10),
          AppColors.glassFill,
        ),
        border: Border.all(
          color: AppColors.softGreenDeep.withValues(alpha: .32),
        ),
        boxShadow: const [],
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            statesController: states,
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxChipWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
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
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxTextWidth),
                      child: Text(
                        label,
                        softWrap: true,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.softGreenDeep,
                              fontWeight: FontWeight.w700,
                            ),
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
  }
}

/// The full reading history, opened from the compact "Reading History" tile.
/// Reuses the same [StoryProgress] data and star rating the old inline list
/// showed — only the entry point moved.
void _showHistorySheet(BuildContext context, List<StoryProgress> history) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      builder: (context, scrollController) => _ProfileGlassSheet(
        child: Column(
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
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'profile_history_title'.tr,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: history.isEmpty
                  ? ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        const SizedBox(height: 30),
                        Icon(
                          Icons.menu_book_rounded,
                          size: 44,
                          color: AppColors.saffron.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'profile_no_progress'.tr,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.inkSoft),
                        ),
                      ],
                    )
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        for (final r in history) _ProgressCard(progress: r),
                      ],
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  final StoryProgress progress;

  const _ProgressCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassSurface(
        blurSigma: 0,
        borderRadius: BorderRadius.circular(22),
        fill: AppColors.glassFillStrong,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _homeStoryTitle(progress.storyId),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${'score_label'.tr}: ${progress.score}/${progress.total}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                StarRating(stars: progress.stars, size: 22),
              ],
            ),
            for (final variant in QuizVariant.values)
              if (progress.quizVariants[quizVariantId(
                    progress.storyId,
                    variant,
                  )]
                  case final result?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'iq_${variant.name}'.tr,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        'iq_latest_best'.trParams({
                          'latest': '${result.latestScore}',
                          'best': '${result.bestScore}',
                        }),
                      ),
                      TextButton(
                        onPressed: () => Get.to(
                          () => QuizReviewScreen(
                            storyId: progress.storyId,
                            variant: variant,
                            answers: result.answers,
                          ),
                        ),
                        child: Text('iq_review'.tr),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
