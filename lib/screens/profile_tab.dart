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
import '../widgets/glass.dart';
import '../widgets/profile_sections.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/star_rating.dart';
import 'home_screen.dart';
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
      final rankKey = progress.levelTitleKey;
      final streak = progress.currentStreak.value;
      final storiesCompleted = progress.storiesCompleted;
      final totalPoints = progress.totalPoints;
      final earned = progress.earnedBadgeIds.toSet();
      final history = progress.all;
      final words = progress.wordsLearned.toList();
      final hasTakenQuiz = progress.hasTakenAnyQuiz;
      final weekDays = progress.weeklyReadingDays();
      final readDaysThisWeek = progress.readingDaysThisWeek;

      final milestones = [
        JourneyMilestone(
          labelKey: 'milestone_first_story',
          icon: Icons.auto_stories_rounded,
          done: storiesCompleted >= 1,
          isNext: false,
        ),
        JourneyMilestone(
          labelKey: 'milestone_first_quiz',
          icon: Icons.quiz_rounded,
          done: hasTakenQuiz,
          isNext: false,
        ),
        JourneyMilestone(
          labelKey: 'milestone_streak_3',
          icon: Icons.local_fire_department_rounded,
          done: streak >= 3,
          isNext: false,
        ),
        JourneyMilestone(
          labelKey: 'milestone_first_badge',
          icon: Icons.workspace_premium_rounded,
          done: earned.isNotEmpty,
          isNext: false,
        ),
        JourneyMilestone(
          labelKey: 'milestone_five_stories',
          icon: Icons.local_library_rounded,
          done: storiesCompleted >= 5,
          isNext: false,
        ),
      ];
      final firstUndone = milestones.indexWhere((m) => !m.done);
      final markedMilestones = [
        for (var i = 0; i < milestones.length; i++)
          if (i == firstUndone)
            JourneyMilestone(
              labelKey: milestones[i].labelKey,
              icon: milestones[i].icon,
              done: milestones[i].done,
              isNext: true,
            )
          else
            milestones[i],
      ];

      final goal = _nextGoal(
        storiesCompleted: storiesCompleted,
        streak: streak,
        earnedCount: earned.length,
      );

      return SafeArea(
        child: ResponsiveContent(
          maxWidth: 900,
          child: ListView(
            // Bottom pad clears the floating glass nav bar the body now
            // extends behind.
            padding: const EdgeInsets.fromLTRB(
              16,
              8,
              16,
              24 + kGlassNavBarInset,
            ),
            children: [
              _ProfileTopBar(
                onSettings: () => Get.to(() => const SettingsScreen()),
                onSwitchProfile: () => showProfileSwitcherSheet(context),
                onParentZone: () => Get.to(() => const ParentGateScreen()),
              ),
              if (_showSwitchHint) ...[
                const SizedBox(height: 6),
                _SwitchProfileHint(onDismiss: _dismissSwitchHint),
              ],
              const SizedBox(height: 12),
              ProfileOverview(
                avatarId: avatarId,
                avatarPhotoPath: avatarPhoto,
                name: name,
                rankKey: rankKey,
                level: progress.level,
                pointsIntoLevel: progress.pointsIntoLevel,
                pointsPerLevel: ProgressService.pointsPerLevel,
                streak: streak,
                totalPoints: totalPoints,
                storiesCompleted: storiesCompleted,
                onAvatarTap: () =>
                    _showAvatarPicker(context, progress, avatarId, avatarPhoto),
                onAvatarDoubleTap: quickSwitchProfile,
                onAvatarLongPress: () => showProfileSwitcherSheet(context),
                onEditName: () => _showEditNameDialog(context, progress),
              ),
              const SizedBox(height: 14),
              JourneyTimeline(milestones: markedMilestones),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 420;
                  final weekly = WeeklyActivityCard(
                    days: weekDays,
                    readDays: readDaysThisWeek,
                    goal: ProgressService.weeklyReadingGoal,
                  );
                  final next = NextGoalCard(
                    titleKey: goal.titleKey,
                    current: goal.current,
                    target: goal.target,
                    hintKey: goal.hintKey,
                  );
                  if (stacked) {
                    return Column(
                      children: [weekly, const SizedBox(height: 14), next],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: weekly),
                      const SizedBox(width: 14),
                      Expanded(child: next),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              BadgeShelf(
                earned: earned,
                onViewAll: () => _showAllBadgesSheet(context, earned),
                onBadgeTap: (def, isEarned) =>
                    _showBadgeDetail(context, def, isEarned),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 420;
                  final wisdom = ProfileFeatureTile(
                    icon: Icons.menu_book_rounded,
                    color: AppColors.softGreenDeep,
                    title: 'words_learned_title'.tr,
                    subtitle: 'profile_words_subtitle'.tr,
                    value: 'profile_words_count'.trParams({
                      'count': '${words.length}',
                    }),
                    onTap: () => _showWordsSheet(context, words),
                  );
                  final readingHistory = ProfileFeatureTile(
                    icon: Icons.history_edu_rounded,
                    color: AppColors.violet,
                    title: 'profile_history_title'.tr,
                    subtitle: 'profile_history_subtitle'.tr,
                    value: history.isEmpty
                        ? 'profile_history_empty'.tr
                        : history.first.storyTitle,
                    onTap: () => _showHistorySheet(context, history),
                  );
                  if (stacked) {
                    return Column(
                      children: [
                        wisdom,
                        const SizedBox(height: 12),
                        readingHistory,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: wisdom),
                      const SizedBox(width: 12),
                      Expanded(child: readingHistory),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// A deterministic ladder: the first unmet condition wins. Mirrors the
/// journey milestones above but adds a chapter-quiz-specific step, since
/// finishing a story already implies its end-of-story quiz was taken.
class _NextGoal {
  final String titleKey;
  final int current;
  final int target;
  final String? hintKey;

  const _NextGoal({
    required this.titleKey,
    required this.current,
    required this.target,
    this.hintKey,
  });
}

_NextGoal _nextGoal({
  required int storiesCompleted,
  required int streak,
  required int earnedCount,
}) {
  if (storiesCompleted < 1) {
    return _NextGoal(
      titleKey: 'goal_first_story',
      current: storiesCompleted,
      target: 1,
      hintKey: 'goal_first_badge',
    );
  }
  if (streak < 3) {
    return _NextGoal(titleKey: 'goal_streak_3', current: streak, target: 3);
  }
  if (earnedCount < 1) {
    return const _NextGoal(titleKey: 'goal_first_badge', current: 0, target: 1);
  }
  if (storiesCompleted < 5) {
    return _NextGoal(
      titleKey: 'goal_five_stories',
      current: storiesCompleted,
      target: 5,
    );
  }
  if (earnedCount < allBadges.length) {
    return _NextGoal(
      titleKey: 'goal_all_badges',
      current: earnedCount,
      target: allBadges.length,
    );
  }
  return const _NextGoal(titleKey: 'goal_all_done', current: 1, target: 1);
}

/// Compact top bar: the Balnadu wordmark centered, with settings as the
/// primary action. Switch-profile and Parent Zone stay reachable (existing
/// functionality — the double-tap/long-press avatar gestures are the
/// discoverable path, this is the fallback for anyone who prefers a button)
/// but are visually de-emphasised so they don't compete with Settings.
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
    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      sheen: false,
      child: Row(
        children: [
          _HeaderIconButton(
            icon: Icons.switch_account_rounded,
            tooltip: 'profile_switch_title'.tr,
            muted: true,
            onTap: onSwitchProfile,
          ),
          Expanded(
            child: Text(
              'Balnadu',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.maroonDeep,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
            ),
          ),
          _HeaderIconButton(
            icon: Icons.shield_moon_outlined,
            tooltip: 'parent_zone'.tr,
            muted: true,
            onTap: onParentZone,
          ),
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
  final bool muted;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(
          icon,
          color: muted
              ? AppColors.maroon.withValues(alpha: 0.5)
              : AppColors.maroon,
          size: muted ? 19 : 22,
        ),
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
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
    try {
      await progress.setAvatarPhoto(result.path!);
    } on Exception catch (error, stackTrace) {
      debugPrint('[ProfileTab] avatar path was not accepted: $error');
      debugPrintStack(stackTrace: stackTrace);
      Get.snackbar(
        'avatar_upload_failed_title'.tr,
        'avatar_upload_failed_message'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.maroonSurface,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 18,
      );
    }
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

/// The complete badge collection, earned and unearned together, so a child
/// can see what there is to aim for. Locked badges are greyed with a
/// padlock. Unchanged from the previous Profile layout aside from being
/// triggered from the new [BadgeShelf].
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 360
                    ? 2
                    : constraints.maxWidth < 600
                    ? 3
                    : 4;
                return GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 12,
                    mainAxisExtent: constraints.maxWidth < 600 ? 146 : 150,
                  ),
                  itemCount: allBadges.length,
                  itemBuilder: (context, index) {
                    final def = allBadges[index];
                    return _BadgeTile(
                      def: def,
                      earned: earned.contains(def.id),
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
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef def;
  final bool earned;

  const _BadgeTile({required this.def, required this.earned});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 120 ? 48.0 : 56.0;
        return GestureDetector(
          onTap: () => _showBadgeDetail(context, def, earned),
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
                softWrap: true,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: earned ? AppColors.ink : AppColors.inkFaint,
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

/// The full vocabulary list, opened from the compact "Words Learned" tile.
/// Reuses [GlossaryService] and [showGlossaryPopup] exactly as the old
/// inline chip list did — only the entry point moved.
void _showWordsSheet(BuildContext context, List<String> termIds) {
  final glossary = Get.find<GlossaryService>();

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.9,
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
                    'words_learned_title'.tr,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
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
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxChipWidth),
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
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxTextWidth),
                  child: Text(
                    label,
                    softWrap: true,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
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
    );
  }
}

/// The full reading history, opened from the compact "Reading History" tile.
/// Reuses the same [StoryProgress] data and star rating the old inline list
/// showed — only the entry point moved.
void _showHistorySheet(BuildContext context, List<StoryProgress> history) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.9,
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
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.inkSoft,
                        ),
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
  );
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
