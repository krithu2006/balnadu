import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/story_chapter.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';
import 'glass.dart';

/// The pause between chapters — followed by that chapter's short quiz only
/// when a parent has turned that on in Parent Zone; it is off by default, in
/// which case "Continue" moves straight to the next chapter.
///
/// Shown over the book when the child finishes the last scene of a chapter.
/// The point is to make stopping an easy, celebrated choice rather than
/// something that feels like giving up halfway — 17 scenes in one sitting is
/// a lot for a six-year-old.
class ChapterCompleteCard extends StatelessWidget {
  final StoryChapter chapter;
  final int chapterCount;

  /// Kept in the constructor for the reader's chapter metadata. Every
  /// chapter now routes through the same short quiz, including the last one.
  final bool isFinalChapter;

  /// Whether a parent has switched chapter quizzes on. Only changes what the
  /// "Continue" button says and shows — [onContinue] already knows on its
  /// own whether to open the quiz or skip straight to the next chapter.
  final bool quizEnabled;

  final VoidCallback onContinue;
  final VoidCallback onTakeABreak;

  const ChapterCompleteCard({
    super.key,
    required this.chapter,
    required this.chapterCount,
    required this.isFinalChapter,
    required this.quizEnabled,
    required this.onContinue,
    required this.onTakeABreak,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      // Absorbs taps on the scrim so nothing behind the card responds.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ColoredBox(
          color: AppColors.maroonDeep.withValues(alpha: 0.55),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.86, end: 1),
                duration: const Duration(milliseconds: 480),
                curve: Curves.elasticOut,
                builder: (context, t, child) =>
                    Transform.scale(scale: t, child: child),
                child: GlassSurface.overlay(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                  fill: AppColors.glassFillStrong,
                  boxShadow: AppColors.glassShadowLifted,
                  border: Border.all(
                    color: AppColors.saffron.withValues(alpha: 0.55),
                    width: 2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.gold, AppColors.saffronDeep],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.5),
                              blurRadius: 22,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_stories_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'chapter_complete_title'.tr,
                        textAlign: TextAlign.center,
                        style: AppFonts.display(
                          locale,
                          base: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.maroon,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        chapter.title,
                        textAlign: TextAlign.center,
                        style: AppFonts.body(
                          locale,
                          base: TextStyle(
                            fontSize: 17,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink.withValues(alpha: 0.82),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _ChapterProgressBar(
                        current: chapter.number,
                        total: chapterCount,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'chapter_progress'.trParams({
                          'n': '${chapter.number}',
                          'total': '$chapterCount',
                        }),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onContinue,
                          icon: Icon(
                            quizEnabled
                                ? Icons.emoji_objects_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
                          label: Text(
                            quizEnabled
                                ? 'chapter_quiz_start'.tr
                                : 'chapter_continue'.tr,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: onTakeABreak,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.maroon,
                            side: BorderSide(
                              color: AppColors.maroon.withValues(alpha: 0.45),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          icon: const Icon(Icons.nights_stay_rounded, size: 20),
                          label: Text('chapter_take_a_break'.tr),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          LotusIcon(
                            size: 12,
                            color: AppColors.saffronDeep.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'chapter_break_note'.tr,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.inkSoft),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One filled segment per chapter, so "2 of 6" is visible at a glance to a
/// child who can't read the number yet.
class _ChapterProgressBar extends StatelessWidget {
  final int current;
  final int total;

  const _ChapterProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= total; i++)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              height: 8,
              decoration: BoxDecoration(
                color: i <= current
                    ? AppColors.saffronDeep
                    : AppColors.maroon.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}
