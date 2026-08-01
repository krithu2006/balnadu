import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/story.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';
import 'story_image.dart';

class StoryCard extends StatelessWidget {
  final Story story;
  final VoidCallback onRead;

  const StoryCard({super.key, required this.story, required this.onRead});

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
                        label: 'story_meta_scenes'.tr,
                        style: _metaStyle(context),
                      ),
                      _MetaItem(
                        icon: Icons.schedule_rounded,
                        label: 'story_meta_time'.tr,
                        style: _metaStyle(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _VirtueTag(
                        label: 'virtue_ahimsa'.tr,
                        color: AppColors.softGreen,
                      ),
                      _VirtueTag(
                        label: 'virtue_humility'.tr,
                        color: AppColors.saffronDeep,
                      ),
                      _VirtueTag(
                        label: 'virtue_peace'.tr,
                        color: AppColors.maroon,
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
                  const SizedBox(height: 16),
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
