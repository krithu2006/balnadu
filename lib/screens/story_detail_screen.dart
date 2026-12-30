import '../widgets/artwork_flight.dart';
import '../widgets/balnadu_motion.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/comic_catalog.dart';
import '../data/sample_stories.dart';
import '../data/story_detail_previews.dart';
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
    // Several catalogue entries repeat the source preview as a subtitle.
    if (story.subtitle.isNotEmpty &&
        story.subtitle.trim() == story.description.trim() &&
        storyDetailPreviews.containsKey(story.id)) {
      return BahubaliTitleParts(story.title, '');
    }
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

/// Older route builders use this name. Both entry points share the same page.
typedef BahubaliDetailScreen = StoryDetailScreen;

class StoryDetailScreen extends StatelessWidget {
  final ValueChanged<int>? onTabSelected;
  final Story? storyOverride;
  final Object? artworkTag;

  const StoryDetailScreen({
    super.key,
    this.onTabSelected,
    this.storyOverride,
    this.artworkTag,
  });

  void _selectTab(int index) {
    Get.back();
    if (onTabSelected == null) return;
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

      // The legacy catalogue lookup falls back to the first story for unknown
      // IDs. Never offer that story's readers for an unpublished entry.
      if (storyOverride != null && story.id != storyOverride!.id) {
        return const StoryUnavailableNotice();
      }
      final tag = artworkTag ?? ('detail', story.id);
      final comicTotal = actualComicPageCount(story);
      final storyResume = _storyResumeState(
        story,
        progress.readerPositions[story.id] ?? 0,
      );
      final comicResume = _comicResumeState(
        comicTotal,
        progress.comicPositions[story.id] ?? 0,
      );
      final clearance =
          kGlassNavClusterInset +
          GlassNavCluster.bottomSystemClearance(context) +
          16;
      return ArtworkStage(
        child: ArtworkArrival(
          enabled: artworkTag != null,
          child: Scaffold(
            backgroundColor: AppColors.cream,
            body: Stack(
              children: [
                Positioned.fill(
                  child: HeritageSurface(
                    strength: AppColors.isDark ? .13 : .89,
                  ),
                ),
                Positioned.fill(
                  child: SafeArea(
                    bottom: false,
                    child: ResponsiveContent(
                      maxWidth: 680,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 560;
                          final edge = wide ? 24.0 : 14.0;
                          return Padding(
                            padding: EdgeInsets.fromLTRB(
                              edge,
                              8,
                              edge,
                              clearance - 4,
                            ),
                            child: Column(
                              children: [
                                ArtworkNavigation(
                                  child: _StoryDetailHeader(story),
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, box) {
                                      return SingleChildScrollView(
                                        key: const ValueKey(
                                          'story_detail_scroll',
                                        ),
                                        physics: const ClampingScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: box.maxHeight,
                                          ),
                                          child: _DetailLayout(
                                            children: [
                                              _DetailHero(
                                                tag: tag,
                                                assetPath:
                                                    storyDetailArtworkPath(
                                                      story,
                                                    ),
                                                fallbackPath:
                                                    story.cardBannerPath,
                                              ),
                                              _LiquidTitleBlock(story),
                                              _LiquidStoryStats(
                                                story: story,
                                                comicTotal: comicTotal,
                                              ),
                                              _LiquidReadingActions(
                                                tag: tag,
                                                story: story,
                                                storyResume: storyResume,
                                                comicResume: comicResume,
                                                comicTotal: comicTotal,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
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
                    // This dock mirrors Home. Replaying its introductory hint
                    // keeps the illustrated detail page rasterizing at rest.
                    showIntroHint: false,
                    selectedIndex: 0,
                    onDestinationSelected: _selectTab,
                    homeLabel: 'home'.tr,
                    searchLabel: 'search'.tr,
                    profileLabel: 'profile'.tr,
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

/// Measure localized copy and actions at their real width first. The cover
/// takes the remaining space, with a readable minimum for short viewports.
class _DetailLayout extends MultiChildRenderObjectWidget {
  const _DetailLayout({required super.children});
  @override
  RenderBox createRenderObject(BuildContext context) => _DetailBox();
}

class _DetailParentData extends ContainerBoxParentData<RenderBox> {}

class _DetailBox extends RenderBox
    with
        ContainerRenderObjectMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        >,
        RenderBoxContainerDefaultsMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        > {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DetailParentData) {
      child.parentData = _DetailParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final height = constraints.minHeight;
    final parts = getChildrenAsList();
    final cover = parts.first;
    final column = BoxConstraints.tightFor(width: width);
    double fixed = 0;
    for (final part in parts.skip(1)) {
      part.layout(column, parentUsesSize: true);
      fixed += part.size.height;
    }
    final space = height - fixed;
    final gap = (space * .06).clamp(7.0, 24.0);
    final artHeight = (space - 3 * gap).clamp(104.0, double.infinity);
    cover.layout(
      BoxConstraints(maxWidth: width, maxHeight: artHeight),
      parentUsesSize: true,
    );
    final content = fixed + cover.size.height + 3 * gap;
    size = constraints.constrain(Size(width, content));
    final spare = (size.height - content).clamp(0.0, double.infinity);
    // Distribute spare space on tall displays instead of stranding the actions.
    double y = spare * .36;
    for (final part in parts) {
      final data = part.parentData! as ContainerBoxParentData<RenderBox>;
      data.offset = Offset((width - part.size.width) / 2, y);
      y += part.size.height + gap + spare * .18;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

// A small echo of each cover in the selected palette. Never sample or
// decode artwork during a frame. Use brighter pigments for glass than ink.
class _DetailInk {
  final Color primary, secondary;
  _DetailInk(String id)
    : primary = _tone(AppColors.palette.maroon, id),
      secondary = _tone(AppColors.palette.violet, id);
  static Color _tone(Color base, String id) {
    final pigment = switch (id) {
      'bahubali' => 0xFF994025, // terracotta
      'shravanabelagola' => 0xFF4268A4,
      'parshvanath' => 0xFF43466C,
      'chanakya_muni' => 0xFFAD511D,
      'vidyucchora' => 0xFF326343,
      'padmavathi_hombucha' => 0xFF107975,
      'namokara_mantra_mahime' => 0xFFB04860,
      'bhaktamara_stotra' => 0xFFB06412,
      'danthikumara' => 0xFF527026,
      'maharakshasa_vidyadhara' => 0xFFA62A55,
      _ => base.toARGB32(),
    };
    final hue = Color.lerp(base, Color(pigment), AppColors.isDark ? .09 : .22)!;
    return Color.lerp(hue, AppColors.ink, AppColors.isDark ? .24 : .32)!;
  }

  Color get heading => Color.lerp(AppColors.ink, primary, .48)!;
  static Color get body => Color.lerp(AppColors.inkSoft, AppColors.ink, .56)!;
  static Color tint(Color accent) {
    final hue = HSLColor.fromColor(accent);
    return hue
        .withSaturation((hue.saturation + .21).clamp(.52, .84))
        .withLightness(AppColors.isDark ? .29 : .69)
        .toColor();
  }
}

class _StoryDetailHeader extends StatelessWidget {
  const _StoryDetailHeader(this.story);
  final Story story;

  @override
  Widget build(BuildContext context) {
    final shadows = LiquidNavigationGlass.foregroundShadows(context);
    return Row(
      children: [
        RoundGlassBackButton(
          buttonKey: const ValueKey('story_detail_back'),
          liquidMaterial: true,
          optical: true,
          liquidForegroundProtection: 0,
          onTap: Get.back,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            label: story.title,
            excludeSemantics: true,
            child: LiquidNavigationGlass(
              borderRadius: BorderRadius.circular(26),
              foregroundProtection: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 38),
                child: Center(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.35,
                    child: Text(
                      storyDetailAppBarTitle(story),
                      key: const ValueKey('story_detail_appbar_title'),
                      overflow: TextOverflow.visible,
                      textAlign: TextAlign.center,
                      style: AppFonts.display(
                        Get.locale,
                        base: TextStyle(
                          fontSize: 18,
                          height: 1.22,
                          color: _DetailInk(story.id).heading,
                          fontWeight: FontWeight.w800,
                          shadows: shadows,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const LanguageToggleButton(
          circular: true,
          optical: true,
          popupKey: ValueKey('story_detail_language_picker'),
        ),
      ],
    );
  }
}

class _LiquidTitleBlock extends StatelessWidget {
  const _LiquidTitleBlock(this.story);
  final Story story;
  @override
  Widget build(BuildContext context) {
    final preview = storyDetailPreview(
      story,
      Get.locale?.languageCode ?? story.language,
    );
    final subtitle = BahubaliTitleParts.fromStory(story).subtitle;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          storyDetailDisplayTitle(story),
          key: const ValueKey('story_detail_heading'),
          textAlign: TextAlign.center,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: _DetailInk(story.id).heading,
              fontSize: MediaQuery.sizeOf(context).width < 380 ? 23 : 26,
              height: 1.18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            subtitle,
            key: const ValueKey('story_detail_subtitle'),
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(
              color: _DetailInk(story.id).primary,
              height: 1.32,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (preview.trim().isNotEmpty && preview.trim() != subtitle.trim()) ...[
          const SizedBox(height: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              preview,
              key: const ValueKey('story_detail_description'),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: _DetailInk.body,
                height: 1.38,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LiquidStoryStats extends StatelessWidget {
  final Story story;

  final int comicTotal;

  const _LiquidStoryStats({required this.story, required this.comicTotal});

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    lens: Lens.card,
    borderRadius: BorderRadius.circular(22),
    fill: Color.lerp(
      AppColors.creamCard,
      _DetailInk.tint(_DetailInk(story.id).primary),
      .58,
    ),
    boxShadow: AppColors.glassShadow,
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        _LiquidStat(
          icon: Icons.menu_book_outlined,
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
          icon: Icons.view_quilt_outlined,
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
    color: AppColors.palette.maroon.withValues(alpha: .42),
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
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          children: [
            Icon(
              icon,
              size: 19,
              color: icon == Icons.view_quilt_outlined
                  ? AppColors.violet
                  : AppColors.palette.maroon,
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: _DetailInk.body,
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

  final int comicTotal;
  final Object tag;
  const _LiquidReadingActions({
    required this.tag,
    required this.comicTotal,
    required this.story,
    required this.storyResume,
    required this.comicResume,
  });

  @override
  Widget build(BuildContext context) {
    final storyButton = _LiquidActionButton(
      key: const ValueKey('story_detail_read_story'),
      icon: Icons.menu_book_rounded,
      accent: _DetailInk(story.id).primary,
      label: 'read_story'.tr,
      resume: storyResume,
      onTap: () {
        if (ModalRoute.of(context)?.isCurrent == false) return;
        requestAcceptedLightHaptic();
        Get.to(
          () => ArtworkArrival(
            child: StoryReaderScreen(story: story, artworkTag: tag),
          ),
          routeName: "/StoryReaderScreen",
          transition: Transition.noTransition,
          duration: BalnaduMotion.artwork,
        );
      },
    );
    final comicButton = _LiquidActionButton(
      key: const ValueKey('story_detail_read_comic'),
      icon: Icons.view_quilt_rounded,
      accent: _DetailInk(story.id).secondary,
      label: 'read_comic'.tr,
      resume: comicResume,
      onTap: () {
        if (ModalRoute.of(context)?.isCurrent == false) return;
        requestAcceptedLightHaptic();
        Get.to(
          () => ArtworkArrival(
            child: ComicReaderScreen(story: story, artworkTag: tag),
          ),
          routeName: "/ComicReaderScreen",
          transition: Transition.noTransition,
          duration: BalnaduMotion.artwork,
        );
      },
    );

    final options = [
      if (story.pages.isNotEmpty) storyButton,
      if (comicTotal > 0) comicButton,
    ];
    if (options.isEmpty) {
      return Text('story_unavailable'.tr, textAlign: TextAlign.center);
    }
    if (options.length == 1) return options.single;
    return LayoutBuilder(
      builder: (context, box) {
        final stack =
            box.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(16) > 23;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [storyButton, const SizedBox(height: 12), comicButton],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: storyButton),
              const SizedBox(width: 12),
              Expanded(child: comicButton),
            ],
          ),
        );
      },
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
    final radius = BorderRadius.circular(24);
    return SpringPressFeedback.builder(
      builder: (context, states) => GlassSurface(
        lens: Lens.action,
        borderRadius: radius,
        fill: _DetailInk.tint(accent),
        boxShadow: AppColors.glassShadow,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 104),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 32, color: accent),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w900,
                        height: 1.24,
                      ),
                    ),
                    if (resume.started) ...[
                      const SizedBox(height: 6),
                      Text(
                        'continue_reading'.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge?.copyWith(color: accent),
                      ),
                      Text(
                        resume.detail!,
                        textAlign: TextAlign.center,
                        key: const ValueKey('story_detail_resume_detail'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _DetailInk.body,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        key: const ValueKey('story_detail_resume_progress'),
                        value: resume.fraction,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: accent.withValues(alpha: .16),
                        color: accent,
                      ),
                    ],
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

class _DetailHero extends StatelessWidget {
  final String assetPath;
  final String fallbackPath;

  final Object tag;
  const _DetailHero({
    required this.tag,
    required this.assetPath,
    required this.fallbackPath,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = storyArtworkAspectRatio(assetPath);
    final image = ArtworkFlight(
      tag: tag,
      radius: 22,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.asset(
          assetPath,
          key: const ValueKey('story_detail_hero_image'),
          fit: BoxFit.contain,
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
    return Center(
      heightFactor: 1,
      child: ratio == null
          ? image
          : AspectRatio(
              aspectRatio: ratio,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: AppColors.glassShadowLifted,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: image,
              ),
            ),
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
