import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../data/sample_stories.dart';
import '../data/badges.dart';
import '../models/story.dart';
import '../models/story_progress.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import 'story_detail_screen.dart';
import '../widgets/star_rating.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/glass.dart';
import '../widgets/story_image.dart';

/// The readable stories, in Home/Search order. Kept local to this screen
/// rather than pulled from `allStories()` so the per-story cards have a
/// fixed, predictable order regardless of how the library is sorted.
const List<String> _storyIds = ['bahubali', 'shravanabelagola', 'parshvanath'];

/// Parent-facing dashboard. Deliberately denser and more information-heavy
/// than the child screens — tighter spacing, tabular numbers, no confetti —
/// while still using the app's real saffron/maroon/cream identity (and its
/// warm dark-charcoal/amber counterpart) instead of a bespoke cool palette.
/// That "grown-up" character comes from density and restraint, not from
/// abandoning the app's own colours.
class FamilyDashboardScreen extends StatelessWidget {
  const FamilyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Color selection can change without a brightness flip.
    final progress = Get.find<ProgressService>();
    final parent = Get.find<ParentService>();
    final profiles = Get.find<ProfileService>();
    final theme = Get.find<AppThemeService>();

    return Obx(() {
      theme.isDark.value; // repaint this screen when the palette flips
      final limit = parent.dailyLimitMinutes.value;
      final quietHoursEnabled = parent.quietHoursEnabled.value;
      final quietHoursStart = parent.quietHoursStart.value;
      final quietHoursEnd = parent.quietHoursEnd.value;
      final pinLockEnabled = parent.pinLockEnabled.value;
      // Touched so the story breakdown rebuilds when its time changes.
      progress.readingSecondsByStory.length;
      profiles.activeProfileId.value;
      final allProfiles = profiles.profiles.toList();
      final activeProfile = profiles.activeProfile;
      final startedStoryIds = _storyIds
          .where((storyId) => _storyStarted(progress, storyId))
          .toList();

      return Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: ResponsiveContent(
            maxWidth: 900,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                const _FamilyDashboardTopBar(),
                _Panel(
                  child: Row(
                    children: [
                      ProfileAvatar(
                        avatarId: activeProfile.avatarId,
                        photoPath: activeProfile.avatarPhotoPath,
                        radius: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: activeProfile.id,
                            isExpanded: true,
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.maroon,
                            ),
                            items: [
                              for (final profile in allProfiles)
                                DropdownMenuItem(
                                  value: profile.id,
                                  child: Text(
                                    profile.name.trim().isEmpty
                                        ? 'default_child_name'.tr
                                        : profile.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                            onChanged: (id) {
                              if (id != null) profiles.switchProfile(id);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _StoryProgressHeader(progress: progress),
                if (startedStoryIds.isEmpty)
                  _StoryProgressEmptyState()
                else
                  for (final storyId in startedStoryIds) ...[
                    _StoryProgressCard(storyId: storyId, progress: progress),
                    if (storyId != startedStoryIds.last)
                      const SizedBox(height: 10),
                  ],

                const SizedBox(height: 22),
                _SectionLabel('dash_controls'.tr),
                _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DailyReadingTarget(
                        childName: progress.displayName,
                        limit: limit,
                        onSelected: parent.setDailyLimitMinutes,
                      ),
                      Divider(height: 28, color: _divider),
                      _QuietHoursControl(
                        enabled: quietHoursEnabled,
                        startMinutes: quietHoursStart,
                        endMinutes: quietHoursEnd,
                        onEnabledChanged: parent.setQuietHoursEnabled,
                        onEditRange: () => _pickQuietHours(context, parent),
                      ),
                      Divider(height: 28, color: _divider),
                      _ParentControlRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'parent_pin_lock_title'.tr,
                        subtitle: 'parent_pin_lock_subtitle'.tr,
                        value: pinLockEnabled,
                        onChanged: (enabled) async {
                          if (!enabled) {
                            await parent.setPinLockEnabled(false);
                            return;
                          }
                          final pin = await _promptForPin(context);
                          if (pin == null) return;
                          await parent.setPin(pin);
                          await parent.setPinLockEnabled(true);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _shareProgressReport(progress),
                    icon: const Icon(Icons.ios_share_rounded, size: 19),
                    label: Text('dash_share_report_button'.tr),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  static Future<void> _pickQuietHours(
    BuildContext context,
    ParentService parent,
  ) async {
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: parent.quietHoursStart.value ~/ 60,
        minute: parent.quietHoursStart.value % 60,
      ),
      helpText: 'quiet_hours_start_picker'.tr,
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: parent.quietHoursEnd.value ~/ 60,
        minute: parent.quietHoursEnd.value % 60,
      ),
      helpText: 'quiet_hours_end_picker'.tr,
    );
    if (end == null) return;
    await parent.setQuietHoursRange(
      start: start.hour * 60 + start.minute,
      end: end.hour * 60 + end.minute,
    );
  }

  static Future<String?> _promptForPin(BuildContext context) async {
    final controller = TextEditingController();
    final result = await Get.dialog<String>(
      AlertDialog(
        backgroundColor: AppColors.creamCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('parent_pin_create_title'.tr),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'pin_new_label'.tr,
            counterText: '',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
          ElevatedButton(
            onPressed: () {
              final pin = controller.text;
              if (pin.length != 4) return;
              Get.back(result: pin);
            },
            child: Text('pin_set_button'.tr),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  static Color get _divider =>
      AppColors.ink.withValues(alpha: AppColors.isDark ? 0.16 : 0.10);

  static String _formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Builds a clean, screenshot- or share-friendly plain-text summary and
  /// hands it to the OS share sheet. Deliberately text rather than a
  /// rendered image: it stays legible pasted into an email or message, and
  /// it is a different artifact from the kid-facing achievement share card
  /// (which stays image-only, celebratory, and story-specific).
  static Future<void> _shareProgressReport(ProgressService progress) async {
    try {
      final text = _buildReportText(progress);
      await SharePlus.instance.share(
        ShareParams(text: text, subject: 'dash_share_report_subject'.tr),
      );
    } catch (_) {
      Get.snackbar(
        'dash_share_report_failed_title'.tr,
        'share_failed_message'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.maroonSurface,
        colorText: Colors.white,
        margin: const EdgeInsets.all(14),
        borderRadius: 18,
        duration: const Duration(seconds: 3),
      );
    }
  }

  static String _buildReportText(ProgressService progress) {
    final buffer = StringBuffer();
    final now = DateTime.now();
    buffer.writeln('dash_report_for'.trParams({'name': progress.displayName}));
    buffer.writeln(
      'dash_report_generated_on'.trParams({'date': _formatDate(now)}),
    );
    buffer.writeln();

    buffer.writeln('dash_overview'.tr.toUpperCase());
    final totalMinutes = (progress.totalReadingSeconds.value / 60).floor();
    buffer.writeln(
      '${'dash_total_reading'.tr}: ${_formatMinutes(totalMinutes)}',
    );
    buffer.writeln(
      '${'dash_stories_completed'.tr}: ${progress.storiesCompleted}',
    );
    buffer.writeln(
      '${'dash_current_streak'.tr}: ${progress.currentStreak.value}',
    );
    buffer.writeln(
      '${'dash_longest_streak'.tr}: ${progress.longestStreak.value}',
    );
    final mostRead = progress.mostReadLanguage;
    buffer.writeln(
      '${'dash_most_read_language'.tr}: '
      '${mostRead == null ? '—' : (LanguageService.labels[mostRead] ?? mostRead)}',
    );
    buffer.writeln();

    buffer.writeln('dash_by_story'.tr.toUpperCase());
    for (final storyId in _storyIds) {
      final story = storyForId(storyId);
      buffer.writeln(story.title);
      final minutes = (progress.readingSecondsFor(storyId) / 60).floor();
      buffer.writeln('  ${'dash_reading_time'.tr}: ${_formatMinutes(minutes)}');
      buffer.writeln(
        '  ${'dash_status_label'.tr}: ${_statusLine(progress, storyId)}',
      );
    }
    buffer.writeln();

    final weekly = progress.weeklyActivity();
    final openedCount = weekly.where((e) => e.value).length;
    buffer.writeln('dash_weekly_activity_title'.tr.toUpperCase());
    buffer.writeln('$openedCount/7');
    buffer.writeln();

    buffer.writeln(
      '${'dash_badges_title'.tr} (${progress.earnedBadgeIds.length}/${allBadges.length})',
    );
    if (progress.earnedBadgeIds.isEmpty) {
      buffer.writeln('dash_badges_none'.tr);
    } else {
      for (final def in allBadges) {
        if (!progress.earnedBadgeIds.contains(def.id)) continue;
        final iso = progress.badgeEarnedAt[def.id];
        final dateLabel = iso == null
            ? 'dash_badge_earned_unknown'.tr
            : _formatDate(DateTime.parse(iso));
        buffer.writeln('- ${def.titleKey.tr} ($dateLabel)');
      }
    }
    buffer.writeln();

    buffer.writeln(
      '${'dash_words_learned'.tr}: '
      '${progress.wordsLearned.length}/${Get.find<GlossaryService>().allTerms.length}',
    );
    buffer.writeln();
    buffer.write('dash_share_report_footer'.tr);

    return buffer.toString();
  }

  static String _statusLine(ProgressService progress, String storyId) {
    final result = _resultFor(progress.all, storyId);
    if (result != null) {
      return '${'dash_status_completed'.tr} (${result.score}/${result.total})';
    }
    if (_storyStarted(progress, storyId)) return 'dash_status_in_progress'.tr;
    return 'dash_status_not_started'.tr;
  }

  static StoryProgress? _resultFor(List<StoryProgress> all, String storyId) {
    for (final r in all) {
      if (r.storyId == storyId) return r;
    }
    return null;
  }

  static bool _storyStarted(ProgressService progress, String storyId) =>
      progress.hasResumePoint(storyId) ||
      progress.hasComicResumePoint(storyId) ||
      progress.readingSecondsFor(storyId) > 0;

  /// Progress is based on the same persisted prose-reader position used for
  /// resume. A saved final quiz means the story has been completed, while an
  /// untouched story remains at zero. Comic-reader progress intentionally
  /// remains separate from this story-reading measure.
  static double storyProgressFraction(
    ProgressService progress,
    String storyId,
  ) {
    final story = storyForId(storyId);
    if (_resultFor(progress.all, storyId) != null) return 1;

    final savedPosition = progress.readerPositions[storyId] ?? 0;
    if (savedPosition <= 0 || story.pages.isEmpty) return 0;
    return ((savedPosition + 1) / story.pages.length).clamp(0.0, 0.99);
  }
}

/// Section header, styled with the app's own display font rather than a
/// default Material caption — warm, weighted, and coloured with the app's
/// maroon rather than a flat grey.
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 10, top: 2),
      child: Text(
        text.toUpperCase(),
        style: AppFonts.display(
          Get.locale,
          base: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: AppColors.maroon,
          ),
        ),
      ),
    );
  }
}

/// Transparent, in-flow header matching Profile's floating top-bar pattern.
/// It sits directly in the scrollable content instead of reserving an opaque
/// Scaffold app-bar band.
class _FamilyDashboardTopBar extends StatelessWidget {
  const _FamilyDashboardTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: RoundGlassBackButton(
              size: 52,
              buttonKey: ValueKey('family_dashboard_back_button'),
            ),
          ),
          Text(
            'family_dashboard'.tr,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: AppColors.maroonDeep,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _DailyReadingTarget extends StatelessWidget {
  final String childName;
  final int limit;
  final ValueChanged<int> onSelected;

  const _DailyReadingTarget({
    required this.childName,
    required this.limit,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryFill.withValues(
                alpha: AppColors.isDark ? .26 : .14,
              ),
            ),
            child: Icon(
              Icons.track_changes_rounded,
              color: AppColors.primaryFill,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dash_daily_limit'.tr,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'dash_daily_target_subtitle'.trParams({'name': childName}),
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final m in [0, 10, 15, 20, 30, 45, 60]) ...[
              _LimitChip(
                label: m == 0
                    ? 'dash_limit_none'.tr
                    : 'dash_limit_minutes'.trParams({'m': '$m'}),
                selected: limit == m,
                onTap: () => onSelected(m),
              ),
              if (m != 60) const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    ],
  );
}

class _QuietHoursControl extends StatelessWidget {
  final bool enabled;
  final int startMinutes;
  final int endMinutes;
  final ValueChanged<bool> onEnabledChanged;
  final VoidCallback onEditRange;

  const _QuietHoursControl({
    required this.enabled,
    required this.startMinutes,
    required this.endMinutes,
    required this.onEnabledChanged,
    required this.onEditRange,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final start = localizations.formatTimeOfDay(
      TimeOfDay(hour: startMinutes ~/ 60, minute: startMinutes % 60),
    );
    final end = localizations.formatTimeOfDay(
      TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60),
    );
    return _ParentControlRow(
      icon: Icons.nightlight_round,
      title: 'quiet_hours_title'.tr,
      subtitle: 'quiet_hours_subtitle'.tr,
      value: enabled,
      onChanged: onEnabledChanged,
      trailingBeforeSwitch: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onEditRange,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primaryFill.withValues(
                alpha: AppColors.isDark ? .20 : .10,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primaryFill.withValues(alpha: .45),
              ),
            ),
            child: Text(
              '$start – $end',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParentControlRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? trailingBeforeSwitch;

  const _ParentControlRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.trailingBeforeSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            trailingBeforeSwitch != null && constraints.maxWidth < 340;
        final iconWidget = Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryFill.withValues(
              alpha: AppColors.isDark ? .26 : .14,
            ),
          ),
          child: Icon(icon, color: AppColors.primaryFill, size: 21),
        );
        final toggle = Switch.adaptive(
          value: value,
          activeTrackColor: AppColors.primaryFill,
          activeThumbColor: Colors.white,
          onChanged: onChanged,
        );
        final titleWidget = Text(
          title,
          softWrap: true,
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        );
        final subtitleWidget = Text(
          subtitle,
          softWrap: true,
          style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  iconWidget,
                  const SizedBox(width: 12),
                  Expanded(child: titleWidget),
                  toggle,
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 52, top: 2),
                child: subtitleWidget,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 52, top: 8),
                child: trailingBeforeSwitch,
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            iconWidget,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleWidget,
                  const SizedBox(height: 2),
                  subtitleWidget,
                ],
              ),
            ),
            if (trailingBeforeSwitch != null) ...[
              const SizedBox(width: 8),
              trailingBeforeSwitch!,
            ],
            toggle,
          ],
        );
      },
    );
  }
}

class _LimitChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LimitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryFill : AppColors.cream,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? AppColors.primaryFill
                  : AppColors.primaryFill.withValues(alpha: 0.32),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryProgressHeader extends StatelessWidget {
  final ProgressService progress;

  const _StoryProgressHeader({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 10, top: 2),
      child: Row(
        children: [
          Icon(Icons.auto_stories_rounded, size: 19, color: AppColors.goldText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'dash_story_progress'.tr.toUpperCase(),
              softWrap: true,
              maxLines: 2,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: AppColors.goldText,
                ),
              ),
            ),
          ),
          const Spacer(),
          Semantics(
            button: true,
            label: 'dash_see_all'.tr,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () =>
                  Get.to(() => _AllStoryProgressScreen(progress: progress)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'dash_see_all'.tr,
                      style: TextStyle(
                        color: AppColors.primaryFill,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: AppColors.primaryFill,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryProgressEmptyState extends StatelessWidget {
  const _StoryProgressEmptyState();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Icon(
            Icons.auto_stories_outlined,
            color: AppColors.goldText,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'dash_no_stories_started'.tr,
              style: TextStyle(color: AppColors.inkSoft, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimal destination for the header's See all action. It deliberately uses
/// the same row widget as the dashboard, including unstarted stories at 0%.
class _AllStoryProgressScreen extends StatelessWidget {
  final ProgressService progress;

  const _AllStoryProgressScreen({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: glassAppBar(
        title: Text('dash_story_progress'.tr),
        leading: const Padding(
          padding: EdgeInsets.all(4),
          child: RoundGlassBackButton(size: 48),
        ),
      ),
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: 900,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: _storyIds.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) => _StoryProgressCard(
              storyId: _storyIds[index],
              progress: progress,
            ),
          ),
        ),
      ),
    );
  }
}

/// A compact, tappable summary of the data already stored for one story.
/// It only presents existing reader position, final quiz, and time data.
class _StoryProgressCard extends StatelessWidget {
  final String storyId;
  final ProgressService progress;

  const _StoryProgressCard({required this.storyId, required this.progress});

  @override
  Widget build(BuildContext context) {
    final story = storyForId(storyId);
    final result = FamilyDashboardScreen._resultFor(progress.all, storyId);
    final storyMinutes = (progress.storyReadingSecondsFor(storyId) / 60)
        .floor();
    final comicMinutes = (progress.comicReadingSecondsFor(storyId) / 60)
        .floor();
    final fraction = FamilyDashboardScreen.storyProgressFraction(
      progress,
      storyId,
    );
    final percent = (fraction * 100).round();
    final comicPosition = progress.comicPositions[storyId] ?? 0;
    final comicFraction = story.comicPageCount <= 0 || comicPosition <= 0
        ? 0.0
        : ((comicPosition + 1) / story.comicPageCount).clamp(0.0, 0.99);
    final comicPercent = (comicFraction * 100).round();
    final score = result?.score ?? 0;
    final total = result?.total ?? 100;

    return _Panel(
      child: InkWell(
        key: ValueKey('family_story_progress_$storyId'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(() => BahubaliDetailScreen(storyOverride: story)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 560;
            final thumbnailSize = compact ? 68.0 : 88.0;
            final summary = _StoryQuizSummary(
              score: score,
              total: total,
              storyMinutes: storyMinutes,
              comicMinutes: comicMinutes,
              compact: compact,
            );

            return compact
                ? _CompactStoryProgressLayout(
                    story: story,
                    thumbnailSize: thumbnailSize,
                    percent: percent,
                    fraction: fraction,
                    comicPercent: comicPercent,
                    comicFraction: comicFraction,
                    summary: summary,
                  )
                : _WideStoryProgressLayout(
                    story: story,
                    thumbnailSize: thumbnailSize,
                    percent: percent,
                    fraction: fraction,
                    comicPercent: comicPercent,
                    comicFraction: comicFraction,
                    summary: summary,
                  );
          },
        ),
      ),
    );
  }
}

class _StoryProgressCore extends StatelessWidget {
  final String title;
  final double fraction;
  final int percent;
  final double comicFraction;
  final int comicPercent;

  const _StoryProgressCore({
    required this.title,
    required this.fraction,
    required this.percent,
    required this.comicFraction,
    required this.comicPercent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _ProgressBar(
          icon: Icons.menu_book_rounded,
          label: 'dash_story_progress_story'.tr,
          fraction: fraction,
          percent: percent,
        ),
        const SizedBox(height: 6),
        _ProgressBar(
          icon: Icons.auto_stories_rounded,
          label: 'dash_story_progress_comic'.tr,
          fraction: comicFraction,
          percent: comicPercent,
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final double fraction;
  final int percent;

  const _ProgressBar({
    required this.icon,
    required this.label,
    required this.fraction,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primaryFill),
        const SizedBox(width: 4),
        SizedBox(
          width: 39,
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.inkSoft,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 7,
              color: AppColors.primaryFill,
              backgroundColor: AppColors.ink.withValues(alpha: 0.16),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          '$percent%',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _StoryThumbnail extends StatelessWidget {
  final String imagePath;
  final double size;

  const _StoryThumbnail({required this.imagePath, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: StoryImage(
        imagePath: imagePath,
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}

class _WideStoryProgressLayout extends StatelessWidget {
  final Story story;
  final double thumbnailSize;
  final int percent;
  final double fraction;
  final int comicPercent;
  final double comicFraction;
  final Widget summary;

  const _WideStoryProgressLayout({
    required this.story,
    required this.thumbnailSize,
    required this.percent,
    required this.fraction,
    required this.comicPercent,
    required this.comicFraction,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StoryThumbnail(imagePath: story.coverImagePath, size: thumbnailSize),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StoryProgressCore(
                title: storyDetailDisplayTitle(story),
                fraction: fraction,
                percent: percent,
                comicFraction: comicFraction,
                comicPercent: comicPercent,
              ),
              const SizedBox(height: 9),
              summary,
            ],
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, color: AppColors.goldText, size: 26),
      ],
    );
  }
}

class _CompactStoryProgressLayout extends StatelessWidget {
  final Story story;
  final double thumbnailSize;
  final int percent;
  final double fraction;
  final int comicPercent;
  final double comicFraction;
  final Widget summary;

  const _CompactStoryProgressLayout({
    required this.story,
    required this.thumbnailSize,
    required this.percent,
    required this.fraction,
    required this.comicPercent,
    required this.comicFraction,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _StoryThumbnail(
              imagePath: story.coverImagePath,
              size: thumbnailSize,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StoryProgressCore(
                title: storyDetailDisplayTitle(story),
                fraction: fraction,
                percent: percent,
                comicFraction: comicFraction,
                comicPercent: comicPercent,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.goldText,
              size: 25,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: AppColors.ink.withValues(alpha: 0.12)),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: summary),
      ],
    );
  }
}

class _StoryQuizSummary extends StatelessWidget {
  final int score;
  final int total;
  final int storyMinutes;
  final int comicMinutes;
  final bool compact;

  const _StoryQuizSummary({
    required this.score,
    required this.total,
    required this.storyMinutes,
    required this.comicMinutes,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final stars = total == 0 ? 0 : ((score / total) * 3).round().clamp(0, 3);
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'dash_quiz_score'.tr,
          style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
        ),
        const SizedBox(height: 1),
        Text(
          '$score/$total',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        StarRating(stars: stars, size: 15),
        const SizedBox(height: 3),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          alignment: compact ? WrapAlignment.end : WrapAlignment.start,
          children: [
            _TimeLabel(icon: Icons.menu_book_rounded, minutes: storyMinutes),
            _TimeLabel(icon: Icons.auto_stories_rounded, minutes: comicMinutes),
          ],
        ),
      ],
    );
  }
}

class _TimeLabel extends StatelessWidget {
  final IconData icon;
  final int minutes;

  const _TimeLabel({required this.icon, required this.minutes});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.inkSoft),
      const SizedBox(width: 2),
      Text(
        FamilyDashboardScreen._formatMinutes(minutes),
        style: TextStyle(
          color: AppColors.inkSoft,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
