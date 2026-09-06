import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/responsive_layout.dart';
import 'comic_reader_screen.dart';
import 'story_reader_screen.dart';

/// Where a child stands in one reading mode (Story or Comic) for the
/// Read Story / Read Comic cards on the detail screen. Built from
/// [ProgressService]'s existing per-story position maps and quiz-result
/// records — no new progress storage.
class _ResumeState {
  final bool started;
  final bool completed;

  /// e.g. "Chapter 2 • 65%" — null unless [started] and not [completed].
  final String? detail;

  /// 0–1, how far through this mode the child has gone. Null unless
  /// [started] and not [completed].
  final double? fraction;

  // ignore: unused_element
  const _ResumeState.notStarted()
    : started = false,
      completed = false,
      detail = null,
      fraction = null;

  // ignore: unused_element
  const _ResumeState.inProgress({required this.detail, required this.fraction})
    : started = true,
      completed = false;

  // ignore: unused_element
  const _ResumeState.completed()
    : started = true,
      completed = true,
      detail = null,
      fraction = null;
}

class BahubaliTitleParts {
  final String title;
  final String subtitle;

  const BahubaliTitleParts(this.title, this.subtitle);

  factory BahubaliTitleParts.fromStory(Story story) {
    if (story.subtitle.isNotEmpty) {
      return BahubaliTitleParts(story.title, story.subtitle);
    }
    final parts = story.title.split(' — ');
    if (parts.length < 2) return BahubaliTitleParts(story.title, '');
    return BahubaliTitleParts(parts.first, parts.skip(1).join(' — '));
  }
}

/// Uses the same concise localized title that Home, Search, and Profile use.
/// Story.title can be the longer prose title, so it is intentionally not the
/// display source for this screen's heading or app bar.
String storyDetailDisplayTitle(Story story) => switch (story.id) {
  'bahubali' => 'home_bahubali_name'.tr,
  'shravanabelagola' => 'home_shravanabelagola_name'.tr,
  'parshvanath' => 'home_parshvanath_name'.tr,
  _ => story.title,
};

String storyDetailAppBarTitle(Story story) => storyDetailDisplayTitle(story);

String storyDetailHeroPath(Story story) => story.id == 'parshvanath'
    ? 'assets/images/template/parshvanath/2.png'
    : story.coverImagePath;

/// The detail screen deliberately has a richer, warmer glass material than
/// resting cards elsewhere: these controls float over full-bleed story art.
Color _storyGlassFill() => AppColors.isDark
    ? Color.alphaBlend(
        AppColors.gold.withValues(alpha: .17),
        AppColors.creamCard,
      ).withValues(alpha: .96)
    : AppColors.creamCard.withValues(alpha: .68);

Border _storyGoldBorder({bool strong = false}) => Border.all(
  color: AppColors.gold.withValues(alpha: AppColors.isDark ? .84 : .68),
  width: strong ? 1.6 : 1.15,
);

List<BoxShadow> _storyGoldGlow({bool strong = false}) => [
  BoxShadow(
    color: AppColors.gold.withValues(
      alpha: AppColors.isDark ? (strong ? .48 : .30) : (strong ? .26 : .16),
    ),
    blurRadius: strong ? 28 : 19,
    spreadRadius: strong ? .5 : 0,
  ),
  BoxShadow(
    color: AppColors.shadow.withValues(alpha: AppColors.isDark ? .70 : .18),
    blurRadius: strong ? 22 : 16,
    offset: const Offset(0, 7),
  ),
];

_ResumeState _storyResumeState(Story story, int savedPosition) {
  if (savedPosition <= 0 || story.pages.isEmpty) {
    return const _ResumeState.notStarted();
  }
  final index = savedPosition.clamp(0, story.pages.length - 1);
  return _ResumeState.inProgress(
    detail: 'story_progress_detail'.trParams({
      'n': '${story.pages[index].chapter}',
      'percent': '${(((index + 1) / story.pages.length) * 100).round()}',
    }),
    fraction: ((index + 1) / story.pages.length).clamp(.01, .99),
  );
}

_ResumeState _comicResumeState(Story story, int savedPosition) {
  if (savedPosition <= 0 || story.comicPageCount <= 0) {
    return const _ResumeState.notStarted();
  }
  final index = savedPosition.clamp(0, story.comicPageCount - 1);
  return _ResumeState.inProgress(
    detail: 'comic_progress_detail'.trParams({
      'n': '${index + 1}',
      'percent': '${(((index + 1) / story.comicPageCount) * 100).round()}',
    }),
    fraction: ((index + 1) / story.comicPageCount).clamp(.01, .99),
  );
}

class BahubaliDetailScreen extends StatelessWidget {
  final ValueChanged<int>? onTabSelected;
  final Story? storyOverride;

  const BahubaliDetailScreen({
    super.key,
    this.onTabSelected,
    this.storyOverride,
  });

  void _selectTab(int index) {
    Get.back();
    if (index == 0 || onTabSelected == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onTabSelected!(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild the glass and glow for a new color palette.
    final language = Get.find<LanguageService>();
    final progress = Get.find<ProgressService>();
    return Obx(() {
      language.currentLocale.value;
      final story = storyOverride == null
          ? bahubaliStory()
          : storyForId(storyOverride!.id);
      final storyParts = BahubaliTitleParts.fromStory(story);
      final copy = BahubaliTitleParts(
        storyDetailDisplayTitle(story),
        storyParts.subtitle,
      );
      // The reader screens keep these maps up to date and use the same
      // values on launch to resume. Reading them here makes the compact
      // button treatment update immediately after returning from a reader.
      final storyResume = _storyResumeState(
        story,
        progress.readerPositions[story.id] ?? 0,
      );
      final comicResume = _comicResumeState(
        story,
        progress.comicPositions[story.id] ?? 0,
      );
      return Scaffold(
        backgroundColor: AppColors.cream,
        extendBody: true,
        body: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                child: ResponsiveContent(
                  maxWidth: 760,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final shortViewport = constraints.maxHeight < 600;
                      final content = _LiquidStoryDetail(
                        story: story,
                        copy: copy,
                        onBack: Get.back,
                        expandHero: !shortViewport,
                        storyResume: storyResume,
                        comicResume: comicResume,
                      );
                      return shortViewport
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                              child: content,
                            )
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 84),
                              child: content,
                            );
                    },
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GlassNavCluster(
                selectedIndex: 0,
                onDestinationSelected: _selectTab,
                homeLabel: 'home'.tr,
                searchLabel: 'search'.tr,
                profileLabel: 'profile'.tr,
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _LiquidStoryDetail extends StatelessWidget {
  final Story story;
  final BahubaliTitleParts copy;
  final VoidCallback onBack;
  final bool expandHero;
  final _ResumeState storyResume;
  final _ResumeState comicResume;

  const _LiquidStoryDetail({
    required this.story,
    required this.copy,
    required this.onBack,
    required this.expandHero,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _StoryDetailHeader(title: copy.title, onBack: onBack),
      const SizedBox(height: 10),
      if (expandHero)
        Expanded(child: _DetailHero(assetPath: storyDetailHeroPath(story)))
      else
        SizedBox(
          height: 180,
          child: _DetailHero(assetPath: storyDetailHeroPath(story)),
        ),
      const SizedBox(height: 12),
      _LiquidTitleBlock(copy: copy),
      const SizedBox(height: 12),
      _LiquidStoryStats(story: story),
      const SizedBox(height: 12),
      _LiquidReadingActions(
        story: story,
        storyResume: storyResume,
        comicResume: comicResume,
      ),
    ],
  );
}

class _StoryDetailHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _StoryDetailHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _RoundGlassButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icons.arrow_back_rounded,
            onTap: onBack,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 66),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              key: const ValueKey('story_detail_appbar_title'),
              textAlign: TextAlign.center,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 25,
                ),
              ),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.centerRight,
          child: _CompactStoryLanguagePicker(),
        ),
      ],
    ),
  );
}

class _RoundGlassButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _RoundGlassButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    borderRadius: BorderRadius.circular(26),
    fill: _storyGlassFill(),
    border: _storyGoldBorder(),
    boxShadow: _storyGoldGlow(),
    child: SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.goldText),
      ),
    ),
  );
}

class _CompactStoryLanguagePicker extends StatelessWidget {
  const _CompactStoryLanguagePicker();

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();
    final parent = Get.find<ParentService>();
    return Obx(() {
      final current = language.currentLocale.value;
      final locked = parent.languageLocked.value;
      return PopupMenuButton<Locale>(
        key: const ValueKey('story_detail_language_picker'),
        tooltip: 'Language',
        enabled: !locked,
        onSelected: language.setLanguage,
        offset: const Offset(0, 52),
        elevation: 0,
        color: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        itemBuilder: (context) => [
          PopupMenuItem<Locale>(
            // The panel owns its row taps. Keeping the outer menu item
            // disabled prevents PopupMenuButton from treating the entire
            // panel as one selectable row while still retaining its anchored
            // route and built-in outside-tap dismissal.
            enabled: false,
            padding: EdgeInsets.zero,
            height: 162,
            child: _StoryLanguagePopupPanel(
              current: current,
              onSelected: language.setLanguage,
            ),
          ),
        ],
        child: GlassSurface.chrome(
          borderRadius: BorderRadius.circular(24),
          fill: _storyGlassFill(),
          border: _storyGoldBorder(),
          boxShadow: _storyGoldGlow(),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.goldTintSoft.withValues(
                    alpha: AppColors.isDark ? .18 : .32,
                  ),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  locked ? Icons.lock_rounded : Icons.language_rounded,
                  size: 17,
                  color: AppColors.goldText,
                ),
                const SizedBox(width: 5),
                Text(
                  current.languageCode.toUpperCase(),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _StoryLanguagePopupPanel extends StatelessWidget {
  final Locale current;
  final ValueChanged<Locale> onSelected;

  const _StoryLanguagePopupPanel({
    required this.current,
    required this.onSelected,
  });

  static const _names = {'en': 'English', 'hi': 'हिंदी', 'kn': 'ಕನ್ನಡ'};

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: GlassSurface.overlay(
      borderRadius: BorderRadius.circular(22),
      fill: _storyGlassFill(),
      border: _storyGoldBorder(strong: true),
      boxShadow: _storyGoldGlow(strong: true),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final locale in LanguageService.supported) ...[
            _LanguageMenuRow(
              label: _names[locale.languageCode]!,
              selected: locale.languageCode == current.languageCode,
              onTap: () {
                Navigator.of(context).pop();
                // Let the popup route finish its dismissal before the shared
                // language service rebuilds the app for the new locale.
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onSelected(locale),
                );
              },
            ),
            if (locale != LanguageService.supported.last)
              const SizedBox(height: 5),
          ],
        ],
      ),
    ),
  );
}

class _LanguageMenuRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageMenuRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 176,
    child: GlassSurface.overlay(
      borderRadius: BorderRadius.circular(14),
      fill: _storyGlassFill(),
      border: _storyGoldBorder(),
      boxShadow: _storyGoldGlow(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: SizedBox(
              height: 38,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_rounded, color: AppColors.gold, size: 23),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LiquidTitleBlock extends StatelessWidget {
  final BahubaliTitleParts copy;

  const _LiquidTitleBlock({required this.copy});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.eco_rounded, size: 23, color: AppColors.goldDeep),
          const SizedBox(width: 9),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                copy.title,
                key: const ValueKey('story_detail_heading'),
                textAlign: TextAlign.center,
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    color: AppColors.ink,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Icon(Icons.eco_rounded, size: 23, color: AppColors.goldDeep),
        ],
      ),
      if (copy.subtitle.isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(
          copy.subtitle,
          key: const ValueKey('story_detail_subtitle'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.inkSoft,
            height: 1.15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
      const SizedBox(height: 5),
      const _GoldRule(width: 114),
    ],
  );
}

class _LiquidStoryStats extends StatelessWidget {
  final Story story;

  const _LiquidStoryStats({required this.story});

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    borderRadius: BorderRadius.circular(22),
    fill: _storyGlassFill(),
    border: _storyGoldBorder(strong: true),
    boxShadow: _storyGoldGlow(strong: true),
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        _LiquidStat(
          icon: Icons.movie_filter_outlined,
          value: '${story.pages.length}',
          label: 'scenes'.tr,
        ),
        _StatDivider(),
        _LiquidStat(
          icon: Icons.schedule_rounded,
          value: '~${story.readingTimeMinutes}',
          label: 'min_read'.tr,
        ),
        _StatDivider(),
        _LiquidStat(
          icon: Icons.auto_stories_outlined,
          value: '${story.comicPageCount}',
          label: 'comic_pages'.tr,
        ),
      ],
    ),
  );
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 46,
    color: AppColors.glassBorder.withValues(alpha: .75),
  );
}

class _LiquidStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _LiquidStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 21, color: AppColors.goldDeep),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w900,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _LiquidReadingActions extends StatelessWidget {
  final Story story;
  final _ResumeState storyResume;
  final _ResumeState comicResume;

  const _LiquidReadingActions({
    required this.story,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _LiquidActionButton(
          key: const ValueKey('story_detail_read_story'),
          icon: Icons.menu_book_rounded,
          label: 'read_story'.tr,
          resume: storyResume,
          onTap: () => Get.to(() => StoryReaderScreen(story: story)),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _LiquidActionButton(
          key: const ValueKey('story_detail_read_comic'),
          icon: Icons.auto_stories_rounded,
          label: 'read_comic'.tr,
          resume: comicResume,
          onTap: () => Get.to(() => ComicReaderScreen(story: story)),
        ),
      ),
    ],
  );
}

class _LiquidActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final _ResumeState resume;
  final VoidCallback onTap;

  const _LiquidActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.resume,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    borderRadius: BorderRadius.circular(22),
    fill: _storyGlassFill(),
    border: _storyGoldBorder(strong: true),
    boxShadow: _storyGoldGlow(strong: true),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: resume.started ? 72 : 58,
          child: resume.started
              ? _CompactResumeAction(icon: icon, resume: resume)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 24, color: AppColors.goldText),
                    const SizedBox(width: 7),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w900,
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

class _CompactResumeAction extends StatelessWidget {
  final IconData icon;
  final _ResumeState resume;

  const _CompactResumeAction({required this.icon, required this.resume});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: AppColors.goldText),
            const SizedBox(width: 5),
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  'continue_reading'.tr,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(
            resume.detail!,
            key: const ValueKey('story_detail_resume_detail'),
            maxLines: 1,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            key: const ValueKey('story_detail_resume_progress'),
            value: resume.fraction,
            minHeight: 3,
            backgroundColor: AppColors.gold.withValues(alpha: .18),
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.gold),
          ),
        ),
      ],
    ),
  );
}

class _DetailHero extends StatelessWidget {
  final String assetPath;

  const _DetailHero({required this.assetPath});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: _storyGoldBorder(strong: true),
        boxShadow: _storyGoldGlow(strong: true),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Image.asset(
          key: const ValueKey('story_detail_hero_image'),
          assetPath,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) => ColoredBox(
            color: AppColors.parchment,
            child: Center(
              child: Icon(
                Icons.auto_stories_rounded,
                color: AppColors.maroon,
                size: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ignore: unused_element
class _DetailInformation extends StatelessWidget {
  final Story story;
  final BahubaliTitleParts copy;
  final bool compact;
  final bool showDescription;
  final _ResumeState storyResume;
  final _ResumeState comicResume;

  const _DetailInformation({
    required this.story,
    required this.copy,
    required this.compact,
    required this.showDescription,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TitleSection(copy: copy, compact: compact),
        SizedBox(height: compact ? 8 : 12),
        _StoryMetadata(story: story, compact: compact),
        if (showDescription) ...[
          SizedBox(height: compact ? 8 : 14),
          Text(
            story.description,
            key: const ValueKey('story_detail_description'),
            textAlign: TextAlign.center,
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
              height: compact ? 1.2 : 1.35,
              fontSize: compact ? 12.4 : 14.2,
            ),
          ),
        ],
        SizedBox(height: compact ? 10 : 18),
        _ReadingChoices(
          story: story,
          compact: compact,
          storyResume: storyResume,
          comicResume: comicResume,
        ),
      ],
    );
  }
}

class BalnaduMark extends StatelessWidget {
  final double size;

  const BalnaduMark({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.goldTint,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.creamCard.withValues(alpha: .86),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? .54 : .17,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.temple_hindu_rounded,
            size: size * .52,
            color: AppColors.maroonDeep,
          ),
          Positioned(
            bottom: size * .14,
            child: Icon(
              Icons.menu_book_rounded,
              size: size * .42,
              color: AppColors.maroonDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleSection extends StatelessWidget {
  final BahubaliTitleParts copy;
  final bool compact;

  const _TitleSection({required this.copy, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.eco_rounded,
                color: AppColors.goldDeep,
                size: compact ? 12 : 15,
              ),
              SizedBox(width: compact ? 4 : 6),
              Flexible(
                child: Text(
                  copy.title,
                  key: const ValueKey('story_detail_heading'),
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.ink,
                      fontSize: compact ? 24 : 31,
                      height: compact ? 1.0 : 1.08,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              SizedBox(width: compact ? 4 : 6),
              Icon(
                Icons.eco_rounded,
                color: AppColors.goldDeep,
                size: compact ? 12 : 15,
              ),
            ],
          ),
        ),
        if (copy.subtitle.isNotEmpty) ...[
          SizedBox(height: compact ? 2 : 3),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 18),
            child: Text(
              copy.subtitle,
              key: const ValueKey('story_detail_subtitle'),
              softWrap: true,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.inkSoft,
                fontSize: compact ? 12.2 : 14.5,
                height: compact ? 1.1 : 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        SizedBox(height: compact ? 2 : 4),
        _GoldRule(width: compact ? 96 : 142),
      ],
    );
  }
}

class _GoldRule extends StatelessWidget {
  final double width;

  const _GoldRule({required this.width});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: width * .42,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .42),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.spa_rounded, size: 15, color: AppColors.goldDeep),
        ),
        Container(
          width: width * .42,
          height: 1,
          color: AppColors.goldDeep.withValues(alpha: .42),
        ),
      ],
    );
  }
}

class _StoryMetadata extends StatelessWidget {
  final Story story;
  final bool compact;

  const _StoryMetadata({required this.story, required this.compact});

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String, Key)>[
      if (story.chapters.isNotEmpty)
        (
          Icons.menu_book_rounded,
          '${story.chapters.length}',
          'chapters'.tr,
          const ValueKey('story_detail_metadata_chapters'),
        ),
      (
        Icons.movie_creation_outlined,
        '${story.pages.length}',
        'scenes'.tr,
        const ValueKey('story_detail_metadata_scenes'),
      ),
      (
        Icons.schedule_rounded,
        '~${story.readingTimeMinutes}',
        'min_read'.tr,
        const ValueKey('story_detail_metadata_read_time'),
      ),
      (
        Icons.auto_stories_rounded,
        '${story.comicPageCount}',
        'comic_pages'.tr,
        const ValueKey('story_detail_metadata_comic_pages'),
      ),
    ];

    return GlassSurface(
      blurSigma: 10,
      borderRadius: BorderRadius.circular(19),
      padding: EdgeInsets.symmetric(horizontal: 5, vertical: compact ? 5 : 9),
      border: Border.all(
        color: AppColors.goldDeep.withValues(alpha: .22),
        width: 1,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 420 ? 2 : items.length;
          final itemWidth = constraints.maxWidth / columns;
          return Wrap(
            alignment: WrapAlignment.center,
            runSpacing: compact ? 5 : 10,
            children: [
              for (final item in items)
                SizedBox(
                  width: itemWidth,
                  child: _MetadataItem(item: item, compact: compact),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  final (IconData, String, String, Key) item;
  final bool compact;

  const _MetadataItem({required this.item, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: item.$4,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(item.$1, size: compact ? 15 : 19, color: AppColors.goldDeep),
        SizedBox(height: compact ? 1 : 3),
        Text(
          item.$2,
          textAlign: TextAlign.center,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: compact ? 16 : 20,
              height: .95,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(height: compact ? 1 : 2),
        Text(
          item.$3,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontSize: compact ? 8.5 : 9.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ReadingChoices extends StatelessWidget {
  final Story story;
  final bool compact;
  final _ResumeState storyResume;
  final _ResumeState comicResume;

  const _ReadingChoices({
    required this.story,
    required this.compact,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ReadingChoice(
              title: 'read_story'.tr,
              icon: Icons.menu_book_rounded,
              color: AppColors.goldTintSoft,
              accentColor: AppColors.goldDeep,
              compact: compact,
              resume: storyResume,
              // Opening the reader always resumes automatically — it reads
              // ProgressService.readerPosition in its own onInit(). Nothing
              // special is needed here for the in-progress/completed cases.
              onTap: () => Get.to(() => StoryReaderScreen(story: story)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ReadingChoice(
              title: 'read_comic'.tr,
              icon: Icons.auto_stories_rounded,
              color: AppColors.creamWarm,
              // Existing "soft pink" accent: AppColors.maroon is a deep
              // burgundy in light mode but a warm rose in dark — this card
              // already used it for its icon before this change.
              accentColor: AppColors.maroonDeep,
              compact: compact,
              resume: comicResume,
              onTap: () => Get.to(() => ComicReaderScreen(story: story)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingChoice extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Color accentColor;
  final bool compact;
  final _ResumeState resume;
  final VoidCallback onTap;

  const _ReadingChoice({
    required this.title,
    required this.icon,
    required this.color,
    required this.accentColor,
    required this.compact,
    required this.resume,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // The not-started layout is untouched from before this feature — icon
    // and title centered as one unit. The resume layout (in progress or
    // completed) only replaces it once there's actually something to show,
    // so a brand-new story's cards look exactly as they always have.
    final iconSize = resume.started
        ? (compact ? 25.0 : 32.0)
        : (compact ? 36.0 : 48.0);

    return GlassSurface(
      borderRadius: BorderRadius.circular(22),
      fill: color.withValues(alpha: .48),
      border: Border.all(color: AppColors.goldDeep.withValues(alpha: .30)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // Opening either reader already resumes automatically from the
          // saved position (ReaderController/ComicController read it in
          // onInit()) and a completed story restarts at scene 0 the same way
          // it always has — so one onTap covers every state.
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 9 : 12,
              vertical: resume.started ? (compact ? 8 : 10) : 0,
            ),
            child: resume.started
                ? _ResumeContent(
                    title: title,
                    icon: icon,
                    iconSize: iconSize,
                    accentColor: accentColor,
                    compact: compact,
                    resume: resume,
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ChoiceIcon(
                        icon: icon,
                        size: iconSize,
                        color: accentColor,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppFonts.display(
                            Get.locale,
                            base: TextStyle(
                              color: AppColors.ink,
                              fontSize: compact ? 15.5 : 17,
                              fontWeight: FontWeight.w800,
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
}

class _ChoiceIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;

  const _ChoiceIcon({
    required this.icon,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.creamCard.withValues(alpha: .78),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: .30)),
      ),
      child: Icon(icon, color: color, size: size * .55),
    );
  }
}

/// The Read Story / Read Comic card body once there's a saved position to
/// show — either mid-way through, or completed.
class _ResumeContent extends StatelessWidget {
  final String title;
  final IconData icon;
  final double iconSize;
  final Color accentColor;
  final bool compact;
  final _ResumeState resume;

  const _ResumeContent({
    required this.title,
    required this.icon,
    required this.iconSize,
    required this.accentColor,
    required this.compact,
    required this.resume,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChoiceIcon(icon: icon, size: iconSize, color: accentColor),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    color: AppColors.ink,
                    fontSize: compact ? 13.5 : 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                // No leading icon here — at the card's narrowest widths
                // (360dp) an icon + gap was enough to force this text to
                // truncate. A checkmark is folded straight into the
                // completed string instead of a separate icon.
                resume.completed
                    ? '${'dash_status_completed'.tr} ✓'
                    : 'continue_reading'.tr,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accentColor,
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!resume.completed) ...[
                const SizedBox(height: 3),
                Text(
                  resume.detail!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontSize: compact ? 9.5 : 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: resume.fraction,
                    minHeight: 4,
                    backgroundColor: accentColor.withValues(alpha: .16),
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!resume.completed) ...[
          const SizedBox(width: 1),
          Icon(
            Icons.chevron_right_rounded,
            size: compact ? 15 : 17,
            color: accentColor,
          ),
        ],
      ],
    );
  }
}
