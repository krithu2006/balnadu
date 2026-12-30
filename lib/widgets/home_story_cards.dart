import 'glass.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/search_taxonomy.dart';
import '../data/story_artwork_dimensions.dart';
import '../models/story.dart';
import '../theme/app_theme.dart';
import 'story_image.dart';
import 'spring_press_feedback.dart';
import 'balnadu_motion.dart';
import 'artwork_flight.dart';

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
  final bool spotlight;
  final Key? bannerKey;

  const _BannerSurface({
    required this.story,
    required this.child,
    required this.onTap,
    required this.tapKey,
    this.spotlight = false,
    this.bannerKey,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.creamCard;
    final radius = BorderRadius.circular(spotlight ? 30 : 24);
    return SpringPressFeedback.builder(
      response: SpringPressFeedback.card,
      compressionScale: BalnaduMotion.cardScale,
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
                    imagePath: spotlight && story.id == 'shravanabelagola'
                        ? story.heroImagePath
                        : story.cardBannerPath.isEmpty
                        ? story.coverImagePath
                        : story.cardBannerPath,
                    cacheWidth: spotlight ? 1000 : 800,
                    alignment: story.id == 'shravanabelagola'
                        ? Alignment.topCenter
                        : spotlight
                        ? Alignment.centerRight
                        : Alignment.center,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: spotlight
                          ? Alignment.topCenter
                          : Alignment.centerLeft,
                      end: spotlight
                          ? Alignment.bottomCenter
                          : Alignment.centerRight,
                      colors: spotlight
                          ? [
                              surface.withValues(alpha: .04),
                              surface.withValues(alpha: .25),
                              surface.withValues(alpha: .95),
                              surface,
                            ]
                          : [
                              surface.withValues(
                                alpha: AppColors.isDark ? .97 : .93,
                              ),
                              surface.withValues(
                                alpha: AppColors.isDark ? .87 : .80,
                              ),
                              surface.withValues(
                                alpha: AppColors.isDark ? .64 : .42,
                              ),
                            ],
                      stops: spotlight
                          ? const [0, .25, .66, 1]
                          : const [0, .52, 1],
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
                  child: CustomPaint(
                    painter: LensEdge(
                      radius,
                      Lens.artwork,
                      1,
                      SpringPressFeedback.animationOf(context),
                      AppColors.goldDeep,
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
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.12,
    child: Center(
      child: AspectRatio(
        aspectRatio: storyArtworkAspectRatio(story.coverImagePath) ?? 1 / 1.12,
        child: ExcludeSemantics(
          child: ArtworkFlight(
            tag: ValueKey('home_story_${story.id}'),
            radius: size * .20,
            child: StoryImage(
              key: imageKey,
              imagePath: story.coverImagePath,
              borderRadius: BorderRadius.circular(size * .20),
              fit: BoxFit.contain,
              cardArtwork: true,
              cacheWidth: 240,
            ),
          ),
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

/// The original spotlight layers a small framed cover over the story banner.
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
  Widget build(BuildContext context) => _BannerSurface(
    story: story,
    spotlight: true,
    bannerKey: ValueKey('home_featured_banner_${story.id}'),
    onTap: onTap,
    tapKey: ValueKey('home_featured_${story.id}'),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.creamCard.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      starting ? 'home_start_journey'.tr : 'home_spotlight'.tr,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox.square(
                dimension: 65,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ArtworkFlight(
                    tag: ValueKey('home_featured_${story.id}'),
                    radius: 16,
                    child: _StorybookCover(story),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Text(
            story.displayTitle,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: AppColors.ink,
                fontSize: 27,
                height: 1.12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            story.storyCardDescription,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 17),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'home_explore_action'.tr,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 18,
                    ),
                  ],
                ),
              ),
              if (homeStoryValue(story).isNotEmpty)
                _ValueLabel(homeStoryValue(story)),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Landscape catalog cards share one banner behind the title, portrait and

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
    final label = (comic ? 'comic_page_progress' : 'resume_at_scene').trParams({
      'n': '${index + 1}',
      'total': '$total',
    });
    return _BannerSurface(
      story: story,
      onTap: onTap,
      tapKey: ValueKey(
        'home_continue_${comic ? 'comic' : 'story'}_${story.id}',
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  comic ? Icons.auto_stories_outlined : Icons.menu_book_rounded,
                  color: AppColors.softGreen,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    comic ? 'comic_button'.tr : 'home_story_mode'.tr,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.softGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              story.displayTitle,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: (index + 1) / total),
                      duration: BalnaduMotion.duration(
                        context,
                        BalnaduMotion.component,
                      ),
                      curve: BalnaduMotion.enter,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        semanticsLabel: '${story.displayTitle}, $label',
                        minHeight: 5,
                        color: AppColors.softGreen,
                        backgroundColor: AppColors.softGreen.withValues(
                          alpha: .12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: Text(
                    'home_continue_action'.tr,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.softGreen,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.softGreen,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StorybookCover extends StatelessWidget {
  const _StorybookCover(this.story);

  final Story story;

  @override
  Widget build(BuildContext context) {
    final path = [
      story.coverImagePath,
      story.heroImagePath,
      story.cardBannerPath,
    ].firstWhere((asset) => asset.trim().isNotEmpty, orElse: () => '');
    final key = ValueKey('home_featured_cover_${story.id}');
    if (path.isEmpty) {
      return Center(
        key: key,
        child: Icon(
          Icons.auto_stories_rounded,
          size: 30,
          color: AppColors.maroon,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                .ceil()
                .clamp(64, 240);
        final framedCover = path == 'assets/stories/bahubali/cover.jpg';
        final side = constraints.biggest.shortestSide;
        final cover = StoryImage(
          key: key,
          imagePath: path,
          fit: BoxFit.contain,
          cardArtwork: true,
          cacheWidth: width,
          borderRadius: framedCover ? BorderRadius.circular(side * .12) : null,
        );
        return ExcludeSemantics(
          child: framedCover
              ? Center(
                  child: SizedBox.square(dimension: side, child: cover),
                )
              : cover,
        );
      },
    );
  }
}
