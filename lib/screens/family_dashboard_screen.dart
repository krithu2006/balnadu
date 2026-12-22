import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../data/comic_catalog.dart';
import '../data/sample_stories.dart';
import '../data/retired_story_history.dart';
import '../data/badges.dart';
import '../models/story.dart';
import '../models/story_progress.dart';
import '../services/glossary_service.dart';
import '../services/in_app_notifications.dart';
import '../services/language_service.dart';
import '../services/local_notification_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'story_detail_screen.dart';
import '../widgets/star_rating.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/glass.dart';
import '../widgets/settings_liquid_glass_controls.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/story_image.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/profile_glass_dialog.dart';
import '../widgets/traditional_page_ornament.dart';
import 'parent_gate_screen.dart';

/// The readable stories, in Home/Search order. Kept local to this screen
/// rather than pulled from `allStories()` so the per-story cards have a
/// fixed, predictable order regardless of how the library is sorted.
const List<String> _storyIds = ['bahubali', 'shravanabelagola', 'parshvanath'];

class _InAppBannerPreference extends StatelessWidget {
  const _InAppBannerPreference({required this.service});
  final InAppNotifications service;

  @override
  Widget build(BuildContext context) => Obx(() {
    final owner = service.contextStamp;
    final value = service.bannersEnabled;
    return GlassSurface(
      fill: AppColors.creamCard.withValues(alpha: AppColors.isDark ? .55 : .48),
      padding: const EdgeInsets.all(15),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'inbox_banner_preference'.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'inbox_banner_preference_help'.tr,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          SettingsLiquidGlassSwitch(
            switchKey: const ValueKey('inbox_banner_preference'),
            keyPrefix: 'inbox_banner_preference',
            semanticLabel: 'inbox_banner_preference'.tr,
            gentleThumbMotion: true,
            value: value,
            onChanged: owner == null
                ? null
                : (enabled) async {
                    final changed = await service.setBannersEnabled(enabled);
                    if (changed &&
                        context.mounted &&
                        service.contextStamp == owner) {
                      requestAcceptedSelectionHaptic();
                    }
                  },
          ),
        ],
      ),
    );
  });
}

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
    final settings = Get.find<SettingsService>();

    return _DashboardSessionBoundary(
      child: Obx(() {
        if (!parent.credentialsAvailable) {
          return const ParentStorageErrorScreen();
        }
        if (!parent.canManage) return PinUnlockScreen(onUnlocked: () {});
        theme
            .colorTheme
            .value; // Repaint when the active profile changes palette.
        final limit = parent.dailyLimitMinutes.value;
        final quietHoursEnabled = parent.quietHoursEnabled.value;
        final quietHoursStart = parent.quietHoursStart.value;
        final quietHoursEnd = parent.quietHoursEnd.value;
        final pinLockEnabled = parent.pinLockEnabled.value;
        final weeklyScreenTimeHours = parent.weeklyScreenTimeHours.value;
        final dailyReminderEnabled = settings.dailyReminderEnabled.value;
        // Touched so the story breakdown rebuilds when its time changes.
        progress.readingSecondsByStory.length;
        profiles.activeProfileId.value;
        final activeProfile = profiles.activeProfile;
        final startedStoryIds = _storyIds
            .where((storyId) => _storyStarted(progress, storyId))
            .toList();

        return Scaffold(
          backgroundColor: AppColors.cream,
          body: _DashboardAtmosphere(
            child: SafeArea(
              child: ResponsiveContent(
                maxWidth: 900,
                child: FloatingPageOverlay(
                  protectScrollUnder: false,
                  collapseOnScroll: true,
                  header: FloatingPageHeader(
                    title: 'family_dashboard'.tr,
                    fitTitle: true,
                    protectLensContent: true,
                    backKey: const ValueKey('family_dashboard_back_button'),
                  ),
                  child: FloatingPageScrollView(
                    underlapOnScroll: true,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      FloatingPageOverlay.bodyTopPadding,
                      16,
                      32,
                    ),
                    children: [
                      SpringPressFeedback.builder(
                        builder: (context, states) => _Panel(
                          child: InkWell(
                            statesController: states,
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => showProfileSwitcherSheet(context),
                            child: Row(
                              children: [
                                ProfileAvatar(
                                  stage: progress.avatarStage,
                                  avatarId: activeProfile.avatarId,
                                  photoPath: activeProfile.avatarPhotoPath,
                                  radius: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    activeProfile.name.trim().isEmpty
                                        ? 'default_child_name'.tr
                                        : activeProfile.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.maroon,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _WeeklySummary(progress: progress),
                      const SizedBox(height: 22),
                      _StoryProgressHeader(progress: progress),
                      if (startedStoryIds.isEmpty)
                        _StoryProgressEmptyState()
                      else
                        for (final storyId in startedStoryIds) ...[
                          _StoryProgressCard(
                            storyId: storyId,
                            progress: progress,
                          ),
                          if (storyId != startedStoryIds.last)
                            const SizedBox(height: 10),
                        ],

                      const SizedBox(height: 22),
                      _SectionLabel('dash_controls'.tr),
                      _Panel(
                        prominent: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _DailyReadingTarget(
                              childName: progress.displayName,
                              limit: limit,
                              onSelected: parent.setDailyLimitMinutes,
                              enforced: parent.dailyLimitEnforced.value,
                              onEnforced: parent.setDailyLimitEnforced,
                            ),
                            Divider(height: 28, color: _divider),
                            _WeeklyScreenTimeControl(
                              selectedHours: weeklyScreenTimeHours,
                              onSelected: parent.setWeeklyScreenTimeHours,
                            ),
                            Divider(height: 28, color: _divider),
                            _QuietHoursControl(
                              enabled: quietHoursEnabled,
                              startMinutes: quietHoursStart,
                              endMinutes: quietHoursEnd,
                              onEnabledChanged: parent.setQuietHoursEnabled,
                              onEditRange: () =>
                                  _pickQuietHours(context, parent),
                            ),
                            Divider(height: 28, color: _divider),
                            _ParentControlRow(
                              icon: Icons.lock_outline_rounded,
                              title: 'parent_pin_lock_title'.tr,
                              subtitle: 'parent_pin_lock_subtitle'.tr,
                              switchKeyPrefix: 'family_pin_lock_switch',
                              value: pinLockEnabled,
                              onChanged: (enabled) async {
                                if (!enabled) {
                                  await parent.setPinLockEnabled(false);
                                  return;
                                }
                                if (!parent.canManage) return;
                                if (parent.isPinSet) {
                                  final target = parent.captureTarget(
                                    includeSession: false,
                                  );
                                  final verified = await Get.to<bool>(
                                    () => PinUnlockScreen(
                                      onUnlocked: () => Get.back(result: true),
                                    ),
                                  );
                                  if (verified == true && target()) {
                                    await parent.setPinLockEnabled(true);
                                  }
                                } else {
                                  await Get.to<bool>(
                                    () =>
                                        const PinSetupScreen(enableLock: true),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),
                      _SectionLabel('dash_activity'.tr),
                      _ActivityTimeCard(progress: progress),
                      const SizedBox(height: 12),
                      _RecentActivityCard(progress: progress),
                      const SizedBox(height: 22),
                      _StayInformedCard(
                        childName: progress.displayName,
                        enabled: dailyReminderEnabled,
                        hour: settings.dailyReminderHour.value,
                        minute: settings.dailyReminderMinute.value,
                        schedulesPaused:
                            Get.isRegistered<LocalNotificationService>() &&
                            Get.find<LocalNotificationService>()
                                .schedulesPaused,
                        onChanged: (enabled) =>
                            _setDailyReminder(context, settings, enabled),
                      ),
                      if (InAppNotifications.maybe case final inbox?)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _InAppBannerPreference(service: inbox),
                        ),
                      const SizedBox(height: 18),
                      SpringPressFeedback.builder(
                        builder: (context, states) => GlassSurface(
                          borderRadius: BorderRadius.circular(18),
                          fill: AppColors.glassFillStrong,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              statesController: states,
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _shareProgressReport(progress),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 50,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.ios_share_rounded,
                                      size: 19,
                                      color: AppColors.primaryFill,
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Text(
                                        'dash_share_report_button'.tr,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w800,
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
                      const SizedBox(height: 20),
                      Center(
                        child: TextButton.icon(
                          key: const ValueKey('family_reset_progress'),
                          onPressed: () =>
                              _resetProgress(context, progress, parent),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'dash_reset_progress'.trParams({
                              'name': progress.displayName,
                            }),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.clay,
                          ),
                        ),
                      ),
                      Text(
                        'dash_reset_progress_hint'.tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.inkFaint,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  static Future<void> _pickQuietHours(
    BuildContext context,
    ParentService parent,
  ) async {
    final current = parent.captureTarget();
    if (!parent.canManage) return;
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: parent.quietHoursStart.value ~/ 60,
        minute: parent.quietHoursStart.value % 60,
      ),
      helpText: 'quiet_hours_start_picker'.tr,
    );
    if (start == null || !context.mounted || !current() || !parent.canManage) {
      return;
    }
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: parent.quietHoursEnd.value ~/ 60,
        minute: parent.quietHoursEnd.value % 60,
      ),
      helpText: 'quiet_hours_end_picker'.tr,
    );
    if (end == null || !current() || !parent.canManage) return;
    await parent.setQuietHoursRange(
      start: start.hour * 60 + start.minute,
      end: end.hour * 60 + end.minute,
    );
  }

  static Future<void> _setDailyReminder(
    BuildContext context,
    SettingsService settings,
    bool enabled,
  ) async {
    final parent = Get.find<ParentService>();
    final current = parent.captureTarget(
      includeSession: parent.pinLockEnabled.value,
    );
    if (!parent.canManage) return;
    final notifications = Get.isRegistered<LocalNotificationService>()
        ? Get.find<LocalNotificationService>()
        : null;
    if (!enabled) {
      settings.setDailyReminderEnabled(false);
      await notifications?.cancelDailyReminder();
      return;
    }
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.dailyReminderHour.value,
        minute: settings.dailyReminderMinute.value,
      ),
    );
    if (selected == null ||
        !context.mounted ||
        !current() ||
        !parent.canManage) {
      return;
    }
    final permission = await notifications?.requestPermission(
      needsScheduling: true,
    );
    if (permission != NotificationPermissionResult.granted ||
        !current() ||
        !parent.canManage) {
      return;
    }
    settings.setDailyReminderTime(hour: selected.hour, minute: selected.minute);
    settings.setDailyReminderEnabled(true);
    final scheduled = await notifications?.scheduleDailyReminder() ?? false;
    if (!scheduled && current() && parent.canManage) {
      settings.setDailyReminderEnabled(false);
    }
  }

  static Future<void> _resetProgress(
    BuildContext context,
    ProgressService progress,
    ParentService parent,
  ) async {
    final target = parent.captureTarget();
    if (parent.requiresDestructiveAuthorization) {
      final verified = await Get.to<bool>(
        () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
      );
      if (verified != true) return;
    }
    if (!context.mounted) return;
    final confirmed = await showProfileGlassDialog<bool>(
      context: context,
      maxWidth: 460,
      builder: (dialogContext) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'dash_reset_confirm_title'.tr,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'dash_reset_confirm_message'.trParams({
                'name': progress.displayName,
              }),
              style: TextStyle(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text('cancel'.tr),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.clay,
                    ),
                    child: Text('dash_reset_confirm_action'.tr),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && target()) await progress.resetProgress();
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
    if (!Get.find<ParentService>().canManage) return;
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
    buffer.writeln('${'dash_stories_completed'.tr}: ${progress.all.length}');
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

class _DashboardSessionBoundary extends StatefulWidget {
  final Widget child;

  const _DashboardSessionBoundary({required this.child});

  @override
  State<_DashboardSessionBoundary> createState() =>
      _DashboardSessionBoundaryState();
}

class _DashboardSessionBoundaryState extends State<_DashboardSessionBoundary> {
  @override
  void dispose() {
    if (Get.isRegistered<ParentService>()) {
      Get.find<ParentService>().endDashboardSession();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DashboardAtmosphere extends StatelessWidget {
  final Widget child;

  const _DashboardAtmosphere({required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(color: AppColors.cream),
      Positioned(
        top: -90,
        left: -90,
        child: _DashboardBloom(color: AppColors.gold, size: 330),
      ),
      Positioned(
        top: 330,
        right: -120,
        child: _DashboardBloom(color: AppColors.clay, size: 350),
      ),
      Positioned(
        bottom: -100,
        left: -80,
        child: _DashboardBloom(color: AppColors.maroon, size: 330),
      ),
      const Positioned.fill(
        child: TraditionalPageOrnament(TraditionalOrnament.family),
      ),
      child,
    ],
  );
}

class _DashboardBloom extends StatelessWidget {
  final Color color;
  final double size;

  const _DashboardBloom({required this.color, required this.size});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: .10), Colors.transparent],
        ),
      ),
    ),
  );
}

class _WeeklySummary extends StatelessWidget {
  final ProgressService progress;

  const _WeeklySummary({required this.progress});

  @override
  Widget build(BuildContext context) {
    final days = progress.weeklyReadingDays();
    final totalMinutes = progress.totalReadingSeconds.value ~/ 60;
    final favorite = _favoriteStory(progress);
    return _Panel(
      prominent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'dash_this_week'.tr.toUpperCase(),
                  style: _dashboardLabel(),
                ),
              ),
              Text(
                _weekRange(days),
                style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BigMetric(
                  value: FamilyDashboardScreen._formatMinutes(totalMinutes),
                  label: 'dash_recorded_reading_time'.tr,
                ),
              ),
              Expanded(
                child: _BigMetric(
                  value:
                      '${progress.currentStreak.value} ${(progress.currentStreak.value == 1 ? 'dash_day' : 'dash_days').tr}',
                  label: 'dash_current_streak'.tr,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in days)
                _WeekDayDot(day: day.key, active: day.value),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _SummaryChip(
                icon: Icons.auto_stories_rounded,
                label: 'dash_finished_stories'.trParams({
                  'count': '${progress.all.length}',
                }),
              ),
              _SummaryChip(
                icon: Icons.menu_book_rounded,
                label: 'dash_finished_comics'.trParams({
                  'count': '${progress.comicsCompleted.value}',
                }),
              ),
              if (favorite != null)
                _SummaryChip(
                  icon: Icons.star_rounded,
                  label: 'dash_favorite_story'.trParams({
                    'story': favorite.title,
                  }),
                ),
              _SummaryChip(
                icon: Icons.schedule_rounded,
                label: 'dash_active_time_unavailable'.tr,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Story? _favoriteStory(ProgressService progress) {
    final entries = progress.readingSecondsByStory.entries
        .where((entry) => entry.value > 0 && !isRetiredStory(entry.key))
        .toList();
    if (entries.isEmpty) return null;
    entries.sort((a, b) => b.value.compareTo(a.value));
    return storyForId(entries.first.key);
  }

  static String _weekRange(List<MapEntry<DateTime, bool>> days) {
    if (days.isEmpty) return '';
    final first = days.first.key;
    final last = days.last.key;
    return '${first.day}/${first.month}–${last.day}/${last.month}';
  }
}

class _BigMetric extends StatelessWidget {
  final String value;
  final String label;

  const _BigMetric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: AppFonts.display(
          Get.locale,
          base: TextStyle(
            color: AppColors.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      Text(label, style: TextStyle(color: AppColors.inkFaint, fontSize: 11)),
    ],
  );
}

class _WeekDayDot extends StatelessWidget {
  final DateTime day;
  final bool active;

  const _WeekDayDot({required this.day, required this.active});

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context).narrowWeekdays;
    return Column(
      children: [
        GlassSurface(
          borderRadius: BorderRadius.circular(7),
          fill: active
              ? Color.alphaBlend(
                  AppColors.gold.withValues(
                    alpha: AppColors.isDark ? .46 : .36,
                  ),
                  AppColors.glassFillStrong,
                )
              : AppColors.glassFillStrong,
          border: Border.all(
            color: active
                ? AppColors.gold.withValues(alpha: .72)
                : AppColors.glassBorder,
          ),
          boxShadow: active ? AppColors.glassShadow : const [],
          child: const SizedBox(width: 25, height: 34),
        ),
        const SizedBox(height: 4),
        Text(
          labels[day.weekday % 7],
          style: TextStyle(color: AppColors.inkFaint, fontSize: 10),
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SummaryChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 68,
    ),
    child: GlassSurface(
      borderRadius: BorderRadius.circular(99),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.goldText),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WeeklyScreenTimeControl extends StatelessWidget {
  final int selectedHours;
  final ValueChanged<int> onSelected;

  const _WeeklyScreenTimeControl({
    required this.selectedHours,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ControlIcon(icon: Icons.calendar_today_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dash_screen_time_week'.tr,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'dash_screen_time_tracking_pending'.tr,
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final hours in const [0, 2, 4, 7])
            _LimitChip(
              label: hours == 0
                  ? 'dash_limit_none'.tr
                  : 'dash_hours'.trParams({'count': '$hours'}),
              selected: selectedHours == hours,
              onTap: () => onSelected(hours),
            ),
        ],
      ),
    ],
  );
}

class _ControlIcon extends StatelessWidget {
  final IconData icon;

  const _ControlIcon({required this.icon});

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      color: AppColors.gold.withValues(alpha: .14),
      border: Border.all(color: AppColors.glassBorder),
    ),
    child: Icon(icon, color: AppColors.goldText, size: 20),
  );
}

class _ActivityTimeCard extends StatelessWidget {
  final ProgressService progress;

  const _ActivityTimeCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    final stories = progress.storyReadingSecondsByStory.values.fold<int>(
      0,
      (sum, seconds) => sum + seconds,
    );
    final comics = progress.comicReadingSecondsByStory.values.fold<int>(
      0,
      (sum, seconds) => sum + seconds,
    );
    final total = stories + comics;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'dash_recorded_time'.tr.toUpperCase(),
                style: _dashboardLabel(),
              ),
              Text(
                FamilyDashboardScreen._formatMinutes(total ~/ 60),
                style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox.square(
                dimension: 112,
                child: CustomPaint(
                  painter: _TimeDonutPainter(
                    storySeconds: stories,
                    comicSeconds: comics,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${total ~/ 60}m',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          'dash_total'.tr.toUpperCase(),
                          style: TextStyle(
                            color: AppColors.inkFaint,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _LegendRow(
                      color: AppColors.gold,
                      label: 'dash_stories'.tr,
                      minutes: stories ~/ 60,
                    ),
                    const SizedBox(height: 10),
                    _LegendRow(
                      color: AppColors.clay,
                      label: 'dash_comics'.tr,
                      minutes: comics ~/ 60,
                    ),
                    const SizedBox(height: 10),
                    _LegendRow(
                      color: AppColors.maroon,
                      label: 'dash_quizzes'.tr,
                      minutes: null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'dash_activity_data_note'.tr,
            style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _TimeDonutPainter extends CustomPainter {
  final int storySeconds;
  final int comicSeconds;

  const _TimeDonutPainter({
    required this.storySeconds,
    required this.comicSeconds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * .18;
    final bounds = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.glassBorder;
    canvas.drawArc(bounds, 0, math.pi * 2, false, base);
    final total = storySeconds + comicSeconds;
    if (total <= 0) return;
    const start = -math.pi / 2;
    final storySweep = math.pi * 2 * storySeconds / total;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = stroke;
    paint.color = AppColors.gold;
    canvas.drawArc(bounds, start, storySweep, false, paint);
    paint.color = AppColors.clay;
    canvas.drawArc(
      bounds,
      start + storySweep,
      math.pi * 2 - storySweep,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _TimeDonutPainter oldDelegate) =>
      oldDelegate.storySeconds != storySeconds ||
      oldDelegate.comicSeconds != comicSeconds;
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final int? minutes;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.minutes,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: TextStyle(color: AppColors.ink)),
      ),
      Text(
        minutes == null ? '—' : '${minutes}m',
        style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _RecentActivityCard extends StatelessWidget {
  final ProgressService progress;

  const _RecentActivityCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    final results = progress.all.take(4).toList();
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'dash_recent_activity'.tr.toUpperCase(),
            style: _dashboardLabel(),
          ),
          const SizedBox(height: 5),
          Text(
            'dash_last_opened'.trParams({
              'date': _dateOnly(progress.lastOpenedDate),
            }),
            style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
          ),
          const SizedBox(height: 10),
          if (results.isEmpty)
            Text(
              'dash_no_timed_activity'.tr,
              style: TextStyle(color: AppColors.inkSoft),
            )
          else
            for (var i = 0; i < results.length; i++) ...[
              _ActivityRow(result: results[i]),
              if (i != results.length - 1)
                Divider(height: 1, color: FamilyDashboardScreen._divider),
            ],
        ],
      ),
    );
  }

  static String _dateOnly(DateTime? date) {
    if (date == null) return 'dash_never'.tr;
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _ActivityRow extends StatelessWidget {
  final StoryProgress result;

  const _ActivityRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(result.completedAt));
    final date = '${result.completedAt.day}/${result.completedAt.month}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Use a bundled Material glyph for completed quizzes; a text
          // placeholder here rendered as '?' on some Android fonts.
          const _ControlIcon(icon: Icons.emoji_events_rounded),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dash_completed_quiz'.trParams({'story': result.storyTitle}),
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$date, $time · ${result.score}/${result.total} · ${result.stars}★',
                  style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StayInformedCard extends StatelessWidget {
  final String childName;
  final bool enabled;
  final int hour;
  final int minute;
  final bool schedulesPaused;
  final ValueChanged<bool> onChanged;

  const _StayInformedCard({
    required this.childName,
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.schedulesPaused,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('dash_stay_informed'.tr.toUpperCase(), style: _dashboardLabel()),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'dash_daily_reminder_for'.trParams({'name': childName}),
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      schedulesPaused
                          ? 'native_quiet_pause'.tr
                          : 'dash_daily_reminder_at'.trParams({'time': time}),
                      style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
                    ),
                  ],
                ),
              ),
              SettingsLiquidGlassSwitch(
                value: enabled,
                onChanged: onChanged,
                keyPrefix: 'family_daily_reminder_switch',
                semanticLabel: 'dash_daily_reminder_for'.trParams({
                  'name': childName,
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

TextStyle _dashboardLabel() => TextStyle(
  color: AppColors.goldText,
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.25,
);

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
class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool prominent;

  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.prominent = false,
  });

  @override
  Widget build(BuildContext context) {
    final tint = ProfileGlassTones.cardFill(context, prominent: true);
    return GlassSurface(
      borderRadius: BorderRadius.circular(28),
      padding: padding,
      blurSigma: prominent ? 12 : 0,
      fill: tint.withValues(
        alpha: prominent
            ? (AppColors.isDark ? .18 : .12)
            : (AppColors.isDark ? .22 : .18),
      ),
      border: Border.all(color: AppColors.glassBorder, width: 1.1),
      boxShadow: AppColors.glassShadow,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _DailyReadingTarget extends StatelessWidget {
  final String childName;
  final int limit;
  final ValueChanged<int> onSelected;
  final bool enforced;
  final ValueChanged<bool> onEnforced;

  const _DailyReadingTarget({
    required this.childName,
    required this.limit,
    required this.onSelected,
    required this.enforced,
    required this.onEnforced,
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
      const SizedBox(height: 12),
      _ParentControlRow(
        icon: Icons.timer_outlined,
        title: 'dash_daily_cap_title'.tr,
        subtitle: 'dash_daily_cap_help'.tr,
        value: enforced,
        switchKeyPrefix: 'family_daily_reading_cap',
        onChanged: limit > 0 ? onEnforced : null,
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
      switchKeyPrefix: 'family_quiet_hours_switch',
      value: enabled,
      onChanged: onEnabledChanged,
      trailingBeforeSwitch: SpringPressFeedback.builder(
        builder: (context, states) => GlassSurface(
          borderRadius: BorderRadius.circular(18),
          fill: AppColors.glassFillStrong,
          border: Border.all(
            color: AppColors.primaryFill.withValues(alpha: .45),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              borderRadius: BorderRadius.circular(18),
              onTap: onEditRange,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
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
        ),
      ),
    );
  }
}

class _ParentControlRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String switchKeyPrefix;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? trailingBeforeSwitch;

  const _ParentControlRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.switchKeyPrefix,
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
        final toggle = SettingsLiquidGlassSwitch(
          value: value,
          onChanged: onChanged,
          keyPrefix: switchKeyPrefix,
          semanticLabel: title,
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
    return Semantics(
      selected: selected,
      child: SpringPressFeedback.builder(
        builder: (context, states) => GlassSurface(
          borderRadius: BorderRadius.circular(22),
          fill: selected
              ? Color.alphaBlend(
                  AppColors.primaryFill.withValues(
                    alpha: AppColors.isDark ? .22 : .11,
                  ),
                  AppColors.glassFillStrong,
                )
              : AppColors.glassFillStrong,
          border: Border.all(
            color: selected
                ? AppColors.primaryFill.withValues(alpha: .65)
                : AppColors.glassBorder,
          ),
          boxShadow: selected ? AppColors.glassShadow : const [],
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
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
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: 900,
          child: FloatingPageOverlay(
            header: FloatingPageHeader(title: 'dash_story_progress'.tr),
            collapseOnScroll: true,
            child: FloatingPageScrollView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                FloatingPageOverlay.bodyTopPadding,
                16,
                32,
              ),
              itemCount: _storyIds.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) => _StoryProgressCard(
                storyId: _storyIds[index],
                progress: progress,
              ),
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
    final comicTotal = comicPosition > 0 ? actualComicPageCount(story) : 0;
    final comicFraction = comicTotal == 0
        ? 0.0
        : ((comicPosition + 1) / comicTotal).clamp(0.0, 0.99);
    final comicPercent = (comicFraction * 100).round();
    final score = result?.score ?? 0;
    final total = result?.total ?? 100;

    return SpringPressFeedback.builder(
      builder: (context, states) => _Panel(
        padding: const EdgeInsets.all(12),
        child: InkWell(
          key: ValueKey('family_story_progress_$storyId'),
          statesController: states,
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
        fit: BoxFit.contain,
        cardArtwork: true,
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
              const SizedBox(height: 6),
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
        const SizedBox(height: 6),
        Container(height: 1, color: AppColors.ink.withValues(alpha: 0.12)),
        const SizedBox(height: 5),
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
    if (compact) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'dash_quiz_score'.tr,
                style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
              ),
              Text(
                '$score/$total',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              StarRating(stars: stars, size: 15),
              const SizedBox(height: 1),
              Wrap(
                spacing: 8,
                children: [
                  _TimeLabel(
                    icon: Icons.menu_book_rounded,
                    minutes: storyMinutes,
                  ),
                  _TimeLabel(
                    icon: Icons.auto_stories_rounded,
                    minutes: comicMinutes,
                  ),
                ],
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'dash_quiz_score'.tr,
          style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
        ),
        const SizedBox(height: 0),
        Text(
          '$score/$total',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 1),
        StarRating(stars: stars, size: 15),
        const SizedBox(height: 1),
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
