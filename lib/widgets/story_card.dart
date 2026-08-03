import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';
import 'story_image.dart';

/// Palette the virtue chips cycle through, in order.
const List<Color> _virtueColors = [
  AppColors.softGreen,
  AppColors.saffronDeep,
  AppColors.maroon,
];

class StoryCard extends StatelessWidget {
  final Story story;
  final VoidCallback onRead;

  /// 0-based scene the child stopped at, or null if this story hasn't been
  /// started (or has been read all the way through). When set, the card
  /// switches to its "Continue Reading" state.
  final int? resumeAt;

  /// Only used in the resume state — clears the saved place and starts again.
  final VoidCallback? onStartOver;

  const StoryCard({
    super.key,
    required this.story,
    required this.onRead,
    this.resumeAt,
    this.onStartOver,
  });

  bool get _isResuming => resumeAt != null && resumeAt! > 0;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onRead,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: StoryImage(imagePath: story.coverImagePath),
                ),
                if (_isResuming)
                  const Positioned(
                    top: 12,
                    left: 12,
                    child: _ContinueBadge(),
                  ),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  // Wrap, not Row: the translated strings are longer in
                  // Hindi/Kannada and would otherwise overflow on narrow phones.
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MetaItem(
                        icon: Icons.auto_stories_rounded,
                        label: 'story_meta_scenes'
                            .trParams({'count': '${story.pages.length}'}),
                        style: _metaStyle(context),
                      ),
                      if (story.chapters.isNotEmpty)
                        _MetaItem(
                          icon: Icons.bookmark_rounded,
                          label: 'story_meta_chapters'
                              .trParams({'count': '${story.chapters.length}'}),
                          style: _metaStyle(context),
                        ),
                      _MetaItem(
                        icon: Icons.schedule_rounded,
                        label: 'story_meta_time'.trParams(
                            {'minutes': '${story.readingTimeMinutes}'}),
                        style: _metaStyle(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (i, virtue)
                          in _displayVirtues(story).indexed)
                        _VirtueTag(
                          label: virtue,
                          color: _virtueColors[i % _virtueColors.length],
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    story.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.72),
                          height: 1.45,
                        ),
                  ),
                  if (_isResuming) ...[
                    const SizedBox(height: 16),
                    _ResumeProgress(
                      scene: resumeAt! + 1,
                      total: story.pages.length,
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Stacked rather than side by side: "Continue Reading" runs
                  // long in Hindi and Kannada, and a full-width primary
                  // button is easier for a small child to hit anyway.
                  if (_isResuming) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: onRead,
                        icon: const Icon(Icons.play_arrow_rounded, size: 22),
                        label: Text(
                          'continue_reading'.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (onStartOver != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onStartOver,
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          label: Text('start_over'.tr),
                        ),
                      ),
                  ] else
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: onRead,
                        icon: const Icon(Icons.menu_book_rounded, size: 20),
                        label: Text('read'.tr),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle? _metaStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.ink.withValues(alpha: 0.62),
            fontWeight: FontWeight.w600,
          );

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
            color: AppColors.maroonDeep.withValues(alpha: 0.35),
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

/// How far through the story the child got.
class _ResumeProgress extends StatelessWidget {
  final int scene; // 1-based
  final int total;

  const _ResumeProgress({required this.scene, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : scene / total,
            minHeight: 7,
            backgroundColor: AppColors.saffron.withValues(alpha: 0.22),
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppColors.brightOrange),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'resume_at_scene'.trParams({'n': '$scene', 'total': '$total'}),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.ink.withValues(alpha: 0.6),
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextStyle? style;

  const _MetaItem({required this.icon, required this.label, this.style});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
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

  const _VirtueTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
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
    return Opacity(
      opacity: 0.62,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.creamCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.ink.withValues(alpha: 0.12),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.lock_rounded,
                color: AppColors.ink.withValues(alpha: 0.35),
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.68),
                        ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'locked'.tr,
                      style:
                          Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.ink.withValues(alpha: 0.5),
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
