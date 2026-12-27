import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/comic_catalog.dart';
import '../data/padmavathi_hombucha_story.dart';
import '../data/sample_stories.dart';
import '../data/retired_story_history.dart';
import '../widgets/reading_access_gate.dart' show StoryUnavailableNotice;
import '../data/story_artwork_dimensions.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/glass.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/heritage_surface.dart';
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

/// The localized story metadata is the single visible title source.
String storyDetailDisplayTitle(Story story) => story.title;

String storyDetailAppBarTitle(Story story) => story.displayTitle;

String storyDetailHeroPath(Story story) =>
    story.heroImagePath.isNotEmpty ? story.heroImagePath : story.coverImagePath;

/// Keeps the registered source intact while selecting a better composed
/// bundled illustration for the compact Story Detail frame.
String storyDetailArtworkPath(Story story) => switch (story.id) {
  'chanakya_muni' => 'assets/stories/chanakya_muni/thumbnail.jpg',
  'namokara_mantra_mahime' ||
  'shravanabelagola' ||
  'vidyucchora' when story.coverImagePath.isNotEmpty => story.coverImagePath,
  _ => storyDetailHeroPath(story),
};

/// The detail screen deliberately has a richer, warmer glass material than
/// resting cards elsewhere: these controls float over full-bleed story art.
Color _storyGlassFill() => AppColors.glassFillStrong;

Border _storyGoldBorder({bool strong = false}) => Border.all(
  color: AppColors.goldText.withValues(alpha: strong ? .26 : .16),
  width: 1,
);

List<BoxShadow> _storyGoldGlow({bool strong = false}) =>
    strong ? AppColors.glassShadowLifted : AppColors.glassShadow;

_ResumeState _storyResumeState(Story story, int savedPosition) {
  if (savedPosition <= 0 || story.pages.isEmpty) {
    return const _ResumeState.notStarted();
  }
  final index = savedPosition.clamp(0, story.pages.length - 1);
  // Prose stories are chapterless. This line used to be built from a
  // "Chapter @n • @percent%" string, which left it pinned to "Chapter 1"
  // for the whole story in every language; that key has since been deleted.
  // 'resume_at_scene' says where the child actually is and is already
  // translated in all three languages — note Hindi and Kannada put the
  // total first, so the whole phrase has to come from trParams rather than
  // being assembled from pieces here. Only the " • @percent%" tail is
  // composed, and that much is spelled identically in every locale.
  final scene = 'resume_at_scene'.trParams({
    'n': '${index + 1}',
    'total': '${story.pages.length}',
  });
  final percent = (((index + 1) / story.pages.length) * 100).round();
  return _ResumeState.inProgress(
    detail: '$scene • $percent%',
    fraction: ((index + 1) / story.pages.length).clamp(.01, .99),
  );
}

_ResumeState _comicResumeState(int pageCount, int savedPosition) {
  if (savedPosition <= 0 || pageCount <= 0) {
    return const _ResumeState.notStarted();
  }
  final index = savedPosition.clamp(0, pageCount - 1);
  return _ResumeState.inProgress(
    detail: 'comic_progress_detail'.trParams({
      'n': '${index + 1}',
      'percent': '${(((index + 1) / pageCount) * 100).round()}',
    }),
    fraction: ((index + 1) / pageCount).clamp(.01, .99),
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
    if (storyOverride case final story? when isRetiredStory(story.id)) {
      return const StoryUnavailableNotice();
    }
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
      final comicTotal = actualComicPageCount(story);
      final comicResume = _comicResumeState(
        comicTotal,
        progress.comicPositions[story.id] ?? 0,
      );
      return Scaffold(
        backgroundColor: AppColors.cream,
        extendBody: true,
        body: Stack(
          children: [
            const Positioned.fill(child: HeritageSurface(strength: .89)),
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: ResponsiveContent(
                  maxWidth: 760,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final systemClearance =
                          GlassNavCluster.bottomSystemClearance(context);
                      final bottomClearance =
                          kGlassNavClusterInset + systemClearance + 12;
                      final shortViewport =
                          constraints.maxHeight - bottomClearance < 490 ||
                          MediaQuery.textScalerOf(context).scale(16) > 20;
                      final content = _LiquidStoryDetail(
                        story: story,
                        copy: copy,
                        heroMinimum: (constraints.maxWidth * .58).clamp(
                          164.0,
                          280.0,
                        ),
                        expandHero: !shortViewport,
                        sectionGap: shortViewport
                            ? 12
                            : 12 +
                                  ((constraints.maxHeight - 650) * .09).clamp(
                                    0.0,
                                    20.0,
                                  ),
                        storyResume: storyResume,
                        comicResume: comicResume,
                        comicTotal: comicTotal,
                      );
                      final header = _StoryDetailHeader(
                        title: storyDetailAppBarTitle(story),
                        preferSingleLine: story.shortTitle != null,
                        onBack: Get.back,
                      );
                      // The rider and sacred image occupy the upper part of
                      // this illustration. Give them a clear frame below chrome.
                      final heroTop = story.id == padmavathiHombuchaId
                          ? 68.0
                          : 8.0;
                      return FloatingPageOverlay(
                        protectScrollUnder: false,
                        header: header,
                        child: shortViewport
                            ? FloatingPageScrollView(
                                underlapAtRest: true,
                                key: const ValueKey('story_detail_scroll'),
                                padding: EdgeInsets.fromLTRB(
                                  14,
                                  heroTop,
                                  14,
                                  bottomClearance,
                                ),
                                child: content,
                              )
                            : Padding(
                                padding: EdgeInsets.fromLTRB(
                                  14,
                                  heroTop,
                                  14,
                                  bottomClearance,
                                ),
                                child: content,
                              ),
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
  final double heroMinimum;
  final bool expandHero;
  final double sectionGap;
  final int comicTotal;
  final _ResumeState storyResume;
  final _ResumeState comicResume;

  const _LiquidStoryDetail({
    required this.story,
    required this.copy,
    required this.heroMinimum,
    required this.expandHero,
    required this.sectionGap,
    required this.comicTotal,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      if (expandHero)
        Flexible(
          child: _DetailHero(
            assetPath: storyDetailArtworkPath(story),
            fallbackPath: story.cardBannerPath,
          ),
        )
      else
        SizedBox(
          height: heroMinimum,
          child: _DetailHero(
            assetPath: storyDetailArtworkPath(story),
            fallbackPath: story.cardBannerPath,
          ),
        ),
      SizedBox(height: sectionGap),
      _LiquidTitleBlock(copy: copy),
      SizedBox(height: sectionGap),
      if (expandHero) const SizedBox.shrink(),
      _LiquidStoryStats(story: story, comicTotal: comicTotal),
      SizedBox(height: sectionGap),
      if (expandHero) const SizedBox.shrink(),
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
  final bool preferSingleLine;
  final VoidCallback onBack;

  const _StoryDetailHeader({
    required this.title,
    required this.preferSingleLine,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) => FloatingPageHeader(
    title: title,
    balanceStoryTitle: true,
    fitTitle: true,
    preferSingleLine: preferSingleLine,
    centerTitle: false,
    onBack: onBack,
    titleKey: const ValueKey('story_detail_appbar_title'),
    trailing: const LanguageToggleButton(
      circular: true,
      popupKey: ValueKey('story_detail_language_picker'),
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

  final int comicTotal;

  const _LiquidStoryStats({required this.story, required this.comicTotal});

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    lens: Lens.control,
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
          value: '$comicTotal',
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
  Widget build(BuildContext context) {
    final storyButton = _LiquidActionButton(
      key: const ValueKey('story_detail_read_story'),
      icon: Icons.menu_book_rounded,
      accent: AppColors.goldText,
      label: 'read_story'.tr,
      resume: storyResume,
      onTap: () {
        requestAcceptedLightHaptic();
        Get.to(() => StoryReaderScreen(story: story));
      },
    );
    final comicButton = _LiquidActionButton(
      key: const ValueKey('story_detail_read_comic'),
      icon: Icons.view_quilt_rounded,
      accent: Color.lerp(AppColors.ink, AppColors.violet, .65)!,
      label: 'read_comic'.tr,
      resume: comicResume,
      onTap: () {
        requestAcceptedLightHaptic();
        Get.to(() => ComicReaderScreen(story: story));
      },
    );
    if (MediaQuery.textScalerOf(context).scale(16) > 24) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [storyButton, const SizedBox(height: 10), comicButton],
      );
    }
    return Row(
      children: [
        Expanded(child: storyButton),
        const SizedBox(width: 10),
        Expanded(child: comicButton),
      ],
    );
  }
}

class _LiquidActionButton extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String label;
  final _ResumeState resume;
  final VoidCallback onTap;

  const _LiquidActionButton({
    super.key,
    required this.icon,
    required this.accent,
    required this.label,
    required this.resume,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final title = Text(
      label,
      maxLines: largeText ? null : 1,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w900,
      ),
    );
    return SpringPressFeedback.builder(
      builder: (context, states) => GlassSurface.chrome(
        lens: Lens.control,
        borderRadius: BorderRadius.circular(22),
        fill: _storyGlassFill(),
        border: Border.all(color: accent.withValues(alpha: .26)),
        boxShadow: _storyGoldGlow(strong: true),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: resume.started ? 72 : 58),
              child: resume.started
                  ? _CompactResumeAction(
                      icon: icon,
                      accent: accent,
                      label: label,
                      resume: resume,
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 24, color: accent),
                        const SizedBox(width: 7),
                        Flexible(
                          child: largeText
                              ? title
                              : FittedBox(fit: BoxFit.scaleDown, child: title),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactResumeAction extends StatelessWidget {
  final IconData icon;
  final _ResumeState resume;
  final Color accent;
  final String label;

  const _CompactResumeAction({
    required this.icon,
    required this.accent,
    required this.label,
    required this.resume,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: accent),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                'continue_reading'.tr,
                semanticsLabel: '${'continue_reading'.tr}. $label',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          resume.detail!,
          key: const ValueKey('story_detail_resume_detail'),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            key: const ValueKey('story_detail_resume_progress'),
            value: resume.fraction,
            minHeight: 3,
            backgroundColor: accent.withValues(alpha: .18),
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    ),
  );
}

class _DetailHero extends StatelessWidget {
  final String assetPath;
  final String fallbackPath;

  const _DetailHero({required this.assetPath, required this.fallbackPath});

  @override
  Widget build(BuildContext context) {
    final approvedCrop = assetPath == 'assets/stories/bahubali/hero.png';
    final aspectRatio = storyArtworkAspectRatio(assetPath);
    final art = DecoratedBox(
      decoration: BoxDecoration(
        gradient: approvedCrop
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.creamTint,
                  AppColors.creamCard,
                  AppColors.cream,
                ],
              )
            : null,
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
          // Keep the full composition where the art has no reviewed crop.
          fit: approvedCrop ? BoxFit.cover : BoxFit.contain,
          alignment: approvedCrop ? Alignment.topCenter : Alignment.center,
          errorBuilder: (context, error, stackTrace) =>
              fallbackPath.isNotEmpty && fallbackPath != assetPath
              ? Image.asset(
                  fallbackPath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => _fallback(),
                )
              : _fallback(),
        ),
      ),
    );
    if (approvedCrop || aspectRatio == null) return art;
    // The Detail column is full width. Loosen its constraints so the frame
    // can shrink in either dimension without putting a matte around the art.
    return Align(
      heightFactor: 1,
      alignment: Alignment.bottomCenter,
      child: AspectRatio(aspectRatio: aspectRatio, child: art),
    );
  }

  Widget _fallback() => ColoredBox(
    color: AppColors.parchment,
    child: Center(
      child: Icon(
        Icons.auto_stories_rounded,
        color: AppColors.maroon,
        size: 48,
      ),
    ),
  );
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
        '${actualComicPageCount(story)}',
        'comic_pages'.tr,
        const ValueKey('story_detail_metadata_comic_pages'),
      ),
    ];

    return GlassSurface(
      lens: Lens.card,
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
      lens: Lens.card,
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
