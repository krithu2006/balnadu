import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/glossary_service.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';

/// Parent-facing dashboard. Deliberately cooler and denser than the child
/// screens — slate/ink palette, tabular numbers, no confetti.
///
/// It keeps that cooler character in dark mode rather than borrowing the warm
/// storybook palette: the point of this screen is that it reads as the
/// grown-ups' area. The tones are getters so they follow the theme.
class FamilyDashboardScreen extends StatelessWidget {
  const FamilyDashboardScreen({super.key});

  static bool get _dark => AppColors.isDark;

  static Color get _ink =>
      _dark ? const Color(0xFFE6EAF0) : const Color(0xFF2C3440);
  static Color get _slate =>
      _dark ? const Color(0xFFA3AEBC) : const Color(0xFF5A6675);
  static Color get _surface =>
      _dark ? const Color(0xFF14171C) : const Color(0xFFF7F8FA);
  static Color get _card => _dark ? const Color(0xFF1F242B) : Colors.white;
  static Color get _accent =>
      _dark ? const Color(0xFF7FB3D5) : const Color(0xFF3E6D8E);
  static Color get _border =>
      _dark ? const Color(0xFF2E353E) : const Color(0xFFE6E9EE);
  static Color get _chipIdle =>
      _dark ? const Color(0xFF262C34) : const Color(0xFFF2F4F7);
  static Color get _danger =>
      _dark ? const Color(0xFFE08A82) : const Color(0xFFC0564F);

  @override
  Widget build(BuildContext context) {
    final progress = Get.find<ProgressService>();
    final parent = Get.find<ParentService>();
    final glossary = Get.find<GlossaryService>();

    return Obx(() {
      final history = progress.all;
      final totalMinutes = (progress.totalReadingSeconds.value / 60).floor();
      final todayMinutes = (progress.todayReadingSeconds.value / 60).floor();
      final limit = parent.dailyLimitMinutes.value;
      final locked = parent.languageLocked.value;
      final mostRead = progress.mostReadLanguage;
      final words = progress.wordsLearned.toList();

      return Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _card,
          surfaceTintColor: _card,
          foregroundColor: _ink,
          elevation: 0.5,
          title: Text(
            'family_dashboard'.tr,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _SectionLabel('dash_overview'.tr),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.schedule_rounded,
                      value: _formatMinutes(totalMinutes),
                      label: 'dash_total_reading'.tr,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.menu_book_rounded,
                      value: '${progress.storiesCompleted}',
                      label: 'dash_stories_completed'.tr,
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
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.emoji_events_rounded,
                      value: '${progress.longestStreak.value}',
                      label: 'dash_longest_streak'.tr,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Panel(
                child: Row(
                  children: [
                    Icon(Icons.translate_rounded, color: _accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'dash_most_read_language'.tr,
                        style: TextStyle(color: _slate, fontSize: 13),
                      ),
                    ),
                    Text(
                      mostRead == null
                          ? '—'
                          : (LanguageService.labels[mostRead] ?? mostRead),
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),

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
              _SectionLabel('dash_story_history'.tr),
              _Panel(
                child: history.isEmpty
                    ? _EmptyHint('dash_no_stories'.tr)
                    : Column(
                        children: [
                          for (var i = 0; i < history.length; i++) ...[
                            if (i > 0) Divider(height: 20, color: _border),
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
                                          color: _ink,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatDate(history[i].completedAt),
                                        style: TextStyle(
                                          color: _slate,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${history[i].score}/${history[i].total}',
                                  style: TextStyle(
                                    color: _accent,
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
                                color: _accent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _accent.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                glossary.byId(id)?.term ?? id,
                                style: TextStyle(
                                  color: _accent,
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
                        color: _ink,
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
                      style: TextStyle(color: _slate, fontSize: 12),
                    ),
                    if (limit > 0) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (todayMinutes / limit).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: _border,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            todayMinutes >= limit ? _danger : _accent,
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
                    Divider(height: 28, color: _border),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: _accent,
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
                                  color: _ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'dash_lock_language_hint'.tr,
                                style: TextStyle(color: _slate, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: locked,
                          activeThumbColor: _accent,
                          onChanged: parent.setLanguageLocked,
                        ),
                      ],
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

  static String _formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: FamilyDashboardScreen._slate,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FamilyDashboardScreen._card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamilyDashboardScreen._border),
      ),
      child: child,
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FamilyDashboardScreen._card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamilyDashboardScreen._border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: FamilyDashboardScreen._accent),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: FamilyDashboardScreen._ink,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: FamilyDashboardScreen._slate, fontSize: 12),
          ),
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
        style: TextStyle(color: FamilyDashboardScreen._slate, fontSize: 13),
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
            color: selected
                ? FamilyDashboardScreen._accent
                : FamilyDashboardScreen._chipIdle,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? FamilyDashboardScreen._accent
                  : FamilyDashboardScreen._border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : FamilyDashboardScreen._ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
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
                  style: TextStyle(
                    color: FamilyDashboardScreen._slate,
                    fontSize: 10,
                  ),
                ),
                Text(
                  '0',
                  style: TextStyle(
                    color: FamilyDashboardScreen._slate,
                    fontSize: 10,
                  ),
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
                              color: FamilyDashboardScreen._ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Bar height is proportional to score/total; the
                          // parent Column gives it whatever room is left.
                          Expanded(
                            child: FractionallySizedBox(
                              alignment: Alignment.bottomCenter,
                              heightFactor: (r.score / r.total).clamp(
                                0.02,
                                1.0,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: FamilyDashboardScreen._accent,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${r.completedAt.day}/${r.completedAt.month}',
                            style: TextStyle(
                              color: FamilyDashboardScreen._slate,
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
