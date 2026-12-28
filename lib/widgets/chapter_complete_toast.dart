import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// A brief, non-blocking confirmation that a chapter just finished.
///
/// Replaces the old full-screen "Chapter Complete" card. Nothing here waits
/// on a tap: the reader has already turned the page to the next chapter by
/// the time this appears, and it fades out on its own. It is wrapped in an
/// [IgnorePointer] so it can never swallow a tap meant for the book beneath
/// it — including the back button, which stays reachable throughout.
///
/// Pass a null [chapterTitle] to dismiss. The last non-null title is kept
/// while the exit animation plays, so the text doesn't blank out mid-fade.
class ChapterCompleteToast extends StatefulWidget {
  /// Title of the chapter that was just completed, or null when nothing
  /// should be showing.
  final String? chapterTitle;

  const ChapterCompleteToast({super.key, required this.chapterTitle});

  /// How long a reader should leave the toast up before clearing it. Lives
  /// here so both readers time it identically.
  static const Duration visibleDuration = Duration(seconds: 2);

  @override
  State<ChapterCompleteToast> createState() => _ChapterCompleteToastState();
}

class _ChapterCompleteToastState extends State<ChapterCompleteToast> {
  static const _duration = Duration(milliseconds: 260);

  /// Held across the exit animation so the toast fades out with its text
  /// intact rather than collapsing to an empty pill.
  String _lastTitle = '';

  @override
  void initState() {
    super.initState();
    _lastTitle = widget.chapterTitle ?? '';
  }

  @override
  void didUpdateWidget(ChapterCompleteToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    final title = widget.chapterTitle;
    if (title != null && title != _lastTitle) {
      setState(() => _lastTitle = title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.chapterTitle != null;

    return IgnorePointer(
      child: AnimatedSlide(
        // Slides down from just above its resting place, so it reads as
        // arriving over the page rather than blinking into existence.
        offset: visible ? Offset.zero : const Offset(0, -0.45),
        duration: _duration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: _duration,
          curve: Curves.easeOut,
          child: GlassSurface.overlay(
            lens: Lens.menu,
            borderRadius: BorderRadius.circular(26),
            padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
            fill: AppColors.glassFillStrong,
            boxShadow: AppColors.glassShadowLifted,
            border: Border.all(
              color: AppColors.saffron.withValues(alpha: 0.55),
              width: 1.5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.gold, AppColors.saffronDeep],
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 11),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'chapter_complete_title'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.saffronText,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _lastTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.display(
                          Get.locale,
                          base: TextStyle(
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: AppColors.maroon,
                          ),
                        ),
                      ),
                    ],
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
