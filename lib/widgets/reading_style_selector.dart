import 'balnadu_motion.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'reading_options_sheet.dart';
import 'spring_press_feedback.dart';

/// The Settings selector shared with reader options; saves the same preference.
Future<ReaderStyle?> showReadingStyleSelector(
  BuildContext context, {
  bool readerOptions = false,
  bool enablePressFeedback = false,
  bool enableHaptics = false,
}) {
  final settings = Get.find<SettingsService>();
  if (readerOptions) {
    var choosing = false;
    return showReadingOptionsSheet<ReaderStyle>(
      context,
      builder: (sheetContext) => ReadingOptionsSheet(
        sheetKey: const ValueKey('reader_style_glass_sheet'),
        handleKey: const ValueKey('reader_style_handle'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final style in ReaderStyle.values)
              _ReadingStyleOption(
                enablePressFeedback: true,
                style: style,
                selected: settings.readerStyle.value == style,
                onTap: () {
                  if (choosing) return;
                  choosing = true;
                  if (settings.readerStyle.value != style) {
                    requestAcceptedSelectionHaptic();
                  }
                  settings.setReaderStyle(style);
                  Navigator.pop(sheetContext, style);
                },
              ),
          ],
        ),
      ),
    );
  }
  return showModalBottomSheet<ReaderStyle>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(
      alpha: Theme.of(context).brightness == Brightness.dark ? .20 : .12,
    ),
    constraints: const BoxConstraints(maxWidth: 560),
    sheetAnimationStyle: BalnaduMotion.sheetStyle(context),
    builder: (sheetContext) {
      final animation = ModalRoute.of(sheetContext)?.animation;
      final sheet = SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: GlassSurface.overlay(
            lens: Lens.panel,
            key: const ValueKey('reader_style_glass_sheet'),
            fill: AppColors.glassFill.withValues(
              alpha: AppColors.isDark ? .52 : .42,
            ),
            border: Border.all(
              color: AppColors.glassBorder.withValues(alpha: .55),
              width: 1,
            ),
            boxShadow: AppColors.glassShadowLifted,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    key: const ValueKey('reader_style_handle'),
                    width: 34,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.inkSoft.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  for (final style in ReaderStyle.values)
                    _ReadingStyleOption(
                      enablePressFeedback: enablePressFeedback,
                      style: style,
                      selected: settings.readerStyle.value == style,
                      onTap: () {
                        if (enableHaptics &&
                            settings.readerStyle.value != style) {
                          requestAcceptedSelectionHaptic();
                        }
                        settings.setReaderStyle(style);
                        Navigator.pop(sheetContext, style);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      return animation == null
          ? sheet
          : FadeTransition(opacity: animation, child: sheet);
    },
  );
}

class _ReadingStyleOption extends StatelessWidget {
  final ReaderStyle style;
  final bool selected;
  final VoidCallback onTap;
  final bool enablePressFeedback;

  const _ReadingStyleOption({
    required this.style,
    required this.selected,
    required this.onTap,
    this.enablePressFeedback = false,
  });

  @override
  Widget build(BuildContext context) => enablePressFeedback
      ? SpringPressFeedback.builder(
          builder: (context, states) => _option(context, states),
        )
      : _option(context, null);

  Widget _option(BuildContext context, WidgetStatesController? states) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Material(
          key: ValueKey('reader_style_${style.name}'),
          color: selected
              ? AppColors.goldTintSoft.withValues(alpha: .28)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: selected
                ? BorderSide(color: AppColors.glassBorder, width: 1)
                : BorderSide.none,
          ),
          child: InkWell(
            statesController: states,
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    readerStyleIcon(style),
                    color: selected ? AppColors.goldText : AppColors.inkSoft,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('reader_style_${style.name}'.tr),
                        Text(
                          'reader_style_${style.name}_hint'.tr,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_rounded,
                      color: AppColors.goldText,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

IconData readerStyleIcon(ReaderStyle style) => switch (style) {
  ReaderStyle.pageFlip => Icons.auto_stories_outlined,
  ReaderStyle.verticalFlow => Icons.vertical_align_top_rounded,
};
