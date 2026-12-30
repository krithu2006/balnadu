import 'balnadu_motion.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/search_taxonomy.dart';
import '../models/story.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'reading_access_gate.dart';
import 'spring_press_feedback.dart';

Future<void> showReaderCompletion(
  BuildContext context, {
  required Story story,
  bool comic = false,
  required bool hasQuiz,
  required VoidCallback openQuiz,
}) async {
  if (!context.mounted ||
      quietHoursBlockReading ||
      ModalRoute.of(context)?.isCurrent != true) {
    return;
  }
  final profiles = Get.find<ProfileService>();
  final profileId = profiles.activeProfileId.value;
  final target = Get.isRegistered<ParentService>()
      ? Get.find<ParentService>().captureTarget(includeSession: false)
      : null;
  var answered = false;
  final quiz = await showMotionDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      void close(bool quiz) {
        if (answered ||
            quietHoursBlockReading ||
            target?.call() == false ||
            ModalRoute.of(dialogContext)?.isCurrent != true) {
          return;
        }
        answered = true;
        Navigator.of(dialogContext).pop(quiz);
      }

      return ReaderCompletion(
        story: story,
        comic: comic,
        onReturn: () => close(false),
        onQuiz: hasQuiz ? () => close(true) : null,
      );
    },
  );
  if (!context.mounted ||
      ModalRoute.of(context)?.isCurrent != true ||
      quietHoursBlockReading ||
      target?.call() == false ||
      profiles.activeProfileId.value != profileId) {
    return;
  }
  if (quiz == true) {
    openQuiz();
  } else {
    Navigator.of(context).maybePop();
  }
}

class ReaderCompletion extends StatelessWidget {
  const ReaderCompletion({
    super.key,
    required this.story,
    required this.comic,
    required this.onReturn,
    this.onQuiz,
  });

  final Story story;
  final bool comic;
  final VoidCallback onReturn;
  final VoidCallback? onQuiz;

  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final colors = Theme.of(context).colorScheme;
    final virtues = [
      for (final tag in virtueTags)
        if (story.virtues.contains(tag.id)) tag.labelKey.tr,
    ];
    final title = 'reader_completion_title'.tr;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: AppColors.gold.withValues(alpha: .6)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: SizedBox(
                  width: 112,
                  height: 88,
                  child: reduced
                      ? CustomPaint(painter: _LotusPainter(1, AppColors.gold))
                      : TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1050),
                          curve: Curves.easeOutCubic,
                          builder: (_, value, _) => CustomPaint(
                            painter: _LotusPainter(value, AppColors.gold),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: colors.onSurface,
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (comic ? 'reader_completion_comic' : 'reader_completion_story')
                    .tr,
                textAlign: TextAlign.center,
                style: AppFonts.body(
                  Get.locale,
                  base: TextStyle(color: colors.onSurface, fontSize: 17),
                ),
              ),
              if (virtues.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  virtues.join(' • '),
                  textAlign: TextAlign.center,
                  style: AppFonts.body(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.saffronText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: SpringPressFeedback.builder(
                  response: SpringPressFeedback.reader,
                  builder: (_, states) => FilledButton(
                    statesController: states,
                    onPressed: onReturn,
                    child: Text(
                      'reader_completion_return'.tr,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              if (onQuiz != null)
                SizedBox(
                  width: double.infinity,
                  child: SpringPressFeedback.builder(
                    response: SpringPressFeedback.reader,
                    compressionScale: BalnaduMotion.inlineScale,
                    builder: (_, states) => TextButton(
                      statesController: states,
                      onPressed: onQuiz,
                      child: Text('take_quiz'.tr, textAlign: TextAlign.center),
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

class _LotusPainter extends CustomPainter {
  const _LotusPainter(this.bloom, this.gold);
  final double bloom;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height * .78);
    final glow = Paint()..color = gold.withValues(alpha: .10);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -22), width: 76, height: 66),
      glow,
    );
    for (final (angle, length, opacity) in [
      (-.98, 31.0, .48),
      (.98, 31.0, .48),
      (-.52, 43.0, .71),
      (.52, 43.0, .71),
      (0.0, 47.0, .95),
    ]) {
      canvas.save();
      canvas.rotate(angle * (.34 + .66 * bloom));
      canvas.scale(.74 + .26 * bloom);
      final petal = Path()
        ..moveTo(0, 0)
        ..cubicTo(-19, -14, -11, -length + 10, 0, -length)
        ..cubicTo(11, -length + 10, 19, -14, 0, 0)
        ..close();
      canvas.drawPath(petal, Paint()..color = gold.withValues(alpha: opacity));
      canvas.restore();
    }
    final sparkle = Paint()..color = gold.withValues(alpha: .78 * bloom);
    for (final center in [
      const Offset(-40, -35),
      const Offset(39, -43),
      const Offset(26, -56),
    ]) {
      final radius = 2.5 + bloom * 1.5;
      final path = Path();
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final r = i.isEven ? radius : radius * .36;
        final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path..close(), sparkle);
    }
  }

  @override
  bool shouldRepaint(_LotusPainter oldDelegate) =>
      bloom != oldDelegate.bloom || gold != oldDelegate.gold;
}
