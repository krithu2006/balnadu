import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../data/sample_stories.dart';
import '../data/badges.dart';
import '../models/badge_def.dart';
import '../models/story_progress.dart';
import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/star_rating.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/glass.dart';

/// The two readable stories, in Home/Search order. Kept local to this screen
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
    final progress = Get.find<ProgressService>();
    final parent = Get.find<ParentService>();
    final profiles = Get.find<ProfileService>();
    final glossary = Get.find<GlossaryService>();
    final theme = Get.find<AppThemeService>();

    return Obx(() {
      theme.isDark.value; // repaint this screen when the palette flips
      final history = progress.all;
      final totalMinutes = (progress.totalReadingSeconds.value / 60).floor();
      final todayMinutes = (progress.todayReadingSeconds.value / 60).floor();
      final limit = parent.dailyLimitMinutes.value;
      final locked = parent.languageLocked.value;
      final chapterQuizzesEnabled = parent.chapterQuizzesEnabled.value;
      final mostRead = progress.mostReadLanguage;
      final words = progress.wordsLearned.toList();
      // Touched so this whole Obx rebuilds on anything the new sections read.
      progress.readingSecondsByStory.length;
      progress.openedDates.length;
      progress.chapterQuizResults.length;
      progress.earnedBadgeIds.length;
      profiles.activeProfileId.value;
      final allProfiles = profiles.profiles.toList();
      final activeProfile = profiles.activeProfile;

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: glassAppBar(title: Text('family_dashboard'.tr)),
        body: SafeArea(
          child: ResponsiveContent(
            maxWidth: 900,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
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
                _SectionLabel('dash_overview'.tr),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.schedule_rounded,
                        value: _formatMinutes(totalMinutes),
                        label: 'dash_total_reading'.tr,
                        accent: AppColors.saffronDeep,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.menu_book_rounded,
                        value: '${progress.storiesCompleted}',
                        label: 'dash_stories_completed'.tr,
                        accent: AppColors.softGreenDeep,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.local_fire_department_rounded,
                        value: '${progress.currentStreak.value}',
                        label: 'dash_current_streak'.tr,
                        accent: AppColors.brightOrange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.emoji_events_rounded,
                        value: '${progress.longestStreak.value}',
                        label: 'dash_longest_streak'.tr,
                        accent: AppColors.goldDeep,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Panel(
                  child: Row(
                    children: [
                      Icon(
                        Icons.translate_rounded,
                        color: AppColors.maroon,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'dash_most_read_language'.tr,
                          style: TextStyle(
                            color: AppColors.inkSoft,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        mostRead == null
                            ? '—'
                            : (LanguageService.labels[mostRead] ?? mostRead),
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),
                _SectionLabel('dash_by_story'.tr),
                for (final storyId in _storyIds) ...[
                  _StoryBreakdownCard(storyId: storyId, progress: progress),
                  if (storyId != _storyIds.last) const SizedBox(height: 10),
                ],

                const SizedBox(height: 22),
                _SectionLabel('dash_weekly_activity_title'.tr),
                _Panel(child: _WeeklyActivityRow(progress: progress)),

                const SizedBox(height: 22),
                _SectionLabel('dash_quiz_scores'.tr),
                _Panel(
                  child: history.isEmpty
                      ? _EmptyHint('dash_no_quizzes'.tr)
                      : _ScoreBarChart(
                          results: history.reversed.toList(), // oldest first
                        ),
                ),

                const SizedBox(height: 22),
                _SectionLabel('dash_chapter_quiz_perf_title'.tr),
                _Panel(child: _ChapterQuizPerfSummary(progress: progress)),

                const SizedBox(height: 22),
                _SectionLabel('dash_badges_title'.tr),
                _Panel(child: _EarnedBadgesList(progress: progress)),

                const SizedBox(height: 22),
                _SectionLabel('dash_story_history'.tr),
                _Panel(
                  child: history.isEmpty
                      ? _EmptyHint('dash_no_stories'.tr)
                      : Column(
                          children: [
                            for (var i = 0; i < history.length; i++) ...[
                              if (i > 0) Divider(height: 20, color: _divider),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          history[i].storyTitle,
                                          style: TextStyle(
                                            color: AppColors.ink,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatDate(history[i].completedAt),
                                          style: TextStyle(
                                            color: AppColors.inkSoft,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${history[i].score}/${history[i].total}',
                                    style: TextStyle(
                                      color: AppColors.saffronText,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                ),

                const SizedBox(height: 22),
                _SectionLabel(
                  '${'dash_words_learned'.tr} (${words.length}/${glossary.allTerms.length})',
                ),
                _Panel(
                  child: words.isEmpty
                      ? _EmptyHint('dash_no_words'.tr)
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final id in words)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.saffron.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.saffron.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  glossary.byId(id)?.term ?? id,
                                  style: TextStyle(
                                    color: AppColors.saffronText,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),

                const SizedBox(height: 22),
                _SectionLabel('dash_controls'.tr),
                _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'dash_daily_limit'.tr,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        limit == 0
                            ? 'dash_daily_limit_off'.tr
                            : 'dash_daily_limit_progress'.trParams({
                                'done': '$todayMinutes',
                                'limit': '$limit',
                              }),
                        style: TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 12,
                        ),
                      ),
                      if (limit > 0) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (todayMinutes / limit).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: _divider,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              todayMinutes >= limit
                                  ? AppColors.clay
                                  : AppColors.saffronDeep,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final m in [0, 10, 15, 20, 30, 45, 60])
                            _LimitChip(
                              label: m == 0
                                  ? 'dash_limit_none'.tr
                                  : 'dash_limit_minutes'.trParams({'m': '$m'}),
                              selected: limit == m,
                              onTap: () => parent.setDailyLimitMinutes(m),
                            ),
                        ],
                      ),
                      Divider(height: 28, color: _divider),
                      Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.maroon,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'dash_lock_language'.tr,
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'dash_lock_language_hint'.tr,
                                  style: TextStyle(
                                    color: AppColors.inkSoft,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: locked,
                            activeThumbColor: AppColors.saffronDeep,
                            onChanged: parent.setLanguageLocked,
                          ),
                        ],
                      ),
                      Divider(height: 28, color: _divider),
                      Row(
                        children: [
                          Icon(
                            Icons.quiz_outlined,
                            color: AppColors.maroon,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'dash_chapter_quizzes'.tr,
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'dash_chapter_quizzes_hint'.tr,
                                  style: TextStyle(
                                    color: AppColors.inkSoft,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: chapterQuizzesEnabled,
                            activeThumbColor: AppColors.saffronDeep,
                            onChanged: parent.setChapterQuizzesEnabled,
                          ),
                        ],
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
      final chapterScores = progress.chapterQuizScoresFor(storyId);
      buffer.writeln(
        '  ${'dash_chapter_quizzes_label'.tr}: '
        '${chapterScores.length}/${story.chapters.length}',
      );
    }
    buffer.writeln();

    final weekly = progress.weeklyActivity();
    final openedCount = weekly.where((e) => e.value).length;
    buffer.writeln('dash_weekly_activity_title'.tr.toUpperCase());
    buffer.writeln('$openedCount/7');
    buffer.writeln();

    buffer.writeln('dash_chapter_quiz_perf_title'.tr.toUpperCase());
    final agg = _aggregateChapterQuiz(progress);
    if (agg.chaptersAttempted == 0) {
      buffer.writeln('dash_chapter_quiz_none'.tr);
    } else {
      buffer.writeln(
        'dash_chapter_quiz_perf_summary'.trParams({
          'correct': '${agg.correct}',
          'total': '${agg.total}',
          'chapters': '${agg.chaptersAttempted}',
        }),
      );
    }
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
      progress.readingSecondsFor(storyId) > 0 ||
      progress.chapterQuizScoresFor(storyId).isNotEmpty;

  static _ChapterQuizAggregate _aggregateChapterQuiz(ProgressService progress) {
    var correct = 0;
    var attempted = 0;
    for (final storyId in _storyIds) {
      final scores = progress.chapterQuizScoresFor(storyId);
      attempted += scores.length;
      correct += scores.values.fold(0, (sum, s) => sum + s);
    }
    return _ChapterQuizAggregate(
      correct: correct,
      total: attempted,
      chaptersAttempted: attempted,
    );
  }
}

class _ChapterQuizAggregate {
  final int correct;
  final int total;
  final int chaptersAttempted;
  const _ChapterQuizAggregate({
    required this.correct,
    required this.total,
    required this.chaptersAttempted,
  });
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

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color accent;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: AppColors.isDark ? 0.24 : 0.14),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: AppColors.inkSoft, fontSize: 12)),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
      ),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryFill : AppColors.cream,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AppColors.primaryFill
                  : AppColors.saffron.withValues(alpha: 0.4),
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

/// One story's reading time, completion status and chapter-quiz coverage —
/// broken out from the combined totals above so a parent can tell the two
/// stories apart at a glance.
class _StoryBreakdownCard extends StatelessWidget {
  final String storyId;
  final ProgressService progress;

  const _StoryBreakdownCard({required this.storyId, required this.progress});

  @override
  Widget build(BuildContext context) {
    final story = storyForId(storyId);
    final result = FamilyDashboardScreen._resultFor(progress.all, storyId);
    final started = FamilyDashboardScreen._storyStarted(progress, storyId);
    final minutes = (progress.readingSecondsFor(storyId) / 60).floor();
    final chapterScores = progress.chapterQuizScoresFor(storyId);

    final Color statusColor;
    final String statusText;
    if (result != null) {
      statusColor = AppColors.softGreenDeep;
      statusText = 'dash_status_completed'.tr;
    } else if (started) {
      statusColor = AppColors.goldDeep;
      statusText = 'dash_status_in_progress'.tr;
    } else {
      statusColor = AppColors.inkFaint;
      statusText = 'dash_status_not_started'.tr;
    }

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  story.title,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StoryStatRow(
            icon: Icons.schedule_rounded,
            label: 'dash_reading_time'.tr,
            value: FamilyDashboardScreen._formatMinutes(minutes),
          ),
          const SizedBox(height: 8),
          _StoryStatRow(
            icon: Icons.quiz_rounded,
            label: 'dash_final_quiz_label'.tr,
            value: result != null
                ? '${result.score}/${result.total}'
                : 'dash_final_quiz_not_taken'.tr,
            trailing: result != null
                ? StarRating(stars: result.stars, size: 13)
                : null,
          ),
          const SizedBox(height: 8),
          _StoryStatRow(
            icon: Icons.fact_check_rounded,
            label: 'dash_chapter_quizzes_label'.tr,
            value: '${chapterScores.length}/${story.chapters.length}',
          ),
        ],
      ),
    );
  }
}

class _StoryStatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  const _StoryStatRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.maroon),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 6), trailing!],
      ],
    );
  }
}

/// Seven-dot row for "did the child open the app today, and on each of the
/// last six days" — a reading-consistency glance rather than the exact
/// streak count already shown above.
class _WeeklyActivityRow extends StatelessWidget {
  final ProgressService progress;
  const _WeeklyActivityRow({required this.progress});

  @override
  Widget build(BuildContext context) {
    final days = progress.weeklyActivity();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'dash_weekly_activity_hint'.tr,
          style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < days.length; i++)
              _DayDot(
                date: days[i].key,
                opened: days[i].value,
                isToday: i == days.length - 1,
              ),
          ],
        ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  final DateTime date;
  final bool opened;
  final bool isToday;

  const _DayDot({
    required this.date,
    required this.opened,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: opened ? AppColors.saffronDeep : Colors.transparent,
            border: Border.all(
              color: opened
                  ? AppColors.saffronDeep
                  : AppColors.ink.withValues(alpha: 0.20),
              width: isToday ? 2 : 1.4,
            ),
          ),
          child: opened
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 6),
        Text(
          'day_short_${date.weekday}'.tr,
          style: TextStyle(
            color: isToday ? AppColors.maroon : AppColors.inkFaint,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

/// Aggregate view across both stories' chapter quizzes (3 questions each) —
/// distinct from the final 10-question story quiz shown above.
class _ChapterQuizPerfSummary extends StatelessWidget {
  final ProgressService progress;
  const _ChapterQuizPerfSummary({required this.progress});

  @override
  Widget build(BuildContext context) {
    final agg = FamilyDashboardScreen._aggregateChapterQuiz(progress);
    if (agg.chaptersAttempted == 0) {
      return _EmptyHint('dash_chapter_quiz_none'.tr);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'dash_chapter_quiz_perf_summary'.trParams({
            'correct': '${agg.correct}',
            'total': '${agg.total}',
            'chapters': '${agg.chaptersAttempted}',
          }),
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        for (final storyId in _storyIds) ...[
          _ChapterQuizStoryRow(storyId: storyId, progress: progress),
          if (storyId != _storyIds.last) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ChapterQuizStoryRow extends StatelessWidget {
  final String storyId;
  final ProgressService progress;
  const _ChapterQuizStoryRow({required this.storyId, required this.progress});

  @override
  Widget build(BuildContext context) {
    final story = storyForId(storyId);
    final scores = progress.chapterQuizScoresFor(storyId);
    if (scores.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          story.title,
          style: TextStyle(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var ch = 1; ch <= story.chapters.length; ch++)
              if (scores.containsKey(ch))
                _ChapterScoreChip(chapter: ch, score: scores[ch]!),
          ],
        ),
      ],
    );
  }
}

class _ChapterScoreChip extends StatelessWidget {
  final int chapter;
  final int score;
  const _ChapterScoreChip({required this.chapter, required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 1 ? AppColors.softGreenDeep : AppColors.clay;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${'dash_chapter_short'.trParams({'n': '$chapter'})}: $score/1',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// Compact badge list with earned dates — the same catalog shown on the
/// child's own Profile tab, but list-style rather than a shelf of icons, and
/// without needing to leave the dashboard to see it.
class _EarnedBadgesList extends StatelessWidget {
  final ProgressService progress;
  const _EarnedBadgesList({required this.progress});

  @override
  Widget build(BuildContext context) {
    final earned = allBadges
        .where((b) => progress.earnedBadgeIds.contains(b.id))
        .toList();
    if (earned.isEmpty) return _EmptyHint('dash_badges_none'.tr);

    return Column(
      children: [
        for (var i = 0; i < earned.length; i++) ...[
          if (i > 0) Divider(height: 20, color: FamilyDashboardScreen._divider),
          _BadgeRow(def: earned[i], progress: progress),
        ],
      ],
    );
  }
}

class _BadgeRow extends StatelessWidget {
  final BadgeDef def;
  final ProgressService progress;
  const _BadgeRow({required this.def, required this.progress});

  @override
  Widget build(BuildContext context) {
    final iso = progress.badgeEarnedAt[def.id];
    final dateLabel = iso == null
        ? 'dash_badge_earned_unknown'.tr
        : 'dash_badge_earned_on'.trParams({
            'date': FamilyDashboardScreen._formatDate(DateTime.parse(iso)),
          });

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.gold, AppColors.saffronDeep],
            ),
          ),
          child: Icon(def.icon, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            def.titleKey.tr,
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
        Text(
          dateLabel,
          style: TextStyle(color: AppColors.inkSoft, fontSize: 11),
        ),
      ],
    );
  }
}

/// Simple vertical bar chart of quiz scores over time, oldest to newest.
class _ScoreBarChart extends StatelessWidget {
  final List results;

  const _ScoreBarChart({required this.results});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Y axis: 0 and max, enough to read the bars against.
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${results.first.total}',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 10),
                ),
                Text(
                  '0',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 10),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final r in results)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${r.score}',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Bar height is proportional to score/total; the
                          // parent Column gives it whatever room is left.
                          // Width is capped so a single result reads as a bar
                          // rather than a full-width block of colour.
                          Expanded(
                            child: FractionallySizedBox(
                              alignment: Alignment.bottomCenter,
                              heightFactor: (r.score / r.total).clamp(
                                0.02,
                                1.0,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 46),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        AppColors.saffronDeep,
                                        AppColors.gold,
                                      ],
                                    ),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${r.completedAt.day}/${r.completedAt.month}',
                            style: TextStyle(
                              color: AppColors.inkSoft,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
