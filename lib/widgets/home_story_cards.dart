import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../theme/app_theme.dart';
import 'story_image.dart';
import 'spring_press_feedback.dart';

String homeStoryValue(Story story) {
  for (final id in story.virtues) {
    for (final tag in virtueTags) {
      if (tag.id == id) return tag.labelKey.tr;
    }
  }
  return '';
}

/// Home artwork stays visible through a directional scrim. These scrolling
/// surfaces use no backdrop filters; the only blur is in transient chrome.
class _BannerSurface extends StatelessWidget {
  final Story story;
  final Widget child;
  final VoidCallback onTap;
  final Key tapKey;
  final Key? bannerKey;

  const _BannerSurface({
    required this.story,
    required this.child,
    required this.onTap,
    required this.tapKey,
    this.bannerKey,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.creamCard;
    final radius = BorderRadius.circular(24);
    return SpringPressFeedback.builder(
      builder: (context, states) => Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(
                alpha: AppColors.isDark ? .12 : .07,
              ),
              blurRadius: 20,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: StoryImage(
                    key: bannerKey,
                    imagePath: story.cardBannerPath.isEmpty
                        ? story.coverImagePath
                        : story.cardBannerPath,
                    cacheWidth: 800,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        surface.withValues(alpha: AppColors.isDark ? .97 : .93),
                        surface.withValues(alpha: AppColors.isDark ? .87 : .80),
                        surface.withValues(alpha: AppColors.isDark ? .64 : .42),
                      ],
                      stops: const [0, .52, 1],
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    key: tapKey,
                    statesController: states,
                    onTap: onTap,
                    child: child,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: AppColors.glassSpecular.withValues(alpha: .35),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Portrait extends StatelessWidget {
  final Story story;
  final double size;
  final Key? imageKey;
  const _Portrait(this.story, {this.size = 62, this.imageKey});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size * 1.12,
    padding: const EdgeInsets.all(1.5),
    decoration: BoxDecoration(
      color: AppColors.creamCard.withValues(alpha: .85),
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow.withValues(alpha: .12),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: ExcludeSemantics(
        child: StoryImage(
          key: imageKey,
          imagePath: story.coverImagePath,
          fit: BoxFit.contain,
          cardArtwork: true,
          cacheWidth: 240,
        ),
      ),
    ),
  );
}

class _ValueLabel extends StatelessWidget {
  final String label;
  const _ValueLabel(this.label);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.maroon.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: AppColors.maroon,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// Keeps the approved cover intact and places the action on a quiet text panel.
class HomeSpotlightCard extends StatelessWidget {
  final Story story;
  final bool starting;
  final VoidCallback onTap;
  const HomeSpotlightCard({
    super.key,
    required this.story,
    required this.starting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = homeStoryValue(story);
    final description = story.storyCardDescription.trim();
    final copy = Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            starting ? 'home_start_journey'.tr : 'home_spotlight'.tr,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.maroon,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            story.displayTitle,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: AppColors.ink,
                fontSize: 28,
                height: 1.12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
                height: 1.34,
              ),
            ),
          ],
          const SizedBox(height: 11),
          Wrap(
            spacing: 10,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StorybookAction('home_explore_action'.tr, featured: true),
              if (value.isNotEmpty) _ValueLabel(value),
            ],
          ),
        ],
      ),
    );
    return _StorybookCard(
      tapKey: ValueKey('home_featured_${story.id}'),
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 620;
          // The wider approved photograph shows the statue and its setting.
          final shrine =
              story.id == 'shravanabelagola' && story.heroImagePath.isNotEmpty;
          final panelWidth = constraints.maxWidth * (wide ? 5 / 11 : 1);
          final artHeight = switch (story.coverImagePath) {
            _ when shrine => (panelWidth * 1005 / 1280).clamp(174.0, 320.0),
            // Keep this landscape illustration within its own frame.
            'assets/stories/sukumaraswami/story/page_06.jpg' =>
              ((panelWidth - 8) * 941 / 1672 + 8).clamp(150.0, 275.0),
            _ => (panelWidth * .75).clamp(174.0, wide ? 275.0 : 285.0),
          };
          final art = SizedBox(
            height: artHeight,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.creamTint, AppColors.parchmentDeep],
                ),
              ),
              child: Padding(
                padding: shrine ? EdgeInsets.zero : const EdgeInsets.all(4),
                child: _StorybookCover(
                  story,
                  featured: true,
                  artworkPath: shrine ? story.heroImagePath : null,
                ),
              ),
            ),
          );
          return wide
              ? Row(
                  children: [
                    Expanded(flex: 5, child: art),
                    Expanded(flex: 6, child: copy),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [art, copy],
                );
        },
      ),
    );
  }
}

/// Landscape catalog cards share one banner behind the title, portrait and
/// complete caption. Content determines height for localization and large text.
class HomeLandscapeStoryCard extends StatelessWidget {
  final Story story;
  final bool started;
  final VoidCallback onTap;
  const HomeLandscapeStoryCard({
    super.key,
    required this.story,
    required this.started,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => _BannerSurface(
    story: story,
    onTap: onTap,
    tapKey: ValueKey('home_story_${story.id}'),
    bannerKey: ValueKey('story_banner_${story.id}'),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 154),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              story.displayTitle,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _Portrait(
                  story,
                  size: 58,
                  imageKey: ValueKey('story_thumbnail_${story.id}'),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.storyCardDescription,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                          height: 1.3,
                        ),
                      ),
                      if (started) ...[
                        const SizedBox(height: 7),
                        Text(
                          'home_in_progress'.tr,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.maroon,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.maroon,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// A profile-scoped return point with a real saved scene or page count.
class HomeContinuationCard extends StatelessWidget {
  final Story story;
  final bool comic;
  final int index;
  final int total;
  final VoidCallback onTap;
  const HomeContinuationCard({
    super.key,
    required this.story,
    required this.comic,
    required this.index,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = (comic ? 'comic_page_progress' : 'resume_at_scene')
        .trParams({'n': '${index + 1}', 'total': '$total'});
    final mode = comic ? 'comic_button'.tr : 'home_story_mode'.tr;
    return _StorybookCard(
      tapKey: ValueKey(
        'home_continue_${comic ? 'comic' : 'story'}_${story.id}',
      ),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 66,
                height: switch (story.id) {
                  'shravanabelagola' ||
                  'padmavathi_hombucha' ||
                  'vidyucchora' => 84,
                  _ => 66,
                },
                child: ColoredBox(
                  color: AppColors.creamTint,
                  child: _StorybookCover(story),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.maroon,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    story.displayTitle,
                    style: AppFonts.display(
                      Get.locale,
                      base: TextStyle(
                        color: AppColors.ink,
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    position,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: (index + 1) / total,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(5),
                      color: AppColors.softGreenDeep,
                      backgroundColor: AppColors.softGreen.withValues(
                        alpha: .17,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _StorybookAction('home_continue_action'.tr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorybookCard extends StatelessWidget {
  const _StorybookCard({
    required this.tapKey,
    required this.onTap,
    required this.child,
  });

  final Key tapKey;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => SpringPressFeedback.builder(
    enabled: !MediaQuery.accessibleNavigationOf(context),
    compressionScale: .98,
    builder: (context, states) => Material(
      color: AppColors.creamCard,
      elevation: 2,
      shadowColor: AppColors.shadow.withValues(alpha: .24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(25),
        side: BorderSide(color: AppColors.ink.withValues(alpha: .09)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          key: tapKey,
          statesController: states,
          enableFeedback: false,
          onTap: onTap,
          child: child,
        ),
      ),
    ),
  );
}

class _StorybookCover extends StatelessWidget {
  const _StorybookCover(this.story, {this.featured = false, this.artworkPath});

  final String? artworkPath;

  final Story story;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final path =
        artworkPath ??
        [
          story.coverImagePath,
          story.heroImagePath,
          story.cardBannerPath,
        ].firstWhere((asset) => asset.trim().isNotEmpty, orElse: () => '');
    final key = ValueKey(
      'home_${featured ? 'featured' : 'continue'}_cover_${story.id}',
    );
    if (path.isEmpty) {
      return Center(
        key: key,
        child: Icon(
          Icons.auto_stories_rounded,
          size: featured ? 60 : 30,
          color: AppColors.maroon,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                .ceil()
                .clamp(64, featured ? 768 : 240);
        return ExcludeSemantics(
          child: StoryImage(
            key: key,
            imagePath: path,
            fit: BoxFit.contain,
            cardArtwork: true,
            cacheWidth: width,
          ),
        );
      },
    );
  }
}

class _StorybookAction extends StatelessWidget {
  const _StorybookAction(this.label, {this.featured = false});

  final String label;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = featured ? theme.colorScheme.onPrimary : AppColors.maroon;
    return Container(
      constraints: BoxConstraints(minHeight: featured ? 48 : 26),
      padding: featured
          ? const EdgeInsets.symmetric(horizontal: 13, vertical: 8)
          : EdgeInsets.zero,
      decoration: featured
          ? BoxDecoration(
              color: AppColors.primaryFill,
              borderRadius: BorderRadius.circular(14),
            )
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.arrow_forward_rounded, size: 17, color: ink),
        ],
      ),
    );
  }
}
