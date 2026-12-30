import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'my_avatar_screen.dart';
import '../data/badges.dart';
import '../data/sample_stories.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../models/interactive_quiz.dart';
import '../models/quiz_variant_progress.dart';
import '../data/interactive_quiz_repository.dart';
import 'interactive_quiz_screen.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/glossary_popup.dart';
import '../widgets/glass.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/medal_badge.dart';
import '../widgets/profile_sections.dart';
import '../widgets/profile_glass_dialog.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/star_rating.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/jain_heritage.dart';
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
          bottom: false,
          child: Stack(
            children: [
              const Positioned.fill(
                child: GlassPageAtmosphere(
                  ornament: JainHeritage(HeritageFamily.shilpakala),
                ),
              ),
              ResponsiveContent(
                maxWidth: 900,
                child: SizedBox.expand(
                  key: const ValueKey('profile_scroll_viewport'),
                  child: CustomScrollView(
                    key: const ValueKey('profile_main_scroll'),
                    // At either edge the header must stay at the safe-area origin.
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      // The pinned sliver reserves its natural height at rest,
                      // then paints above the list as cards scroll behind it.
                      PinnedHeaderSliver(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: _ProfileTopBar(
                            onSettings: () =>
                                Get.to(() => const SettingsScreen()),
                            onSwitchProfile: (origin) =>
                                showProfileSwitcherSheet(
                                  origin,
                                  anchored: true,
                                ),
                            onParentZone: () =>
                                Get.to(() => const ParentGateScreen()),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          kGlassNavContentUnderlapPadding +
                              GlassNavCluster.bottomSystemClearance(context),
                        ),
                        sliver: SliverList.list(
                          children: [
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
                              onAvatarTap: () =>
                                  Get.to(() => const MyAvatarScreen()),
                              onEditAvatar: () =>
                                  Get.to(() => const MyAvatarScreen()),
                              onAvatarDoubleTap: quickSwitchProfile,
                              onAvatarLongPress: () =>
                                  showProfileSwitcherSheet(context),
                              onEditName: () =>
                                  _showEditNameDialog(context, progress),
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
                              onViewAll: () =>
                                  _showAllBadgesSheet(context, progress),
                              onBadgeTap: (def, isEarned) => _showBadgeDetail(
                                context,
                                progress,
                                def,
                                isEarned,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ProfileFeatureList(
                              wordsCount: words.length,
                              historyStatus: history.isEmpty
                                  ? 'profile_history_empty'.tr
                                  : _homeStoryTitle(history.first.storyId),
                              onWordsTap: () => _showWordsSheet(context, words),
                              onHistoryTap: () =>
                                  _showHistorySheet(context, history),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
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

String _homeStoryTitle(String storyId) => storyForId(storyId).displayTitle;

class _ProfileTopBar extends StatelessWidget {
  final VoidCallback onSettings;
  final ValueChanged<BuildContext> onSwitchProfile;
  final VoidCallback onParentZone;

  const _ProfileTopBar({
    required this.onSettings,
    required this.onSwitchProfile,
    required this.onParentZone,
  });

  @override
  Widget build(BuildContext context) {
    final divider = SizedBox(
      height: 22,
      child: VerticalDivider(
        width: 1,
        thickness: 1,
        color: AppColors.ink.withValues(alpha: .13),
      ),
    );

    return Row(
      key: const ValueKey('profile_compact_header'),
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: IgnorePointer(
              child: Semantics(
                header: true,
                child: Text(
                  'profile_title'.tr,
                  key: const ValueKey('profile_header_title'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.ink,
                    shadows: LiquidNavigationGlass.foregroundShadows(context),
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GlassSurface(
          lens: Lens.navigation,
          key: const ValueKey('profile_action_dock'),
          borderRadius: BorderRadius.circular(30),
          blurSigma: 4,
          sheen: false,
          fill: AppColors.creamCard.withValues(alpha: .055),
          border: Border.all(
            color: AppColors.glassSpecular.withValues(alpha: .25),
            width: .7,
          ),
          boxShadow: const [],
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(
                builder: (origin) => _HeaderIconButton(
                  tooltip: 'profile_switch_title'.tr,
                  onTap: () => onSwitchProfile(origin),
                  icon: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.group_rounded, size: 22),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 14),
                    ],
                  ),
                ),
              ),
              divider,
              _HeaderIconButton(
                tooltip: 'profile_parent_control'.tr,
                onTap: onParentZone,
                icon: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 24),
                    Icon(Icons.person_rounded, size: 13),
                  ],
                ),
              ),
              divider,
              _HeaderIconButton(
                tooltip: 'settings_title'.tr,
                onTap: onSettings,
                icon: const Icon(Icons.settings_rounded, size: 22),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final Widget icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        type: MaterialType.transparency,
        child: IconButton(
          tooltip: tooltip,
          statesController: states,
          onPressed: () {
            requestAcceptedLightHaptic();
            onTap();
          },
          enableFeedback: false,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          color: AppColors.ink,
          style: ButtonStyle(
            overlayColor: WidgetStateProperty.resolveWith((states) {
              final sheen = AppColors.glassSpecular;
              if (states.contains(WidgetState.pressed)) {
                return sheen.withValues(alpha: .30);
              }
              if (states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)) {
                return sheen.withValues(alpha: .16);
              }
              return null;
            }),
          ),
          icon: ExcludeSemantics(
            child: IconTheme.merge(
              data: IconThemeData(
                shadows: LiquidNavigationGlass.foregroundShadows(context),
              ),
              child: icon,
            ),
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
        lens: Lens.button,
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
  final route = showProfileGlassDialog<void>(
    context: context,
    maxWidth: 420,
    builder: (dialogContext) => Padding(
      key: const ValueKey('profile-edit-name-glass'),
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'profile_edit_name'.tr,
            style: Theme.of(dialogContext).textTheme.titleLarge?.copyWith(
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
              fillColor: AppColors.glassFill.withValues(alpha: .5),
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
                  onPressed: () =>
                      Navigator.of(dialogContext, rootNavigator: true).pop(),
                  child: Text('cancel'.tr),
                ),
                FilledButton(
                  onPressed: () {
                    progress.setChildName(controller.text);
                    Navigator.of(dialogContext, rootNavigator: true).pop();
                  },
                  child: Text('save'.tr),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  unawaited(route.whenComplete(controller.dispose));
}

class _ProfileDialogCloseButton extends StatelessWidget {
  const _ProfileDialogCloseButton();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'close'.tr,
    icon: const Icon(Icons.close_rounded),
    color: AppColors.inkSoft,
    onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
  );
}

/// The complete badge collection and the editor for the Profile's three
/// featured slots. Earned medals toggle in place; locked ones explain how to
/// earn them.
void _showAllBadgesSheet(BuildContext context, ProgressService progress) {
  showProfileGlassDialog<void>(
    context: context,
    maxWidth: 680,
    builder: (dialogContext) => Obx(() {
      final earned = progress.earnedBadgeIds.toSet();
      final pinned = progress.pinnedBadgeIds.toSet();
      final media = MediaQuery.of(dialogContext);
      final usableHeight =
          media.size.height - media.padding.vertical - media.viewInsets.bottom;
      return SizedBox(
        key: const ValueKey('profile-all-badges-content'),
        height: math.min(620, usableHeight * .74),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'all_badges_title'.tr,
                      maxLines: 2,
                      style: Theme.of(dialogContext).textTheme.titleLarge,
                    ),
                  ),
                  const _ProfileDialogCloseButton(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    Text(
                      'profile_badge_pinned_count'.trParams({
                        'count': '${pinned.length}',
                        'total': '${ProgressService.maxPinnedBadges}',
                      }),
                      style: Theme.of(dialogContext).textTheme.labelMedium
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
                      style: Theme.of(dialogContext).textTheme.labelSmall
                          ?.copyWith(color: AppColors.inkFaint),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 7, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'profile_badge_sheet_hint'.tr,
                  style: Theme.of(
                    dialogContext,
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
                      MediaQuery.textScalerOf(dialogContext).scale(16) - 16;
                  return GridView.builder(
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
                            _showBadgeDetail(
                              dialogContext,
                              progress,
                              def,
                              false,
                            );
                            return;
                          }
                          final changed = progress.togglePinnedBadge(def.id);
                          if (!changed && !isPinned) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text('profile_badge_pin_limit'.tr),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        onLongPress: () => _showBadgeDetail(
                          dialogContext,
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
              lens: Lens.card,
              blurSigma: 0,
              sheen: false,
              borderRadius: BorderRadius.circular(20),
              fill: AppColors.creamCard.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? (earned ? .42 : .28)
                    : (earned ? .26 : .15),
              ),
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
                      color: AppColors.ink,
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
                      color: AppColors.ink,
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

Future<void> _showBadgeDetail(
  BuildContext context,
  ProgressService progress,
  BadgeDef def,
  bool earned, {
  Widget Function(Widget)? protect,
}) async {
  Widget detail(BuildContext dialogContext) => Obx(() {
    final pinned = progress.pinnedBadgeIds.contains(def.id);
    final hasOpenSlot =
        progress.pinnedBadgeIds.length < ProgressService.maxPinnedBadges;
    final showPinAction = earned && (pinned || hasOpenSlot);

    return Padding(
      key: const ValueKey('badge_detail_glass'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MedalBadge(badge: def, earned: earned, pinned: pinned, size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  def.titleKey.tr,
                  style: Theme.of(dialogContext).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            def.descriptionKey.tr,
            style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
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
                    onPressed: () =>
                        Navigator.of(dialogContext, rootNavigator: true).pop(),
                    child: Text('close'.tr),
                  ),
                ),
                if (showPinAction)
                  SpringPressFeedback.builder(
                    builder: (context, states) => FilledButton.tonalIcon(
                      key: ValueKey(
                        pinned ? 'badge_detail_unpin' : 'badge_detail_pin',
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
    );
  });

  await showProfileGlassDialog<void>(
    context: context,
    maxWidth: 420,
    builder: (context) {
      final child = detail(context);
      return protect?.call(child) ?? child;
    },
  );
}

/// Opens the existing earned badge detail for a validated inbox destination.
Future<void> showInboxBadge(
  BuildContext context,
  BadgeDef badge,
  Widget Function(Widget) protect,
) {
  final progress = Get.find<ProgressService>();
  if (!progress.earnedBadgeIds.contains(badge.id)) return Future.value();
  return _showBadgeDetail(context, progress, badge, true, protect: protect);
}

/// The full vocabulary list, opened from the compact "Words Learned" tile.
/// Reuses [GlossaryService] and [showGlossaryPopup] exactly as the old
/// inline chip list did — only the entry point moved.
void _showWordsSheet(BuildContext context, List<String> termIds) {
  final glossary = Get.find<GlossaryService>();
  showProfileGlassDialog<void>(
    context: context,
    builder: (dialogContext) {
      final media = MediaQuery.of(dialogContext);
      final usableHeight =
          media.size.height - media.padding.vertical - media.viewInsets.bottom;
      final listLimit = math.min(450.0, math.max(120.0, usableHeight * .55));
      return Padding(
        key: const ValueKey('profile-words-content'),
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'words_learned_title'.tr,
                        style: Theme.of(dialogContext).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'words_learned_count'.trParams({
                          'count': '${termIds.length}',
                          'total': '${glossary.allTerms.length}',
                        }),
                        style: Theme.of(dialogContext).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                const _ProfileDialogCloseButton(),
              ],
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: listLimit),
              child: termIds.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 40,
                            color: AppColors.saffron.withValues(alpha: .6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'words_learned_empty'.tr,
                            textAlign: TextAlign.center,
                            style: Theme.of(dialogContext).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      key: const ValueKey('profile-words-scroll'),
                      primary: false,
                      physics: const ClampingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 4),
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
            ),
          ],
        ),
      );
    },
  );
}

class _WordChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WordChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Account for the centered dialog's screen inset and content padding.
    final maxChipWidth = (MediaQuery.sizeOf(context).width - 88).clamp(
      160.0,
      464.0,
    );
    final maxTextWidth = (maxChipWidth - 48).clamp(80.0, double.infinity);
    return SpringPressFeedback.builder(
      builder: (context, states) => GlassSurface(
        lens: Lens.button,
        blurSigma: 0,
        borderRadius: BorderRadius.circular(20),
        fill: Color.alphaBlend(
          AppColors.softGreen.withValues(alpha: .10),
          AppColors.creamCard.withValues(
            alpha: Theme.of(context).brightness == Brightness.dark ? .50 : .38,
          ),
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
  showProfileGlassDialog<void>(
    context: context,
    builder: (dialogContext) {
      final media = MediaQuery.of(dialogContext);
      final usableHeight =
          media.size.height - media.padding.vertical - media.viewInsets.bottom;
      final listLimit = math.min(500.0, math.max(150.0, usableHeight * .6));
      return Padding(
        key: const ValueKey('profile-history-content'),
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'profile_history_title'.tr,
                    style: Theme.of(dialogContext).textTheme.titleLarge,
                  ),
                ),
                const _ProfileDialogCloseButton(),
              ],
            ),
            const SizedBox(height: 10),
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 44,
                      color: AppColors.saffron.withValues(alpha: .6),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'profile_no_progress'.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        dialogContext,
                      ).textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
                    ),
                  ],
                ),
              )
            else if (history.length <= 2)
              for (final entry in history) _ProgressCard(progress: entry)
            else
              SizedBox(
                height: listLimit,
                child: ListView.builder(
                  key: const ValueKey('profile-history-scroll'),
                  primary: false,
                  padding: const EdgeInsets.only(right: 8, bottom: 4),
                  itemCount: history.length,
                  itemBuilder: (context, index) =>
                      _ProgressCard(progress: history[index]),
                ),
              ),
          ],
        ),
      );
    },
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
        lens: Lens.card,
        blurSigma: 0,
        borderRadius: BorderRadius.circular(22),
        fill: AppColors.creamCard.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? .52 : .40,
        ),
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
                        '${'iq_progression_label'.tr} · ${progress.score}/${progress.total}',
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
            for (final entry in progress.quizVariants.entries)
              if (isClassicQuizHistory(entry.key))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    "${'iq_classic_history'.tr}\n${'iq_latest_best_total'.trParams({'latest': '${entry.value.latestScore}', 'best': '${entry.value.bestScore}', 'total': '${entry.value.total}'})}",
                  ),
                ),
            for (final variant in QuizVariant.values)
              for (final key in quizHistoryKeys(progress.storyId, variant))
                if (progress.quizVariants[key] case final result?)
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
                          (result.total == 100
                                  ? 'iq_latest_best'
                                  : 'iq_latest_best_total')
                              .trParams({
                                'latest': '${result.latestScore}',
                                'best': '${result.bestScore}',
                                'total': '${result.total}',
                              }),
                        ),
                        Text(
                          'iq_latest_percentage'.trParams({
                            'percent':
                                '${quizResultPercentage(result.latestScore, result.total)}',
                          }),
                        ),
                        if (result.answers.isNotEmpty)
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
