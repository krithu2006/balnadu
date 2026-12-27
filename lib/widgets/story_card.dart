import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';
import 'glass.dart';
import 'story_image.dart';

/// Palette the virtue chips cycle through, in order. A getter, not a `final`
/// list — a top-level final would capture whichever theme happened to be
/// active at first use and keep those colours forever.
List<Color> get _virtueColors => [
  AppColors.softGreen,
  AppColors.saffronDeep,
  AppColors.maroon,
];

class StoryCard extends StatelessWidget {
  final Story story;
  final VoidCallback onRead;
  final VoidCallback onComic;
  final bool homeHero;

  /// 0-based scene the child stopped at in the Story Reader, or null if it
  /// hasn't been started (or has been read all the way through). When set,
  /// the Read pill switches to its "Continue Reading" state.
  final int? resumeAt;

  /// Same idea as [resumeAt] but for the Comic Reader — tracked separately so
  /// each mode remembers its own place.
  final int? comicResumeAt;

  /// How many pages the comic runs to. Not [Story.pages] — the comic re-cuts
  /// the same story into fewer, denser pages (14 vs 17 for Bahubali), so its
  /// progress bar has to count against its own total.
  final int comicPageCount;

  /// Clears the Story Reader's saved place and starts again.
  final VoidCallback? onStartOver;

  /// Clears the Comic Reader's saved place and starts again.
  final VoidCallback? onStartOverComic;

  const StoryCard({
    super.key,
    required this.story,
    required this.onRead,
    required this.onComic,
    this.homeHero = false,
    this.resumeAt,
    this.comicResumeAt,
    this.comicPageCount = 0,
    this.onStartOver,
    this.onStartOverComic,
  });

  bool get _isResuming => resumeAt != null && resumeAt! > 0;
  bool get _isResumingComic => comicResumeAt != null && comicResumeAt! > 0;

  @override
  Widget build(BuildContext context) {
    // No whole-card onTap: the card now offers two distinct actions (Read,
    // Comic), each with its own button — a card-wide default would race the
    // buttons' own tap handlers in the gesture arena.
    // A pane of glass rather than a Material Card: same geometry, but a
    // translucent fill with a sheen and a lit rim. No backdrop blur — these
    // scroll, and the floating nav bar already blurs them from above; see
    // GlassSurface for why that stack is avoided.
    final radius = homeHero ? 30.0 : 28.0;
    final card = GlassSurface(
      lens: Lens.card,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: AppColors.glassShadow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: homeHero ? 15 / 9 : 16 / 9,
                child: StoryImage(imagePath: story.coverImagePath),
              ),
              if (homeHero)
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _HeroCoverFramePainter()),
                  ),
                ),
              if (_isResuming)
                const Positioned(top: 12, left: 12, child: _ContinueBadge()),
              // Soft scrim so the meta row below always reads cleanly.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.maroonDeep.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              homeHero ? 20 : 18,
              homeHero ? 18 : 14,
              homeHero ? 20 : 18,
              homeHero ? 20 : 18,
            ),
            // Translucent so the card's glass still reads through the hero's
            // warm wash — an opaque gradient here would cover it.
            decoration: homeHero
                ? BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.creamCard.withValues(alpha: 0.34),
                        AppColors.creamWarm.withValues(alpha: 0.34),
                      ],
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.displayTitle,
                  style: homeHero
                      ? AppFonts.display(
                          Get.locale,
                          base: TextStyle(
                            color: AppColors.maroonDeep,
                            fontSize: 21,
                            height: 1.12,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : Theme.of(context).textTheme.titleMedium,
                ),
                SizedBox(height: homeHero ? 11 : 8),
                // Wrap, not Row: the translated strings are longer in
                // Hindi/Kannada and would otherwise overflow on narrow phones.
                _MetaShelf(
                  hero: homeHero,
                  items: [
                    _MetaItem(
                      icon: Icons.auto_stories_rounded,
                      label: 'story_meta_scenes'.trParams({
                        'count': '${story.pages.length}',
                      }),
                      style: _metaStyle(context),
                      hero: homeHero,
                    ),
                    if (story.chapters.isNotEmpty)
                      _MetaItem(
                        icon: Icons.bookmark_rounded,
                        label: 'story_meta_chapters'.trParams({
                          'count': '${story.chapters.length}',
                        }),
                        style: _metaStyle(context),
                        hero: homeHero,
                      ),
                    _MetaItem(
                      icon: Icons.schedule_rounded,
                      label: 'story_meta_time'.trParams({
                        'minutes': '${story.readingTimeMinutes}',
                      }),
                      style: _metaStyle(context),
                      hero: homeHero,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (i, virtue) in _displayVirtues(story).indexed)
                      _VirtueTag(
                        label: virtue,
                        color: _virtueColors[i % _virtueColors.length],
                        hero: homeHero,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  story.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkSoft,
                    height: 1.45,
                  ),
                ),
                if (homeHero && (_isResuming || _isResumingComic)) ...[
                  const SizedBox(height: 17),
                  _HomeResumeShelf(
                    storyCurrent: _isResuming ? resumeAt! + 1 : null,
                    storyTotal: story.pages.length,
                    comicCurrent: _isResumingComic ? comicResumeAt! + 1 : null,
                    comicTotal: comicPageCount,
                    onStartOver: onStartOver,
                    onStartOverComic: onStartOverComic,
                  ),
                ],
                if (!homeHero && _isResuming) ...[
                  const SizedBox(height: 16),
                  _ResumeProgress(
                    current: resumeAt! + 1,
                    total: story.pages.length,
                    labelKey: 'resume_at_scene',
                  ),
                ],
                if (!homeHero && _isResumingComic) ...[
                  const SizedBox(height: 16),
                  _ResumeProgress(
                    current: comicResumeAt! + 1,
                    total: comicPageCount,
                    labelKey: 'comic_page_progress',
                  ),
                ],
                const SizedBox(height: 16),
                // Equal-weight pills, not stacked: two distinct entry
                // points into the same story, each swapping to its own
                // "Continue" state independently of the other.
                Row(
                  children: [
                    Expanded(
                      child: _ModeButton(
                        icon: _isResuming
                            ? Icons.play_arrow_rounded
                            : Icons.menu_book_rounded,
                        label: _isResuming ? 'continue_reading'.tr : 'read'.tr,
                        color: AppColors.brightOrange,
                        hero: homeHero,
                        onTap: onRead,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ModeButton(
                        icon: _isResumingComic
                            ? Icons.play_arrow_rounded
                            : Icons.chat_bubble_rounded,
                        label: _isResumingComic
                            ? 'continue_comic'.tr
                            : 'comic_button'.tr,
                        color: AppColors.maroon,
                        hero: homeHero,
                        onTap: onComic,
                      ),
                    ),
                  ],
                ),
                if (!homeHero &&
                    ((_isResuming && onStartOver != null) ||
                        (_isResumingComic && onStartOverComic != null))) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_isResuming && onStartOver != null)
                        TextButton.icon(
                          onPressed: onStartOver,
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          label: Text('start_over'.tr),
                        ),
                      if (_isResumingComic && onStartOverComic != null)
                        TextButton.icon(
                          onPressed: onStartOverComic,
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          label: Text('start_over'.tr),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (!homeHero) return card;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: .30)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.22 : 0.19,
            ),
            blurRadius: AppColors.isDark ? 17 : 26,
            offset: Offset(0, AppColors.isDark ? 7 : 13),
          ),
          BoxShadow(
            color: AppColors.saffron.withValues(
              alpha: AppColors.isDark ? .03 : .12,
            ),
            blurRadius: AppColors.isDark ? 5 : 7,
            spreadRadius: AppColors.isDark ? 0 : 1,
          ),
        ],
      ),
      child: card,
    );
  }

  TextStyle? _metaStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelMedium
      ?.copyWith(color: AppColors.inkSoft, fontWeight: FontWeight.w600);

  /// The story's first few virtues as translated labels. Capped at three —
  /// Bahubali carries six, and all of them would swamp the card.
  static List<String> _displayVirtues(Story story) {
    final labels = <String>[];
    for (final id in story.virtues) {
      final tag = virtueTags.where((t) => t.id == id).firstOrNull;
      if (tag != null) labels.add(tag.labelKey.tr);
      if (labels.length == 3) break;
    }
    return labels;
  }
}

class _HeroCoverFramePainter extends CustomPainter {
  const _HeroCoverFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final vignette = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -.2),
        radius: .92,
        colors: [
          Colors.transparent,
          AppColors.maroonDeep.withValues(alpha: .30),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);

    final border = Paint()
      ..color = AppColors.gold.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(10, 10, size.width - 10, size.height - 10),
        const Radius.circular(20),
      ),
      border,
    );

    final corner = Paint()
      ..color = AppColors.gold.withValues(alpha: .58)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const length = 18.0;
    for (final point in [
      const Offset(17, 17),
      Offset(size.width - 17, 17),
      Offset(17, size.height - 17),
      Offset(size.width - 17, size.height - 17),
    ]) {
      final left = point.dx < size.width / 2;
      final top = point.dy < size.height / 2;
      canvas.drawLine(
        point,
        point + Offset(left ? length : -length, 0),
        corner,
      );
      canvas.drawLine(point, point + Offset(0, top ? length : -length), corner);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MetaShelf extends StatelessWidget {
  final bool hero;
  final List<Widget> items;

  const _MetaShelf({required this.hero, required this.items});

  @override
  Widget build(BuildContext context) {
    final content = Wrap(
      spacing: hero ? 10 : 14,
      runSpacing: 7,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
    if (!hero) return content;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.parchment.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.saffronDeep.withValues(alpha: .14)),
      ),
      child: content,
    );
  }
}

class _HomeResumeShelf extends StatelessWidget {
  final int? storyCurrent;
  final int storyTotal;
  final int? comicCurrent;
  final int comicTotal;
  final VoidCallback? onStartOver;
  final VoidCallback? onStartOverComic;

  const _HomeResumeShelf({
    required this.storyCurrent,
    required this.storyTotal,
    required this.comicCurrent,
    required this.comicTotal,
    required this.onStartOver,
    required this.onStartOverComic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.saffron.withValues(alpha: .12),
            AppColors.maroon.withValues(alpha: .065),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.maroon.withValues(alpha: .10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (storyCurrent != null)
            Expanded(
              child: _JourneyTile(
                icon: Icons.menu_book_rounded,
                title: 'read'.tr,
                progressLabel: 'resume_at_scene'.trParams({
                  'n': '$storyCurrent',
                  'total': '$storyTotal',
                }),
                value: storyTotal == 0 ? 0 : storyCurrent! / storyTotal,
                color: AppColors.brightOrange,
                onStartOver: onStartOver,
              ),
            ),
          if (storyCurrent != null && comicCurrent != null)
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: AppColors.maroon.withValues(alpha: .12),
            ),
          if (comicCurrent != null)
            Expanded(
              child: _JourneyTile(
                icon: Icons.chat_bubble_rounded,
                title: 'comic_button'.tr,
                progressLabel: 'comic_page_progress'.trParams({
                  'n': '$comicCurrent',
                  'total': '$comicTotal',
                }),
                value: comicTotal == 0 ? 0 : comicCurrent! / comicTotal,
                color: AppColors.maroon,
                onStartOver: onStartOverComic,
              ),
            ),
        ],
      ),
    );
  }
}

class _JourneyTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String progressLabel;
  final double value;
  final Color color;
  final VoidCallback? onStartOver;

  const _JourneyTile({
    required this.icon,
    required this.title,
    required this.progressLabel,
    required this.value,
    required this.color,
    required this.onStartOver,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (onStartOver != null)
              SizedBox.square(
                dimension: 28,
                child: IconButton(
                  tooltip: 'start_over'.tr,
                  padding: EdgeInsets.zero,
                  onPressed: onStartOver,
                  icon: Icon(Icons.replay_rounded, size: 16, color: color),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            backgroundColor: AppColors.creamCard.withValues(alpha: .70),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          progressLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontSize: 9.5,
            height: 1.15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// "Continue Reading" flag over the cover art, so a part-read story is
/// recognisable before any text is read.
class _ContinueBadge extends StatelessWidget {
  const _ContinueBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.brightOrange,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.24 : 0.35,
            ),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bookmark_rounded, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            'continue_reading'.tr,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// How far through the story (or comic) the child got.
class _ResumeProgress extends StatelessWidget {
  final int current; // 1-based
  final int total;
  final String labelKey;

  const _ResumeProgress({
    required this.current,
    required this.total,
    required this.labelKey,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : current / total,
            minHeight: 7,
            backgroundColor: AppColors.saffron.withValues(alpha: 0.22),
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.brightOrange),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          labelKey.trParams({'n': '$current', 'total': '$total'}),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// One of the two equal-weight entry-point pills on the story card — "Read"
/// or "Comic" — sharing the same shape and sizing but distinct icon/colour so
/// they read as separate choices at a glance.
class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool hero;

  const _ModeButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.hero = false,
  });

  @override
  Widget build(BuildContext context) {
    if (hero) {
      return PressableScale(
        onTap: onTap,
        scale: .965,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: .88), color],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: .24)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: AppColors.isDark ? .12 : .34),
                blurRadius: AppColors.isDark ? 7 : 11,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(
                    Get.locale,
                    base: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 19),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 3,
        shadowColor: color.withValues(alpha: 0.5),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextStyle? style;
  final bool hero;

  const _MetaItem({
    required this.icon,
    required this.label,
    this.style,
    this.hero = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hero)
          Container(
            width: 23,
            height: 23,
            decoration: BoxDecoration(
              color: AppColors.saffronDeep.withValues(alpha: .11),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 12, color: AppColors.saffronDeep),
          )
        else
          Icon(icon, size: 15, color: AppColors.saffronDeep),
        const SizedBox(width: 5),
        Text(label, style: style),
      ],
    );
  }
}

class _VirtueTag extends StatelessWidget {
  final String label;
  final Color color;
  final bool hero;

  const _VirtueTag({
    required this.label,
    required this.color,
    this.hero = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: hero ? 11 : 12,
        vertical: hero ? 7 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hero) ...[
            Icon(Icons.diamond_outlined, size: 11, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Greyed-out placeholder for a story that isn't published yet, so the Home
/// screen shows where the library is heading.
class LockedStoryCard extends StatelessWidget {
  final String title;

  const LockedStoryCard({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    // Muted green / muted violet, lifted on dark so they still read as
    // text and icons against a charcoal card.
    final accent = title.hashCode.isEven
        ? (AppColors.isDark ? UiPigments.sageDark : UiPigments.sageLight)
        : (AppColors.isDark
              ? UiPigments.lavenderDark
              : UiPigments.lavenderLight);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.creamCard.withValues(alpha: .90),
            AppColors.creamWarm,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: .18)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.13 : 0.08,
            ),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .26),
                  AppColors.saffron.withValues(alpha: .22),
                ],
              ),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.auto_stories_rounded,
                  color: accent.withValues(alpha: .62),
                  size: 31,
                ),
                Positioned(
                  right: 7,
                  bottom: 7,
                  child: Container(
                    width: 23,
                    height: 23,
                    decoration: BoxDecoration(
                      color: AppColors.creamCard,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: .18),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Icon(Icons.lock_rounded, color: accent, size: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: .14)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 12, color: accent),
                      const SizedBox(width: 5),
                      Text(
                        'locked'.tr,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.auto_awesome_rounded,
            size: 18,
            color: AppColors.goldDeep.withValues(alpha: .55),
          ),
        ],
      ),
    );
  }
}
